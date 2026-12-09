defmodule Nerdminerrace.Race.SeriesTest do
  use Nerdminerrace.DataCase, async: true

  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.Field

  test "three series take any software and split on hashrate" do
    series = Race.list_series()
    assert Enum.map(series, & &1.name) == ["Pocket Miner Serie", "Mini Miner Serie", "AXE Serie"]
    assert Enum.map(series, & &1.software_pattern) == [".*", ".*", ".*"]

    assert Enum.map(series, &{&1.hashrate_min, &1.hashrate_max}) == [
             {0.0, 500_000.0},
             {500_000.0, 1_000_000_000.0},
             {1_000_000_000.0, 20_000_000_000_000.0}
           ]

    address = hd(Field.addresses())

    assert series_for(address, "cgminer", 500_000.0) == "Pocket Miner Serie"
    assert series_for(address, "bitaxe", 500_001.0) == "Mini Miner Serie"
    assert series_for(address, "NerdMiner", 1_000_000_000.0) == "Mini Miner Serie"
    assert series_for(address, "bitaxe", 1_200_000_000_000.0) == "AXE Serie"
  end

  test "class A follows the previous season points" do
    [first, second | _] = Field.addresses()
    meeting = Race.start_meeting(1)
    Race.record_result(meeting, %{rank: 1, address: second}, 2.5, 10)
    Race.close_meeting(meeting, 10)

    [board | _] = Race.class_boards(%{simulation: false, height: 2016})

    assert board.label == "Pocket Miner Serie A"
    assert hd(board.addresses) == second
    assert hd(board.addresses) != first
  end

  test "class A pays the wallet and class B pays one tenth" do
    assert Race.class_purse(0)[1] == 2.5
    assert Race.class_purse(1)[1] == 0.25
    assert Race.class_purse(1)[10] == 0.01
  end

  test "a pool roster keeps miners with a live hashrate" do
    [active, idle | _] = Field.addresses()

    boards =
      Race.class_boards(%{
        simulation: false,
        pool_roster: true,
        height: nil,
        software: %{active => "NerdMiner", idle => "NerdMiner"},
        hashrates: %{active => 80_000.0, idle => 0.0}
      })

    addresses = Enum.flat_map(boards, & &1.addresses)
    assert active in addresses
    refute idle in addresses
    assert hd(boards).series_name == "Pocket Miner Serie"
  end

  test "a pool roster drops a miner with no share on the current block" do
    [active, quiet | _] = Field.addresses()

    boards =
      Race.class_boards(%{
        simulation: false,
        pool_roster: true,
        height: nil,
        software: %{active => "NerdMiner", quiet => "NerdMiner"},
        hashrates: %{active => 80_000.0, quiet => 90_000.0},
        share_miners: MapSet.new([active])
      })

    addresses = Enum.flat_map(boards, & &1.addresses)
    assert active in addresses
    refute quiet in addresses
  end

  test "a simulated field past 22 opens a second pocket class" do
    boards =
      Race.class_boards(%{
        simulation: true,
        count: 26,
        height: nil
      })

    assert Enum.map(boards, & &1.label) == ["Pocket Miner Serie A", "Pocket Miner Serie B"]
    assert Enum.map(boards, &length(&1.addresses)) == [20, 6]
  end

  defp series_for(address, software, hashrate) do
    boards =
      Race.class_boards(%{
        simulation: false,
        software: %{address => software},
        hashrates: %{address => hashrate},
        height: nil
      })

    Enum.find_value(boards, fn board ->
      if address in board.addresses, do: board.series_name
    end)
  end

  test "an invalid software pattern is rejected" do
    pocket = Enum.find(Race.list_series(), &(&1.position == 0))

    assert {:error, changeset} =
             Race.update_series(pocket.id, %{
               "name" => "Pocket Miner Serie",
               "software_pattern" => "(",
               "hashrate_min" => "0",
               "hashrate_max" => "5000000"
             })

    assert "is not a valid regular expression" in errors_on(changeset).software_pattern
  end
end
