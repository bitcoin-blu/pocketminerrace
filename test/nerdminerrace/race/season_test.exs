defmodule Nerdminerrace.Race.SeasonTest do
  use Nerdminerrace.DataCase, async: true

  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.Field

  test "places 1 to 10 add points, and a new season stores the last one at zero" do
    [first, second | _] = Field.addresses()
    eleventh = Enum.at(Field.addresses(), 10)

    first_race = Race.start_meeting(1)
    assert Race.record_result(first_race, %{rank: 1, address: first}, 0.0, 10).points == 25.0
    assert Race.record_result(first_race, %{rank: 2, address: second}, 0.0, 10).points == 18.0
    assert Race.record_result(first_race, %{rank: 11, address: eleventh}, 0.0, 10).points == 0.0
    Race.close_meeting(first_race, 10)

    second_race = Race.start_meeting(20)
    Race.record_result(second_race, %{rank: 1, address: first}, 2.5, 30)
    Race.close_meeting(second_race, 30)

    assert Race.season_points(100)[first] == 50.0
    assert Race.season_points(100)[second] == 18.0
    assert Race.stored_seasons() == []

    next_race = Race.start_meeting(2016)
    Race.record_result(next_race, %{rank: 1, address: second}, 0.0, 2016)
    Race.close_meeting(next_race, 2016)

    assert Race.season_points(2016)[second] == 25.0
    assert Race.season_points(2016)[first] == nil
    assert Race.stored_seasons() == [0]

    stored = Race.stored_season_table(0)
    assert length(stored) == length(Field.addresses())
    assert Enum.find(stored, &(&1.address == first)).points == 50.0
    assert Enum.find(stored, &(&1.address == first)).rank == 1
    assert Enum.find(stored, &(&1.address == second)).points == 18.0
    assert hd(stored).start_height == 0
    assert hd(stored).end_height == 2015

    Race.close_finished_seasons(2016)
    assert length(Race.stored_season_table(0)) == length(Field.addresses())
  end

  test "a season with no races is stored as zeros between two scored seasons" do
    [first | _] = Field.addresses()

    opening = Race.start_meeting(1)
    Race.record_result(opening, %{rank: 1, address: first}, 2.5, 10)
    Race.close_meeting(opening, 10)

    later = Race.start_meeting(4032)
    Race.record_result(later, %{rank: 1, address: first}, 0.0, 4032)
    Race.close_meeting(later, 4032)

    assert Race.stored_seasons() == [1, 0]
    assert Enum.all?(Race.stored_season_table(1), &(&1.points == 0.0))
    assert Race.season_points(4032)[first] == 25.0
    assert Enum.find(Race.stored_season_table(0), &(&1.address == first)).points == 25.0
  end
end
