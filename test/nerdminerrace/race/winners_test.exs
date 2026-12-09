defmodule Nerdminerrace.Race.WinnersTest do
  use Nerdminerrace.DataCase, async: true

  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.Field

  test "a winner drove at least 1 km, otherwise the race has none" do
    [first, second | _] = Field.addresses()

    short = Race.start_meeting(1, class_index: 0)
    Race.record_result(short, %{rank: 1, address: first, distance: 400}, 0.0, 10)
    Race.record_result(short, %{rank: 2, address: second, distance: 200}, 0.0, 10)
    Race.close_meeting(short, 10)

    passed = Race.start_meeting(20, class_index: 1)
    Race.record_result(passed, %{rank: 1, address: first, distance: 500}, 0.0, 30)
    Race.record_result(passed, %{rank: 2, address: second, distance: 1_500}, 0.0, 30)
    Race.close_meeting(passed, 30)

    earlier = Race.start_meeting(40, class_index: 0)
    Race.record_result(earlier, %{rank: 1, address: first}, 0.0, 50)
    Race.close_meeting(earlier, 50)

    winners = Race.winners()
    assert Enum.map(winners, & &1.id) == [earlier.id, passed.id, short.id]

    legacy = Enum.find(winners, &(&1.id == earlier.id))
    assert legacy.address == first
    assert legacy.distance == nil
    assert legacy.series == "Pocket Miner Serie A"

    qualified = Enum.find(winners, &(&1.id == passed.id))
    assert qualified.address == second
    assert qualified.distance == 1_500
    assert qualified.series == "Pocket Miner Serie B"

    empty = Enum.find(winners, &(&1.id == short.id))
    assert empty.address == nil
    assert empty.name == nil
    assert empty.distance == 400
  end
end
