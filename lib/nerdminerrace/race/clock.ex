defmodule Nerdminerrace.Race.Clock do
  @moduledoc false

  use GenServer
  alias Nerdminerrace.Format
  alias Nerdminerrace.Miningcore.Client
  alias Nerdminerrace.Node.Cli
  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.{Field, Order, Simulate}
  alias Nerdminerrace.Shares.Log

  @yellow_seconds 10
  @minute_seconds 60

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  def view(key \\ nil) do
    GenServer.call(__MODULE__, {:view, key})
  end

  def addresses do
    GenServer.call(__MODULE__, :addresses)
  end

  @impl true
  def init(_opts) do
    Race.ensure_defaults()
    Race.delete_closed_entries()
    Race.set_simulation(false)

    state = %{
      boards: [],
      height: nil,
      hashrates: %{},
      software: %{},
      pool_roster: false,
      simulation: false,
      payout: Race.payout_enabled?(),
      views: nil,
      simulated: nil,
      collect_ref: nil,
      refresh_ref: nil
    }

    state = apply_simulated_meta(state)
    state = %{state | boards: restore_boards(state)}
    send(self(), :collect)
    send(self(), :refresh)
    {:ok, state}
  end

  @impl true
  def handle_call(:reset, _from, state) do
    Enum.each(Race.list_open_meetings(), &Race.abort_meeting/1)

    state = state |> Map.put(:boards, []) |> seat_from_pool()

    boards =
      state
      |> sync_boards()
      |> Enum.map(&restart_board(&1, state.height || &1.height, state))

    state = %{state | boards: boards}
    views = Enum.map(boards, &build_view(&1, state))
    broadcast(views)
    {:reply, :ok, %{state | views: views}}
  end

  def handle_call({:view, key}, _from, state) do
    views = Enum.map(state.boards, &build_view(&1, state))
    {:reply, Race.pick(views, key) || empty_view(), %{state | views: views}}
  end

  def handle_call(:addresses, _from, state) do
    {:reply, Enum.flat_map(state.boards, & &1.addresses), state}
  end

  @impl true
  def handle_cast({:payout, enabled}, state) when not enabled do
    boards =
      Enum.map(state.boards, fn
        %{flag: :red, meeting: meeting} = board when not is_nil(meeting) ->
          finish_without_pay(board, meeting.end_height || board.height || state.height, state)

        board ->
          board
      end)

    {:noreply, %{state | payout: false, boards: boards}}
  end

  def handle_cast({:payout, enabled}, state) do
    {:noreply, %{state | payout: enabled}}
  end

  def handle_cast({:simulation, enabled}, state) do
    state =
      if enabled do
        %{state | simulation: true}
      else
        %{state | simulation: false, hashrates: %{}, software: %{}, simulated: nil}
      end

    {:noreply, state}
  end

  def handle_cast(:reschedule, state) do
    {:noreply, schedule(cancel_timers(state))}
  end

  @impl true
  def handle_info(:collect, state) do
    state = tick(state)
    ref = Process.send_after(self(), :collect, Race.sample_interval_ms())
    {:noreply, %{state | collect_ref: ref}}
  end

  def handle_info(:refresh, state) do
    views = Enum.map(state.boards, &build_view(&1, state))
    broadcast(views)
    ref = Process.send_after(self(), :refresh, Race.tower_refresh_ms())
    {:noreply, %{state | views: views, refresh_ref: ref}}
  end

  def handle_info({:meta, _hashrates, _software}, %{simulation: true} = state) do
    {:noreply, state}
  end

  def handle_info({:meta, hashrates, software}, state) do
    {:noreply, %{state | hashrates: hashrates, software: software}}
  end

  def handle_info(_message, state), do: {:noreply, state}

  defp schedule(state) do
    %{
      state
      | collect_ref: Process.send_after(self(), :collect, Race.sample_interval_ms()),
        refresh_ref: Process.send_after(self(), :refresh, Race.tower_refresh_ms())
    }
  end

  defp cancel_timers(state) do
    if is_reference(state.collect_ref), do: Process.cancel_timer(state.collect_ref)
    if is_reference(state.refresh_ref), do: Process.cancel_timer(state.refresh_ref)
    %{state | collect_ref: nil, refresh_ref: nil}
  end

  defp broadcast(views) do
    default = List.first(views) || empty_view()
    Phoenix.PubSub.broadcast(Nerdminerrace.PubSub, Race.topic(), {:race, default})
    Phoenix.PubSub.broadcast(Nerdminerrace.PubSub, Race.topic(), {:boards, views})
  end

  defp tick(state) do
    state = state |> apply_simulated_meta() |> maybe_refresh_meta()

    height = chain_height(state)

    boards =
      state
      |> sync_boards()
      |> Enum.map(fn board ->
        board = reconcile_cars(board)
        board = if height, do: advance(board, height, state), else: board
        maybe_drop_oldest(board, state)
      end)

    shares = open_shares(state)
    boards = Enum.map(boards, &move(&1, state, shares))

    %{state | boards: boards, height: height || state.height}
  end

  defp chain_height(%{chain_height: height}) when is_integer(height), do: height

  defp chain_height(_state) do
    case Cli.block_count() do
      {:ok, height} -> height
      _ -> nil
    end
  end

  defp maybe_drop_oldest(board, %{simulation: true}), do: board

  defp maybe_drop_oldest(%{meeting: nil} = board, _state), do: board

  defp maybe_drop_oldest(%{flag: :red} = board, _state), do: board

  defp maybe_drop_oldest(board, _state) do
    count = sample_count(board)

    if count >= @minute_seconds - 1 and rem(count + 1, @minute_seconds) == 0 do
      Log.drop_oldest_open(Field.pool(), board.addresses)
    end

    board
  end

  defp advance(board, height, state) do
    cond do
      board.flag == :red ->
        settle_red(board, height, state)

      board.height != nil and height > board.height ->
        on_new_block(board, height, state)

      board.meeting == nil ->
        open_race(board, height, state)

      true ->
        %{board | height: height}
    end
  end

  defp on_new_block(board, height, state) do
    duration = block_duration(board.height, height)
    pre = board.speeds

    cond do
      duration != nil and duration >= 60 ->
        hold_or_finish(board, height, state)

      duration != nil ->
        %{
          board
          | height: height,
            flag: :yellow,
            yellow_left: @yellow_seconds,
            yellow_from: sample_count(board),
            pre_speeds: pre,
            closed: Map.new(board.cars, fn car -> {car.address, car.rank == 1} end)
        }

      true ->
        %{board | height: height}
    end
  end

  defp hold_or_finish(board, height, %{payout: false} = state),
    do: finish_without_pay(board, height, state)

  defp hold_or_finish(board, height, state) do
    amounts = Race.class_purse(board.class_index)
    owed = Race.payout_due(board.cars, amounts)

    case Cli.balance() do
      {:ok, balance} when balance + 0.00000001 >= owed ->
        finish_and_open(board, height, amounts, state)

      _ ->
        meeting = Race.set_flag(board.meeting, "red", %{end_height: height})
        %{board | meeting: meeting, height: height, flag: :red}
    end
  end

  defp settle_red(board, height, %{payout: false} = state) do
    finish_without_pay(board, board.meeting.end_height || height, state)
  end

  defp settle_red(board, height, state) do
    held_at = board.meeting.end_height || board.height
    amounts = Race.class_purse(board.class_index)

    cond do
      is_integer(held_at) and height > held_at ->
        abort_and_open(board, height, state)

      true ->
        owed = unpaid(board.meeting, board.cars, amounts)

        case Cli.balance() do
          {:ok, balance} when balance + 0.00000001 >= owed ->
            finish_and_open(board, held_at || height, amounts, state)

          _ ->
            %{board | height: height, flag: :red}
        end
    end
  end

  defp finish_without_pay(board, height, state) do
    paid = Race.result_places(board.meeting.id)

    board.cars
    |> Order.rank()
    |> Enum.each(fn car ->
      unless Map.has_key?(paid, car.rank) do
        Race.record_result(board.meeting, car, 0.0, height)
      end
    end)

    Race.close_meeting(board.meeting, height)
    open_race(%{board | meeting: nil, cars: [], flag: :none, yellow_left: 0}, height, state)
  end

  defp abort_and_open(board, height, state) do
    Race.abort_meeting(board.meeting)
    open_race(%{board | meeting: nil, cars: [], flag: :none, yellow_left: 0}, height, state)
  end

  defp finish_and_open(board, height, amounts, state) do
    paid = Race.result_places(board.meeting.id)

    board.cars
    |> Order.rank()
    |> Enum.each(fn car ->
      unless Map.has_key?(paid, car.rank) do
        amount = Race.payout_amount(car, amounts)
        send_place(car, amount)
        Race.record_result(board.meeting, car, amount, height)
      end
    end)

    Race.close_meeting(board.meeting, height)
    open_race(%{board | meeting: nil, cars: [], flag: :none, yellow_left: 0}, height, state)
  rescue
    _ ->
      meeting = Race.set_flag(board.meeting, "red", %{end_height: height})
      %{board | meeting: meeting, flag: :red, height: height}
  end

  defp send_place(_car, amount) when amount <= 0, do: :ok

  defp send_place(car, amount) do
    case Cli.send_to(car.address, amount) do
      {:ok, _} -> :ok
      {:error, reason} -> raise "payout failed: #{inspect(reason)}"
    end
  end

  defp unpaid(meeting, cars, amounts) do
    paid = Race.result_places(meeting.id)

    cars
    |> Order.rank()
    |> Enum.reduce(0.0, fn car, sum ->
      if Map.has_key?(paid, car.rank), do: sum, else: sum + Race.payout_amount(car, amounts)
    end)
  end

  defp restart_board(board, height, state) when is_integer(height) do
    open_race(
      %{
        board
        | meeting: nil,
          cars: [],
          flag: :none,
          yellow_left: 0,
          yellow_from: 0,
          bands: [],
          speeds: %{},
          pre_speeds: %{}
      },
      height,
      state
    )
  end

  defp restart_board(board, _height, _state) do
    cars = grid(board.addresses)

    %{
      board
      | meeting: nil,
        cars: cars,
        flag: :none,
        yellow_left: 0,
        yellow_from: 0,
        bands: [],
        speeds: %{},
        pre_speeds: %{},
        closed: Map.new(cars, fn car -> {car.address, false} end)
    }
    |> Map.put(:speed_parts, %{})
  end

  defp open_race(board, height, state) do
    unless state.simulation do
      Log.clear_open_miners(Field.pool(), board.addresses)
    end

    meeting =
      Race.start_meeting(height, series: board.series_name, class_index: board.class_index)

    cars =
      board.addresses
      |> Enum.with_index(1)
      |> Enum.map(fn {address, rank} ->
        %{address: address, distance: 0.0, samples: [], rank: rank, speed: 0.0}
      end)

    %{
      board
      | meeting: meeting,
        height: height,
        flag: :none,
        yellow_left: 0,
        yellow_from: 0,
        bands: [],
        cars: cars,
        speeds: %{},
        pre_speeds: %{},
        closed: Map.new(cars, fn car -> {car.address, false} end)
    }
    |> Map.put(:speed_parts, %{})
  end

  defp move(%{flag: :red} = board, _state, _shares), do: board

  defp move(%{flag: :yellow, yellow_left: left} = board, _state, _shares) when left > 0 do
    ordered = Enum.sort_by(board.cars, & &1.rank)

    stepped =
      ordered
      |> Enum.map(fn car ->
        Map.merge(car, %{
          pre_speed: Map.get(board.pre_speeds, car.address, 0.0),
          closed_up: Map.get(board.closed, car.address, false)
        })
      end)
      |> Order.yellow_step()
      |> Enum.map(fn car ->
        %{
          address: car.address,
          distance: car.distance,
          samples: car.samples ++ [car.distance],
          rank: car.rank,
          speed: car.speed,
          closed_up: car.closed_up
        }
      end)

    closed = Map.new(stepped, fn car -> {car.address, car.closed_up} end)
    persist(board.meeting, stepped)

    board = %{
      board
      | cars: stepped,
        closed: closed,
        yellow_left: left - 1,
        flag: if(left - 1 == 0, do: :none, else: :yellow)
    }

    if left - 1 == 0, do: remember_band(board), else: board
  end

  defp move(%{meeting: nil} = board, _state, _shares), do: board

  defp move(board, state, shares) do
    parts =
      if state.simulated do
        simulated_parts(state.simulated, board.addresses)
      else
        share_parts(board.addresses, shares)
      end

    speeds =
      Map.new(parts, fn {address, list} ->
        {address, Order.speed(Enum.map(list, & &1.bits))}
      end)

    cars =
      board.cars
      |> Enum.map(fn car ->
        speed = Map.get(speeds, car.address, 0.0)
        distance = Order.add_slice(car.distance, speed)
        %{car | distance: distance, samples: car.samples ++ [distance], speed: speed}
      end)
      |> Order.rank()

    persist(board.meeting, cars)

    board
    |> Map.put(:speed_parts, parts)
    |> Map.merge(%{cars: cars, speeds: speeds, flag: :none})
  end

  defp persist(nil, _cars), do: :ok
  defp persist(meeting, cars), do: Race.replace_entries(meeting, cars)

  defp simulated_parts(simulated, addresses) do
    Map.new(addresses, fn address ->
      bits =
        case Map.get(simulated, address) do
          %{bits: bits} when is_list(bits) -> bits
          _ -> []
        end

      {address, Enum.map(bits, &%{hash: nil, bits: &1, observed_at: nil, block_height: nil})}
    end)
  end

  defp open_shares(%{simulation: true}), do: %{}

  defp open_shares(_state) do
    Field.pool()
    |> Log.list_current()
    |> Enum.group_by(& &1.miner)
  end

  defp share_parts(addresses, shares) do
    Map.new(addresses, fn address ->
      parts =
        shares
        |> Map.get(address, [])
        |> Enum.sort_by(& &1.observed_at, {:desc, DateTime})
        |> Enum.take(10)
        |> Enum.map(fn share ->
          %{
            hash: share.hash,
            bits: Format.leading_zero_bits(share.hash),
            observed_at: share.observed_at,
            block_height: share.block_height
          }
        end)

      {address, parts}
    end)
  end

  defp block_duration(_previous, height) do
    with {:ok, earlier} <- Cli.block_time(height - 1),
         {:ok, later} <- Cli.block_time(height) do
      later - earlier
    else
      _ -> nil
    end
  end

  defp apply_simulated_meta(%{simulation: true} = state) do
    simulated = Simulate.field(System.system_time(:second), Race.simulated_miner_count())

    %{
      state
      | simulated: simulated,
        hashrates: Map.new(simulated, fn {address, sample} -> {address, sample.hashrate} end),
        software: Map.new(simulated, fn {address, sample} -> {address, sample.software} end)
    }
  end

  defp apply_simulated_meta(state), do: %{state | simulated: nil}

  defp maybe_refresh_meta(%{simulation: true} = state), do: state

  defp maybe_refresh_meta(%{pool_roster: true} = state) do
    parent = self()

    if :erlang.phash2(System.system_time(:second), 30) == 0 do
      Task.start(fn ->
        case active_pool() do
          {:ok, miners} ->
            send(parent, {:meta, hashrate_map(miners), software_map(miners)})

          :error ->
            :ok
        end
      end)
    end

    state
  end

  defp maybe_refresh_meta(state) do
    parent = self()

    if :erlang.phash2(System.system_time(:second), 30) == 0 do
      Task.start(fn ->
        software =
          Map.new(Field.addresses(), fn address ->
            {address, software_label(address)}
          end)

        hashrates =
          Map.new(Field.addresses(), fn address ->
            {address, worker_hashrate(address)}
          end)

        send(parent, {:meta, hashrates, software})
      end)
    end

    state
  end

  defp software_label(address) do
    labels =
      Log.list_open_miner(Field.pool(), address)
      |> Enum.map(& &1.user_agent)
      |> Enum.reject(&(&1 in [nil, ""]))
      |> Enum.uniq()
      |> Enum.sort()

    case labels do
      [] -> nil
      _ -> Enum.join(labels, ", ")
    end
  end

  defp worker_hashrate(address) do
    case Client.get_miner(Field.pool(), address) do
      {:ok, %{"performance" => %{"workers" => workers}}} when is_map(workers) ->
        workers
        |> Map.values()
        |> Enum.map(fn worker ->
          worker["hashrate"] || worker["hashRate"] || 0
        end)
        |> Enum.sum()

      _ ->
        nil
    end
  end

  defp restore_boards(state) do
    desired = Race.class_boards(meta(state))
    open = Race.list_open_meetings()

    Enum.each(open, fn meeting ->
      unless Enum.any?(desired, &matches_meeting?(&1, meeting)) do
        Race.abort_meeting(meeting)
      end
    end)

    Enum.map(desired, fn want ->
      meeting = Enum.find(open, &matches_meeting?(want, &1))
      cars = if meeting, do: load_cars(meeting, want.addresses), else: grid(want.addresses)
      new_board(want, meeting, cars)
    end)
  end

  defp sync_boards(state) do
    desired = Race.class_boards(meta(state))

    Enum.each(state.boards, fn board ->
      unless Enum.any?(
               desired,
               &(&1.series_id == board.series_id and &1.class_index == board.class_index)
             ) do
        if board.meeting && board.meeting.status == "open", do: Race.abort_meeting(board.meeting)
      end
    end)

    Enum.map(desired, fn want ->
      case Enum.find(
             state.boards,
             &(&1.series_id == want.series_id and &1.class_index == want.class_index)
           ) do
        nil ->
          new_board(want, nil, grid(want.addresses))

        board ->
          %{board | addresses: want.addresses, label: want.label, series_name: want.series_name}
      end
    end)
  end

  defp matches_meeting?(want, meeting) do
    meeting.series == want.series_name and meeting.class_index == want.class_index
  end

  defp new_board(want, meeting, cars) do
    %{
      series_id: want.series_id,
      series_name: want.series_name,
      class_index: want.class_index,
      label: want.label,
      addresses: want.addresses,
      meeting: meeting,
      height: meeting && meeting.start_height,
      flag: flag_from(meeting),
      yellow_left: 0,
      yellow_from: 0,
      bands: (meeting && meeting.bands) || [],
      cars: cars,
      speeds: %{},
      pre_speeds: %{},
      closed: Map.new(cars, fn car -> {car.address, false} end)
    }
  end

  defp meta(%{simulation: true} = state) do
    %{
      simulation: true,
      count: Race.simulated_miner_count(),
      pool_roster: state.pool_roster,
      software: state.software,
      hashrates: state.hashrates,
      height: state.height
    }
  end

  defp meta(state) do
    %{
      simulation: false,
      count: Race.simulated_miner_count(),
      pool_roster: state.pool_roster,
      software: state.software,
      hashrates: state.hashrates,
      height: state.height,
      share_miners: current_share_miners(state)
    }
  end

  defp current_share_miners(state) do
    racing =
      state.boards
      |> Enum.filter(fn board -> board.meeting && board.meeting.status == "open" end)
      |> Enum.flat_map(& &1.addresses)

    Field.pool()
    |> Log.list_current()
    |> Enum.map(& &1.miner)
    |> Kernel.++(racing)
    |> MapSet.new()
  end

  defp seat_from_pool(%{simulation: true} = state), do: apply_simulated_meta(state)

  defp seat_from_pool(state) do
    case active_pool() do
      {:ok, miners} ->
        Enum.each(miners, &Race.ensure_miner(&1.address))

        %{
          state
          | pool_roster: true,
            hashrates: hashrate_map(miners),
            software: software_map(miners)
        }

      :error ->
        hashrates =
          Map.filter(state.hashrates, fn {_address, rate} -> is_number(rate) and rate > 0 end)

        %{
          state
          | pool_roster: true,
            hashrates: hashrates,
            software: Map.take(state.software, Map.keys(hashrates))
        }
    end
  end

  defp active_pool do
    case Client.get_miners(Field.pool()) do
      {:ok, miners} when is_list(miners) ->
        {:ok, miners |> Enum.map(&active_miner/1) |> Enum.reject(&is_nil/1)}

      _ ->
        :error
    end
  end

  defp active_miner(%{"miner" => address, "hashrate" => rate})
       when is_binary(address) and is_number(rate) and rate > 0 do
    %{address: address, hashrate: rate * 1.0, software: "miner"}
  end

  defp active_miner(%{"miner" => address} = miner) when is_binary(address) do
    case Float.parse(to_string(miner["hashrate"] || "")) do
      {rate, ""} when rate > 0 ->
        %{address: address, hashrate: rate, software: "miner"}

      _ ->
        nil
    end
  end

  defp active_miner(_miner), do: nil

  defp hashrate_map(miners), do: Map.new(miners, &{&1.address, &1.hashrate})

  defp software_map(miners), do: Map.new(miners, &{&1.address, &1.software})

  defp load_cars(meeting, addresses) do
    by_address = Map.new(Race.entries(meeting.id), &{&1.address, &1})

    addresses
    |> Enum.map(fn address ->
      entry = Map.get(by_address, address)

      %{
        address: address,
        distance: (entry && entry.distance) || 0.0,
        samples: (entry && entry.samples) || [],
        rank: 0,
        speed: 0.0
      }
    end)
    |> Order.rank()
  end

  defp grid(addresses) do
    addresses
    |> Enum.with_index(1)
    |> Enum.map(fn {address, rank} ->
      %{address: address, distance: 0.0, samples: [], rank: rank, speed: 0.0}
    end)
  end

  defp reconcile_cars(board) do
    wanted = board.addresses
    current = Enum.map(board.cars, & &1.address)

    if MapSet.new(current) == MapSet.new(wanted) do
      board
    else
      by_address = Map.new(board.cars, &{&1.address, &1})
      missing = Enum.reject(wanted, &Map.has_key?(by_address, &1))

      entries =
        if missing == [] or is_nil(board.meeting) do
          %{}
        else
          Map.new(Race.entries(board.meeting.id), &{&1.address, &1})
        end

      cars =
        wanted
        |> Enum.map(fn address ->
          Map.get(by_address, address) || car_from_entry(address, entries)
        end)
        |> Order.rank()

      closed =
        Map.new(cars, fn car -> {car.address, Map.get(board.closed, car.address, false)} end)

      %{board | cars: cars, closed: closed}
    end
  end

  defp car_from_entry(address, entries) do
    entry = Map.get(entries, address)

    %{
      address: address,
      distance: (entry && entry.distance) || 0.0,
      samples: (entry && entry.samples) || [],
      rank: 0,
      speed: 0.0
    }
  end

  defp flag_from(%{flag: "red"}), do: :red
  defp flag_from(_), do: :none

  defp build_view(board, state) do
    count = sample_count(board)
    deltas = Order.minute_deltas(board.cars, count)
    height = board.height || state.height

    points =
      if is_integer(height), do: Race.season_points(height, board.series_name), else: %{}

    miners = Race.list_miners()
    leader = Enum.find(board.cars, &(&1.rank == 1))
    parts = Map.get(board, :speed_parts, %{})

    rows =
      board.cars
      |> Enum.sort_by(& &1.rank)
      |> Enum.map(fn car ->
        miner = Map.get(miners, car.address)
        team = miner && miner.team
        speed = car.speed || Map.get(board.speeds, car.address, 0.0)

        delay =
          if leader && car.rank > 1 do
            Order.delay(leader.distance, car.distance, speed)
          end

        %{
          rank: car.rank,
          address: car.address,
          name: Race.display_name(miner, car.address),
          team: Race.team_name(team),
          pixels: Race.team_pixels(team),
          livery: miner && miner.livery,
          distance: car.distance,
          samples: chart_samples(car.samples),
          delay: delay,
          points: Map.get(points, car.address, 0.0),
          speed: speed,
          speed_parts: Map.get(parts, car.address, []),
          hashrate: Map.get(state.hashrates, car.address),
          software: Map.get(state.software, car.address),
          delta: Map.get(deltas, car.address)
        }
      end)

    %{
      series: board.label,
      series_id: board.series_id,
      series_name: board.series_name,
      class_index: board.class_index,
      height: height,
      start_height: board.meeting && board.meeting.start_height,
      flag: board.flag,
      yellow_left: board.yellow_left,
      bands: board.bands,
      sample_count: count,
      rows: rows
    }
  end

  defp empty_view do
    %{
      series: Field.series(),
      series_id: nil,
      series_name: Field.series_name(),
      class_index: 0,
      height: nil,
      start_height: nil,
      flag: :none,
      yellow_left: 0,
      bands: [],
      sample_count: 0,
      rows: []
    }
  end

  defp remember_band(board) do
    bands = board.bands ++ [board.yellow_from, board.yellow_from + @yellow_seconds]
    meeting = Race.save_bands(board.meeting, bands)
    %{board | bands: bands, meeting: meeting}
  end

  defp sample_count(%{cars: [%{samples: samples} | _]}), do: length(samples)
  defp sample_count(_board), do: 0

  @chart_points 240
  @hour_seconds 3_600
  @five_seconds 5

  @doc false
  def chart_samples(samples) when is_list(samples) do
    %{
      all: plot_points(samples, @chart_points),
      hour: plot_points(window_samples(samples, @hour_seconds), @chart_points),
      minute: plot_points(window_samples(samples, @minute_seconds), @minute_seconds + 1),
      five: plot_points(window_samples(samples, @five_seconds), @five_seconds + 1)
    }
  end

  defp window_samples(samples, seconds), do: Enum.take(samples, -(seconds + 1))

  defp plot_points([], _max_points), do: []

  defp plot_points(samples, max_points) do
    count = length(samples)

    if count <= max_points do
      Enum.with_index(samples)
    else
      step = max(div(count, max_points), 1)
      last_index = count - 1

      points =
        samples
        |> Enum.with_index()
        |> Enum.take_every(step)

      case List.last(points) do
        {_, ^last_index} -> points
        _ -> points ++ [{List.last(samples), last_index}]
      end
    end
  end
end
