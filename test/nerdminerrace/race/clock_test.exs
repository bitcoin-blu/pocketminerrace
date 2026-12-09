defmodule Nerdminerrace.Race.ClockTest do
  use Nerdminerrace.DataCase, async: false

  alias Nerdminerrace.Format
  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.{Clock, Field, Meeting}
  alias Nerdminerrace.Shares.Log

  test "reset clears the open race and starts again at zero" do
    address = hd(Field.addresses())
    meeting = Race.start_meeting(40, series: "Pocket Miner Serie", class_index: 0)
    Race.replace_entries(meeting, [%{address: address, distance: 80.0, samples: [40.0, 80.0]}])

    pid = start_supervised!(Clock)
    assert Race.reset_current_race() == :ok

    assert Repo.get!(Meeting, meeting.id).status == "aborted"
    assert Race.entries(meeting.id) == []
    assert Race.result_places(meeting.id) == %{}

    state = :sys.get_state(pid)

    assert Enum.all?(state.boards, fn board ->
             board.flag == :none and board.bands == [] and
               Enum.all?(board.cars, fn car -> car.distance == 0.0 and car.samples == [] end)
           end)

    assert state.pool_roster
    assert state.boards == []
  end

  test "the clock starts with simulation off" do
    Race.set_simulation(true)
    pid = start_supervised!(Clock)
    state = :sys.get_state(pid)

    refute state.simulation
    refute Race.simulation_enabled?()
  end

  test "reset seats only miners with a live hashrate and a share on the current block" do
    [active, idle, quiet | _] = Field.addresses()
    pid = start_supervised!(Clock)
    _ = :sys.get_state(pid)

    :sys.replace_state(pid, fn state ->
      %{
        state
        | hashrates: %{active => 120_000.0, idle => 0.0, quiet => 80_000.0},
          software: %{
            active => "NerdMiner",
            idle => "NerdMiner",
            quiet => "NerdMiner"
          }
      }
    end)

    assert Race.reset_current_race() == :ok
    state = :sys.get_state(pid)
    assert Enum.flat_map(state.boards, & &1.addresses) == []

    assert {:ok, _} =
             Log.record(%{
               pool_id: Field.pool(),
               block_height: 40,
               difficulty: 1.0,
               network_difficulty: 1.0,
               miner: active,
               worker: "",
               user_agent: "NerdMiner",
               source: nil,
               hash: "0000aa",
               observed_at: DateTime.utc_now()
             })

    send(pid, :collect)
    state = :sys.get_state(pid)
    addresses = Enum.flat_map(state.boards, & &1.addresses)

    assert active in addresses
    refute idle in addresses
    refute quiet in addresses

    refute Enum.any?(state.boards, fn board ->
             Enum.any?(board.cars, &(&1.address == quiet))
           end)
  end

  test "open shares on the block being mined set a live miner's speed" do
    address = "bb1q6ef2lf8vu0ak28etcvjz0vpxkczd2v4jaq9jwn"
    hash = "000000ea7e98723aaa81d8ab7f028cae386a1ed43abdd81ca969c1d962724d1f"
    bits = Format.leading_zero_bits(hash)

    assert {:ok, _} =
             Log.record(%{
               pool_id: Field.pool(),
               block_height: 59_862,
               difficulty: 1.0,
               network_difficulty: 1.0,
               miner: address,
               worker: "",
               user_agent: "NerdMinerV2",
               source: nil,
               hash: hash,
               observed_at: DateTime.utc_now()
             })

    pid = start_supervised!(Clock)
    _ = :sys.get_state(pid)

    serie = Enum.find(Race.list_series(), &(&1.name == "Pocket Miner Serie"))
    meeting = Race.start_meeting(59_861, series: serie.name, class_index: 0)

    :sys.replace_state(pid, fn state ->
      board = %{
        series_id: serie.id,
        series_name: serie.name,
        class_index: 0,
        label: "Pocket Miner Serie A",
        addresses: [address],
        meeting: meeting,
        height: 9_999_999,
        flag: :none,
        yellow_left: 0,
        yellow_from: 0,
        bands: [],
        cars: [%{address: address, distance: 0.0, samples: [], rank: 1, speed: 0.0}],
        speeds: %{},
        pre_speeds: %{},
        closed: %{address => false}
      }

      %{
        state
        | simulation: false,
          simulated: nil,
          pool_roster: true,
          hashrates: %{address => 92_000.0},
          software: %{address => "NerdMinerV2"},
          boards: [board],
          height: 9_999_999
      }
    end)

    send(pid, :collect)
    state = :sys.get_state(pid)
    board = Enum.find(state.boards, &(address in &1.addresses))
    car = Enum.find(board.cars, &(&1.address == address))

    assert bits == 24
    assert car.speed == bits * 1.0

    assert [%{hash: ^hash, bits: ^bits, block_height: 59_862, observed_at: observed_at}] =
             board.speed_parts[address]

    assert %DateTime{} = observed_at
    assert {:ok, _} = Race.open_miner(address, "")
  end

  test "a new race clears that miner's open shares and speed starts at zero" do
    address = hd(Field.addresses())
    other = Enum.at(Field.addresses(), 1)
    hash = "000000ea7e98723aaa81d8ab7f028cae386a1ed43abdd81ca969c1d962724d1f"

    pid = start_supervised!(Clock)
    _ = :sys.get_state(pid)

    assert {:ok, _} = record_share(address, hash, 20.0, 1)
    assert {:ok, _} = record_share(other, hash, 5.0, 2)

    :sys.replace_state(pid, fn state ->
      state
      |> Map.put(:chain_height, 80_000)
      |> Map.merge(%{
        simulation: false,
        simulated: nil,
        pool_roster: true,
        hashrates: %{address => 92_000.0},
        software: %{address => "NerdMinerV2"},
        boards: []
      })
    end)

    send(pid, :collect)
    send(pid, :collect)
    state = :sys.get_state(pid)
    board = Enum.find(state.boards, &(address in &1.addresses))
    car = Enum.find(board.cars, &(&1.address == address))

    assert board.meeting.status == "open"
    assert car.speed == 0.0
    assert board.speed_parts[address] == []
    assert Enum.map(Log.list_current(Field.pool()), & &1.miner) == [other]
  end

  test "a race minute drops the oldest share even when it is the best" do
    address = hd(Field.addresses())
    best = "000000ea7e98723aaa81d8ab7f028cae386a1ed43abdd81ca969c1d962724d1f"
    later = "0f" <> String.duplicate("f", 62)
    later_bits = Format.leading_zero_bits(later)

    pid = start_supervised!(Clock)
    _ = :sys.get_state(pid)

    assert {:ok, _} = record_share(address, best, 50.0, 1)
    assert {:ok, _} = record_share(address, later, 1.0, 2)

    serie = Enum.find(Race.list_series(), &(&1.name == "Pocket Miner Serie"))
    meeting = Race.start_meeting(80_000, series: serie.name, class_index: 0)

    :sys.replace_state(pid, fn state ->
      board = %{
        series_id: serie.id,
        series_name: serie.name,
        class_index: 0,
        label: "Pocket Miner Serie A",
        addresses: [address],
        meeting: meeting,
        height: 9_999_999,
        flag: :none,
        yellow_left: 0,
        yellow_from: 0,
        bands: [],
        cars: [
          %{
            address: address,
            distance: 0.0,
            samples: List.duplicate(0.0, 59),
            rank: 1,
            speed: 0.0
          }
        ],
        speeds: %{},
        pre_speeds: %{},
        closed: %{address => false}
      }

      %{
        state
        | simulation: false,
          simulated: nil,
          pool_roster: true,
          hashrates: %{address => 92_000.0},
          software: %{address => "NerdMinerV2"},
          boards: [board],
          height: 9_999_999
      }
    end)

    send(pid, :collect)
    state = :sys.get_state(pid)
    board = Enum.find(state.boards, &(address in &1.addresses))
    car = Enum.find(board.cars, &(&1.address == address))

    assert later_bits == 4
    assert car.speed == later_bits * 1.0
    assert [%{hash: ^later}] = board.speed_parts[address]
    assert Enum.map(Log.list_current(Field.pool()), & &1.hash) == [later]
  end

  defp record_share(address, hash, difficulty, second) do
    Log.record(%{
      pool_id: Field.pool(),
      block_height: 80_000,
      difficulty: difficulty,
      network_difficulty: 1.0,
      miner: address,
      worker: "",
      user_agent: "NerdMinerV2",
      source: nil,
      hash: hash,
      observed_at: DateTime.from_unix!(second)
    })
  end
end
