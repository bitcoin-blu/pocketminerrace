defmodule Nerdminerrace.Race do
  @moduledoc false

  import Ecto.Query
  alias Nerdminerrace.Repo

  alias Nerdminerrace.Race.{
    Classes,
    Control,
    Defaults,
    Entry,
    Field,
    Meeting,
    Miner,
    Order,
    Password,
    Purse,
    Result,
    Season,
    Series,
    Setting,
    Simulate,
    Team
  }

  @any_software ".*"
  @tower_refresh_default 2_000
  @sample_interval_default 1_000
  @interval_min 100
  @interval_max 60_000

  @default_series [
    %{
      position: 0,
      name: "Pocket Miner Serie",
      software_pattern: @any_software,
      hashrate_min: 0.0,
      hashrate_max: 500_000.0
    },
    %{
      position: 1,
      name: "Mini Miner Serie",
      software_pattern: @any_software,
      hashrate_min: 500_000.0,
      hashrate_max: 1_000_000_000.0
    },
    %{
      position: 2,
      name: "AXE Serie",
      software_pattern: @any_software,
      hashrate_min: 1_000_000_000.0,
      hashrate_max: 20_000_000_000_000.0
    }
  ]

  def topic, do: "race:live"

  def ensure_defaults do
    Enum.each(Field.addresses(), fn address ->
      Repo.insert!(%Miner{address: address}, on_conflict: :nothing, conflict_target: :address)
    end)

    Enum.each(Field.default_purse(), fn {place, amount} ->
      Repo.insert!(%Purse{place: place, amount: amount},
        on_conflict: :nothing,
        conflict_target: :place
      )
    end)

    Repo.insert!(%Control{key: "simulation", enabled: false},
      on_conflict: :nothing,
      conflict_target: :key
    )

    Repo.insert!(%Control{key: "payout", enabled: true},
      on_conflict: :nothing,
      conflict_target: :key
    )

    Repo.insert!(%Setting{key: "font", value: "default"},
      on_conflict: :nothing,
      conflict_target: :key
    )

    Repo.insert!(%Setting{key: "simulated_miners", value: Integer.to_string(Simulate.count())},
      on_conflict: :nothing,
      conflict_target: :key
    )

    Repo.insert!(
      %Setting{key: "tower_refresh_ms", value: Integer.to_string(@tower_refresh_default)},
      on_conflict: :nothing,
      conflict_target: :key
    )

    Repo.insert!(
      %Setting{key: "sample_interval_ms", value: Integer.to_string(@sample_interval_default)},
      on_conflict: :nothing,
      conflict_target: :key
    )

    if Repo.aggregate(Series, :count) == 0 do
      Enum.each(@default_series, fn attrs ->
        %Series{}
        |> Series.changeset(attrs)
        |> Repo.insert!()
      end)
    end

    :ok
  end

  def list_series do
    Series
    |> order_by([s], asc: s.position)
    |> Repo.all()
  end

  def update_series(id, attrs) when is_binary(id) do
    case Repo.get(Series, id) do
      nil ->
        {:error, :unknown}

      series ->
        series
        |> Series.changeset(attrs)
        |> Repo.update()
    end
  end

  def class_purse(class_index) when is_integer(class_index) and class_index >= 0 do
    ensure_defaults()
    Classes.scale_purse(purse(), class_index)
  end

  def class_key(%{"series" => series, "class" => class})
      when is_binary(series) and series != "" do
    case Integer.parse(to_string(class)) do
      {index, ""} when index >= 0 -> {series, index}
      _ -> nil
    end
  end

  def class_key(_params), do: nil

  def pick(views, nil) when is_list(views), do: List.first(views)

  def pick(views, {series_id, class_index}) when is_list(views) do
    Enum.find(views, List.first(views), fn view ->
      view.series_id == series_id and view.class_index == class_index
    end)
  end

  def pick(_views, _key), do: nil

  @fonts ["default", "audex", "motion-control"]

  def fonts, do: @fonts

  def font do
    case Repo.get(Setting, "font") do
      %{value: value} when value in @fonts -> value
      _ -> "default"
    end
  end

  def set_font(value) when value in @fonts do
    %Setting{key: "font"}
    |> Setting.changeset(%{key: "font", value: value})
    |> Repo.insert!(on_conflict: {:replace, [:value, :updated_at]}, conflict_target: :key)

    Phoenix.PubSub.broadcast(Nerdminerrace.PubSub, "app:font", {:font, value})
    :ok
  end

  def set_font(_value), do: :error

  def tower_refresh_ms, do: stored_interval("tower_refresh_ms", @tower_refresh_default)

  def sample_interval_ms, do: stored_interval("sample_interval_ms", @sample_interval_default)

  def set_tower_refresh_ms(ms), do: set_interval("tower_refresh_ms", ms)

  def set_sample_interval_ms(ms), do: set_interval("sample_interval_ms", ms)

  def interval_min, do: @interval_min
  def interval_max, do: @interval_max

  def simulated_miner_limit, do: Simulate.count()

  def simulated_miner_count do
    limit = simulated_miner_limit()
    current = setting_integer("simulated_miners") || limit
    seen = setting_integer("simulated_miners_roster")

    {count, roster} =
      cond do
        seen == nil and current == Field.count() and limit > Field.count() ->
          {limit, limit}

        is_integer(seen) and current == seen and seen < limit ->
          {limit, limit}

        seen != limit ->
          {min(current, limit), limit}

        true ->
          {min(current, limit), seen}
      end

    if count != current, do: put_setting("simulated_miners", count)
    if roster != seen, do: put_setting("simulated_miners_roster", roster)

    count
  end

  def set_simulated_miners(count) when is_integer(count) and count >= 0 do
    if count <= simulated_miner_limit() do
      put_setting("simulated_miners", count)
      :ok
    else
      :error
    end
  end

  def set_simulated_miners(_count), do: :error

  defp setting_integer(key) do
    case Repo.get(Setting, key) do
      %{value: value} ->
        case Integer.parse(to_string(value)) do
          {count, ""} when count >= 0 -> count
          _ -> nil
        end

      _ ->
        nil
    end
  end

  defp put_setting(key, value) when is_integer(value) do
    %Setting{key: key}
    |> Setting.changeset(%{key: key, value: Integer.to_string(value)})
    |> Repo.insert!(on_conflict: {:replace, [:value, :updated_at]}, conflict_target: :key)
  end

  defp stored_interval(key, default) do
    case setting_integer(key) do
      ms when is_integer(ms) and ms >= @interval_min and ms <= @interval_max -> ms
      _ -> default
    end
  end

  defp set_interval(key, ms)
       when is_integer(ms) and ms >= @interval_min and ms <= @interval_max do
    put_setting(key, ms)
    if pid = Process.whereis(Nerdminerrace.Race.Clock), do: GenServer.cast(pid, :reschedule)
    :ok
  end

  defp set_interval(_key, _ms), do: :error

  def simulation_enabled? do
    case Repo.get(Control, "simulation") do
      %{enabled: enabled} -> enabled
      nil -> false
    end
  end

  def set_simulation(enabled) when is_boolean(enabled) do
    %Control{key: "simulation"}
    |> Control.changeset(%{key: "simulation", enabled: enabled})
    |> Repo.insert!(on_conflict: {:replace, [:enabled, :updated_at]}, conflict_target: :key)

    if pid = Process.whereis(Nerdminerrace.Race.Clock) do
      GenServer.cast(pid, {:simulation, enabled})
    end

    :ok
  end

  def payout_enabled? do
    case Repo.get(Control, "payout") do
      %{enabled: enabled} -> enabled
      nil -> true
    end
  end

  def set_payout(enabled) when is_boolean(enabled) do
    %Control{key: "payout"}
    |> Control.changeset(%{key: "payout", enabled: enabled})
    |> Repo.insert!(on_conflict: {:replace, [:enabled, :updated_at]}, conflict_target: :key)

    if pid = Process.whereis(Nerdminerrace.Race.Clock) do
      GenServer.cast(pid, {:payout, enabled})
    end

    :ok
  end

  def reset_current_race do
    Nerdminerrace.Shares.Log.clear_open()

    case Process.whereis(Nerdminerrace.Race.Clock) do
      nil ->
        Enum.each(list_open_meetings(), &abort_meeting/1)
        :ok

      pid ->
        GenServer.call(pid, :reset)
    end
  end

  def abort_meeting(meeting) do
    meeting =
      meeting
      |> Meeting.changeset(%{status: "aborted", flag: "none"})
      |> Repo.update!()

    delete_entries(meeting)
    meeting
  end

  def purse do
    Purse
    |> Repo.all()
    |> Map.new(fn row -> {row.place, row.amount} end)
  end

  def save_purse(amounts) when is_map(amounts) do
    Enum.each(1..10, fn place ->
      amount = Map.get(amounts, place, 0.0)

      %Purse{place: place}
      |> Purse.changeset(%{place: place, amount: amount})
      |> Repo.insert!(on_conflict: {:replace, [:amount, :updated_at]}, conflict_target: :place)
    end)

    :ok
  end

  def ensure_miner(address) do
    case get_miner(address) do
      nil ->
        Repo.insert!(%Miner{address: address},
          on_conflict: :nothing,
          conflict_target: :address
        )

        get_miner(address)

      miner ->
        miner
    end
  end

  def list_miners do
    Miner
    |> Repo.all()
    |> Repo.preload(:team)
    |> Map.new(&{&1.address, &1})
  end

  def get_miner(address) do
    Miner
    |> Repo.get(address)
    |> Repo.preload(:team)
  end

  def open_miner(address, password) when is_binary(address) do
    address = String.trim(address)

    cond do
      not known_miner?(address) ->
        {:error, :unknown}

      true ->
        case ensure_miner(address) do
          nil ->
            {:error, :unknown}

          miner ->
            cond do
              is_nil(miner.password_hash) -> {:ok, miner}
              Password.verify(miner.password_hash, password) -> {:ok, miner}
              true -> {:error, :password}
            end
        end
    end
  end

  def known_miner?(address) when is_binary(address) do
    Field.member?(address) or stored_miner?(address) or racing?(address)
  end

  def known_miner?(_address), do: false

  defp stored_miner?(address) do
    Repo.exists?(from m in Miner, where: m.address == ^address)
  end

  defp racing?(address) do
    case Process.whereis(Nerdminerrace.Race.Clock) do
      nil ->
        false

      pid ->
        self() != pid and address in Nerdminerrace.Race.Clock.addresses()
    end
  end

  def set_password(address, password) when is_binary(password) and password != "" do
    miner = Repo.get(Miner, address) || %Miner{address: address}

    miner
    |> Miner.changeset(%{address: address, password_hash: Password.hash(password)})
    |> Repo.insert_or_update()
  end

  def reset_password(address) do
    case Repo.get(Miner, address) do
      nil -> {:error, :unknown}
      miner -> miner |> Miner.changeset(%{password_hash: nil}) |> Repo.update()
    end
  end

  def save_profile(address, attrs) do
    miner = Repo.get(Miner, address) || %Miner{address: address}

    miner
    |> Miner.changeset(Map.put(attrs, :address, address))
    |> Repo.insert_or_update()
  end

  def save_team(address, attrs) do
    miner = get_miner(address)

    cond do
      is_nil(miner) ->
        {:error, :unknown}

      is_nil(miner.team) ->
        %Team{}
        |> Team.changeset(%{
          name: blank_to_nil(attrs["name"]),
          pixels: attrs["pixels"] || %{},
          founder_address: address
        })
        |> Repo.insert()
        |> case do
          {:ok, team} -> miner |> Miner.changeset(%{team_id: team.id}) |> Repo.update()
          {:error, changeset} -> {:error, changeset}
        end

      miner.team.founder_address == address ->
        miner.team
        |> Team.changeset(%{name: blank_to_nil(attrs["name"]), pixels: attrs["pixels"] || %{}})
        |> Repo.update()

      true ->
        {:error, :locked}
    end
  end

  def add_teammate(founder, address) do
    miner = get_miner(founder)

    cond do
      is_nil(miner) or is_nil(miner.team) ->
        {:error, :no_team}

      miner.team.founder_address != founder ->
        {:error, :locked}

      not known_miner?(address) ->
        {:error, :unknown}

      true ->
        teammate = Repo.get(Miner, address) || %Miner{address: address}

        teammate
        |> Miner.changeset(%{address: address, team_id: miner.team.id})
        |> Repo.insert_or_update()
    end
  end

  def open_meeting do
    Meeting
    |> where([m], m.status == "open")
    |> order_by([m], desc: m.inserted_at)
    |> limit(1)
    |> Repo.one()
  end

  def list_open_meetings do
    Meeting
    |> where([m], m.status == "open")
    |> order_by([m], asc: m.class_index, asc: m.inserted_at)
    |> Repo.all()
  end

  def entries(meeting_id) do
    Entry
    |> where([e], e.meeting_id == ^meeting_id)
    |> Repo.all()
  end

  def replace_entries(_meeting, []), do: :ok

  def replace_entries(meeting, cars) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    rows =
      Enum.map(cars, fn car ->
        %{
          id: Ecto.UUID.generate(),
          meeting_id: meeting.id,
          address: car.address,
          distance: car.distance * 1.0,
          samples: [],
          inserted_at: now,
          updated_at: now
        }
      end)

    Repo.insert_all(Entry, rows,
      on_conflict: {:replace, [:distance, :updated_at]},
      conflict_target: [:meeting_id, :address]
    )

    append_samples(meeting, cars)
    :ok
  end

  defp append_samples(meeting, cars) do
    addresses = Enum.map(cars, & &1.address)
    distances = Enum.map(cars, &(&1.distance * 1.0))

    Repo.query!(
      """
      UPDATE race_entries AS e
      SET samples = e.samples || ARRAY[v.distance]::float8[]
      FROM unnest($1::text[], $2::float8[]) AS v(address, distance)
      WHERE e.meeting_id = $3 AND e.address = v.address
      """,
      [addresses, distances, Ecto.UUID.dump!(meeting.id)]
    )
  end

  def delete_entries(%{id: meeting_id}) do
    Repo.delete_all(from e in Entry, where: e.meeting_id == ^meeting_id)
    :ok
  end

  def delete_closed_entries do
    Repo.delete_all(
      from e in Entry,
        join: m in Meeting,
        on: m.id == e.meeting_id,
        where: m.status != "open"
    )

    :ok
  end

  def set_flag(meeting, flag, extra \\ %{}) do
    meeting
    |> Meeting.changeset(Map.merge(%{flag: flag, status: "open"}, extra))
    |> Repo.update!()
  end

  def result_places(meeting_id) do
    Result
    |> where([r], r.meeting_id == ^meeting_id)
    |> Repo.all()
    |> Map.new(&{&1.place, &1})
  end

  def record_result(meeting, car, amount, height) do
    %Result{}
    |> Result.changeset(%{
      meeting_id: meeting.id,
      place: car.rank,
      address: car.address,
      amount: amount,
      points: Order.place_points(car.rank) * 1.0,
      distance: Map.get(car, :distance),
      end_height: height
    })
    |> Repo.insert!()
  end

  @doc """
  BBLU owed for these finishers. A miner who drove less than 1 km is not paid.
  """
  def payout_due(cars, amounts) when is_list(cars) and is_map(amounts) do
    Enum.reduce(cars, 0.0, fn car, sum -> sum + payout_amount(car, amounts) end)
  end

  def payout_amount(car, amounts) when is_map(car) and is_map(amounts) do
    distance = Map.get(car, :distance)

    if is_number(distance) and distance >= 1_000 do
      Order.place_amount(amounts, Map.get(car, :rank))
    else
      0.0
    end
  end

  @doc """
  Paid finishes, newest first. A result with no amount was not a payout.
  """
  def list_payouts(page, page_size \\ 20)

  def list_payouts(page, page_size)
      when is_integer(page) and page >= 1 and is_integer(page_size) and page_size >= 1 do
    page_size = min(page_size, 100)
    total = payout_count()
    pages = max(div(total + page_size - 1, page_size), 1)
    page = min(page, pages)

    rows =
      from(r in Result,
        where: r.amount > ^0.0,
        join: m in Meeting,
        on: m.id == r.meeting_id,
        left_join: miner in Miner,
        on: miner.address == r.address,
        order_by: [desc: r.inserted_at, asc: r.place],
        offset: ^((page - 1) * page_size),
        limit: ^page_size,
        select: %{
          id: r.id,
          place: r.place,
          address: r.address,
          amount: r.amount,
          distance: r.distance,
          end_height: r.end_height,
          paid_at: r.inserted_at,
          series: m.series,
          class_index: m.class_index,
          name: miner.name
        }
      )
      |> Repo.all()

    %{rows: rows, page: page, pages: pages, total: total, page_size: page_size}
  end

  defp payout_count do
    Result
    |> where([r], r.amount > ^0.0)
    |> Repo.aggregate(:count)
  end

  def save_bands(meeting, bands) do
    meeting
    |> Meeting.changeset(%{bands: bands})
    |> Repo.update!()
  end

  def close_meeting(meeting, height) do
    meeting =
      meeting
      |> Meeting.changeset(%{status: "finished", end_height: height, flag: "none"})
      |> Repo.update!()

    delete_entries(meeting)
    close_finished_seasons(height)
    meeting
  end

  def start_meeting(height, opts \\ []) do
    %Meeting{}
    |> Meeting.changeset(%{
      series: Keyword.get(opts, :series, Field.series_name()),
      class_index: Keyword.get(opts, :class_index, 0),
      start_height: height,
      status: "open",
      flag: "none"
    })
    |> Repo.insert!()
  end

  def meeting_label(%{series: series, class_index: index}) when is_integer(index) do
    Classes.label(series, index)
  end

  def meeting_label(%{series: series}), do: series

  def finish_meeting(meeting, cars, amounts, height) do
    cars
    |> Order.rank()
    |> Enum.each(fn car ->
      amount = Order.place_amount(amounts, car.rank)
      record_result(meeting, car, amount, height)
    end)

    close_meeting(meeting, height)
  end

  def season_points(height, series_name \\ nil)

  def season_points(height, series_name) when is_integer(height) do
    series_name = series_name || Field.series_name()
    close_finished_seasons(height)
    points_in(Order.season(height), series_name)
  end

  def close_finished_seasons(height) when is_integer(height) and height >= 0 do
    current = Order.season(height)

    case earliest_season() do
      nil ->
        :ok

      earliest ->
        earliest..(current - 1)//1
        |> Enum.reject(&season_stored?/1)
        |> Enum.each(&write_season/1)

        :ok
    end
  end

  def stored_seasons(series_name \\ nil) do
    series_name = series_name || Field.series_name()

    Season
    |> where([s], s.series == ^series_name)
    |> select([s], s.season)
    |> distinct(true)
    |> order_by([s], desc: s.season)
    |> Repo.all()
  end

  def stored_season_table(season, series_name \\ nil)

  def stored_season_table(season, series_name) when is_integer(season) do
    series_name = series_name || Field.series_name()
    miners = list_miners()

    rows =
      Season
      |> where([s], s.series == ^series_name and s.season == ^season)
      |> order_by([s], asc: s.rank)
      |> Repo.all()

    letters = class_letters(series_name, season, Enum.map(rows, & &1.address))

    Enum.map(rows, fn row ->
      miner = Map.get(miners, row.address)

      %{
        address: row.address,
        name: display_name(miner, row.address),
        points: row.points,
        rank: row.rank,
        class: Map.get(letters, row.address, "A"),
        start_height: row.start_height,
        end_height: row.end_height
      }
    end)
  end

  def season_span(season) when is_integer(season) do
    start_height = season * Field.season_blocks()

    %{
      season: season,
      start_height: start_height,
      end_height: start_height + Field.season_blocks() - 1
    }
  end

  defp earliest_season do
    blocks = Field.season_blocks()

    Result
    |> select([r], min(fragment("div(?, ?)", r.end_height, ^blocks)))
    |> Repo.one()
    |> case do
      nil -> nil
      season -> trunc(number(season))
    end
  end

  defp season_stored?(season) do
    Season
    |> where([s], s.series == ^Field.series_name() and s.season == ^season)
    |> Repo.exists?()
  end

  defp write_season(season) do
    boards = class_boards(%{simulation: simulation_enabled?()})

    list_series()
    |> Enum.each(fn series ->
      addresses =
        boards
        |> Enum.filter(&(&1.series_id == series.id))
        |> Enum.flat_map(& &1.addresses)

      write_series_season(series.name, season, addresses)
    end)
  end

  defp write_series_season(series_name, season, entrants) do
    points = points_in(season, series_name)
    miners = list_miners()
    span = season_span(season)

    addresses =
      entrants
      |> Enum.concat(Map.keys(points))
      |> Enum.uniq()

    addresses
    |> Enum.map(fn address ->
      miner = Map.get(miners, address)

      %{
        address: address,
        name: display_name(miner, address),
        points: Map.get(points, address, 0.0)
      }
    end)
    |> Enum.sort_by(&{-&1.points, &1.name, &1.address})
    |> Enum.with_index(1)
    |> Enum.each(fn {row, rank} ->
      %Season{}
      |> Season.changeset(%{
        season: season,
        series: series_name,
        address: row.address,
        points: row.points,
        rank: rank,
        start_height: span.start_height,
        end_height: span.end_height
      })
      |> Repo.insert!(
        on_conflict: :nothing,
        conflict_target: [:series, :season, :address]
      )
    end)
  end

  defp points_in(season, series_name) do
    start_height = season * Field.season_blocks()
    next_height = start_height + Field.season_blocks()

    Result
    |> join(:inner, [r], m in Meeting, on: m.id == r.meeting_id)
    |> where(
      [r, m],
      r.end_height >= ^start_height and r.end_height < ^next_height and m.series == ^series_name
    )
    |> group_by([r], r.address)
    |> select([r], {r.address, sum(r.points)})
    |> Repo.all()
    |> Map.new(fn {address, points} -> {address, number(points)} end)
  end

  def previous_points(_series_name, height) when not is_integer(height), do: %{}

  def previous_points(series_name, height) when is_binary(series_name) do
    season = Order.season(height)
    if season <= 0, do: %{}, else: points_in(season - 1, series_name)
  end

  defp number(nil), do: 0.0
  defp number(%Decimal{} = value), do: Decimal.to_float(value)
  defp number(value) when is_number(value), do: value * 1.0

  def winners do
    meetings =
      Meeting
      |> where([m], m.status == "finished")
      |> order_by([m], desc: m.end_height, asc: m.class_index)
      |> Repo.all()

    results =
      Result
      |> where([r], r.meeting_id in ^Enum.map(meetings, & &1.id))
      |> order_by([r], asc: r.place)
      |> Repo.all()
      |> Enum.group_by(& &1.meeting_id)

    miners = list_miners()

    Enum.map(meetings, fn meeting ->
      rows = Map.get(results, meeting.id, [])
      winner = winning_result(rows)
      miner = winner && Map.get(miners, winner.address)

      %{
        id: meeting.id,
        series: meeting_label(meeting),
        start_height: meeting.start_height,
        end_height: meeting.end_height,
        address: winner && winner.address,
        name: winner && display_name(miner, winner.address),
        team: miner && miner.team && miner.team.name,
        distance: shown_distance(winner, rows)
      }
    end)
  end

  defp winning_result(results) do
    qualified =
      Enum.find(results, fn result ->
        is_number(result.distance) and result.distance >= 1_000
      end)

    cond do
      qualified -> qualified
      Enum.any?(results, &is_number(&1.distance)) -> nil
      true -> Enum.find(results, &(&1.place == 1))
    end
  end

  defp shown_distance(%{distance: distance}, _rows) when is_number(distance), do: distance
  defp shown_distance(%{}, _rows), do: nil

  defp shown_distance(nil, rows) do
    rows
    |> Enum.map(& &1.distance)
    |> Enum.filter(&is_number/1)
    |> case do
      [] -> nil
      distances -> Enum.max(distances)
    end
  end

  def season_table(height, series_name \\ nil)

  def season_table(height, series_name) when is_integer(height) do
    series_name = series_name || Field.series_name()
    points = season_points(height, series_name)
    miners = list_miners()
    serie = Enum.find(list_series(), &(&1.name == series_name))

    addresses =
      if serie do
        class_boards(%{simulation: simulation_enabled?(), height: height})
        |> Enum.filter(&(&1.series_id == serie.id))
        |> Enum.flat_map(& &1.addresses)
        |> Enum.concat(Map.keys(points))
        |> Enum.uniq()
      else
        Field.addresses()
        |> Enum.concat(Map.keys(points))
        |> Enum.uniq()
      end

    letters = class_letters(series_name, Order.season(height), addresses)

    addresses
    |> Enum.map(fn address ->
      miner = Map.get(miners, address)

      %{
        address: address,
        name: display_name(miner, address),
        points: Map.get(points, address, 0.0)
      }
    end)
    |> Enum.sort_by(&{-&1.points, &1.name, &1.address})
    |> Enum.with_index(1)
    |> Enum.map(fn {row, rank} ->
      row
      |> Map.put(:rank, rank)
      |> Map.put(:class, Map.get(letters, row.address, "A"))
    end)
  end

  def display_name(nil, address), do: Field.short_name(address)

  def display_name(%Miner{name: name}, address) when name in [nil, ""],
    do: Field.short_name(address)

  def display_name(%Miner{name: name}, _address), do: name

  def team_name(%{name: name}) when is_binary(name) and name != "", do: name
  def team_name(_team), do: Defaults.name()

  def team_pixels(%{pixels: pixels}) when is_map(pixels) do
    if Enum.any?(pixels, fn {_key, color} -> color not in [nil, ""] end) do
      pixels
    else
      Defaults.pixels()
    end
  end

  def team_pixels(_team), do: Defaults.pixels()

  def blank_to_nil(value) when value in [nil, ""], do: nil
  def blank_to_nil(value), do: value

  def view(key \\ nil) do
    case Process.whereis(Nerdminerrace.Race.Clock) do
      nil -> static_view(key)
      _pid -> Nerdminerrace.Race.Clock.view(key)
    end
  end

  def class_boards(meta \\ %{}) do
    series = Repo.all(from(s in Series, order_by: [asc: s.position]))
    miners = candidate_miners(meta)
    grouped = Enum.group_by(miners, &place_series(series, &1))
    height = Map.get(meta, :height)

    Enum.flat_map(series, fn serie ->
      members = Map.get(grouped, serie, [])
      previous = previous_points(serie.name, height)

      members
      |> Enum.map(fn miner ->
        Map.put(miner, :points, Map.get(previous, miner.address, 0.0))
      end)
      |> Classes.split()
      |> Enum.map(fn class ->
        %{
          series_id: serie.id,
          series_name: serie.name,
          class_index: class.index,
          letter: class.letter,
          label: Classes.label(serie.name, class.index),
          addresses: Enum.map(class.miners, & &1.address)
        }
      end)
    end)
  end

  def static_view(key \\ nil) do
    boards =
      class_boards(%{
        simulation: simulation_enabled?(),
        count: simulated_miner_count(),
        height: nil
      })

    board = pick(boards, key) || empty_board()
    board_view(board)
  end

  defp board_view(board) do
    miners = list_miners()

    rows =
      board.addresses
      |> Enum.with_index(1)
      |> Enum.map(fn {address, rank} ->
        miner = Map.get(miners, address)
        team = miner && miner.team

        %{
          rank: rank,
          address: address,
          name: display_name(miner, address),
          team: team_name(team),
          pixels: team_pixels(team),
          livery: miner && miner.livery,
          distance: 0.0,
          samples: %{all: [], hour: [], minute: [], five: []},
          delay: nil,
          points: 0.0,
          speed: 0.0,
          speed_parts: [],
          hashrate: nil,
          software: nil
        }
      end)

    %{
      series: board.label,
      series_id: board.series_id,
      series_name: board.series_name,
      class_index: board.class_index,
      height: nil,
      start_height: nil,
      flag: :none,
      yellow_left: 0,
      bands: [],
      sample_count: 0,
      rows: rows
    }
  end

  defp empty_board do
    %{
      series_id: nil,
      series_name: Field.series_name(),
      class_index: 0,
      label: Field.series(),
      addresses: Field.addresses()
    }
  end

  defp candidate_miners(%{pool_roster: true} = meta) do
    hashrates = Map.get(meta, :hashrates) || %{}
    software = Map.get(meta, :software) || %{}
    miners = list_miners()

    for {address, hashrate} <- hashrates,
        is_binary(address),
        is_number(hashrate) and hashrate > 0 do
      miner = Map.get(miners, address)
      label = Map.get(software, address)

      %{
        address: address,
        name: display_name(miner, address),
        software: if(is_binary(label) and label != "", do: label, else: "miner"),
        hashrate: hashrate * 1.0,
        source: true
      }
    end
    |> keep_shared(meta)
  end

  defp candidate_miners(%{simulation: true} = meta) do
    count = Map.get(meta, :count) || simulated_miner_count()
    miners = list_miners()

    Simulate.field(System.system_time(:second), count)
    |> Enum.map(fn {address, sample} ->
      miner = Map.get(miners, address)

      %{
        address: address,
        name: display_name(miner, address),
        software: sample.software,
        hashrate: sample.hashrate,
        source: true
      }
    end)
  end

  defp candidate_miners(meta) do
    software = Map.get(meta, :software) || %{}
    hashrates = Map.get(meta, :hashrates) || %{}
    miners = list_miners()

    Field.addresses()
    |> Enum.map(fn address ->
      miner = Map.get(miners, address)

      %{
        address: address,
        name: display_name(miner, address),
        software: Map.get(software, address),
        hashrate: Map.get(hashrates, address),
        source: true
      }
    end)
    |> keep_shared(meta)
  end

  defp keep_shared(miners, %{share_miners: miners_on_block}) do
    Enum.filter(miners, &MapSet.member?(miners_on_block, &1.address))
  end

  defp keep_shared(miners, _meta), do: miners

  defp place_series(series_list, miner) do
    case Enum.find(series_list, &Series.matches?(&1, miner.software, miner.hashrate)) do
      %Series{} = series ->
        series

      nil ->
        if miner.source and missing_reading?(miner), do: List.first(series_list)
    end
  end

  defp missing_reading?(miner) do
    miner.software in [nil, ""] or is_nil(miner.hashrate)
  end

  defp class_letters(series_name, season, addresses) do
    previous = if season <= 0, do: %{}, else: points_in(season - 1, series_name)
    miners = list_miners()

    addresses
    |> Enum.map(fn address ->
      miner = Map.get(miners, address)

      %{
        address: address,
        name: display_name(miner, address),
        points: Map.get(previous, address, 0.0)
      }
    end)
    |> Classes.split()
    |> Enum.reduce(%{}, fn class, acc ->
      Enum.reduce(class.miners, acc, fn miner, acc ->
        Map.put(acc, miner.address, class.letter)
      end)
    end)
  end
end
