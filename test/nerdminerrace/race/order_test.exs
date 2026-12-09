defmodule Nerdminerrace.Race.OrderTest do
  use ExUnit.Case, async: true
  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.Field
  alias Nerdminerrace.Race.Order

  test "speed is the sum of the last ten leading-zero values" do
    assert Order.speed([1, 2, 3]) == 6.0
    assert Order.speed(Enum.to_list(1..12)) == Enum.sum(3..12) * 1.0
    assert Order.speed([]) == 0.0
  end

  test "distance is the sum of one-second slices" do
    assert Order.add_slice(0, 4) == 4.0
    assert Order.add_slice(4, 1) == 5.0
  end

  test "delay is empty for the leader and for a stopped miner" do
    assert Order.delay(10, 10, 5) == nil
    assert Order.delay(10, 4, 0) == nil
    assert Order.delay(10, 4, 2) == 3.0
  end

  test "a yellow flag does not change the order" do
    cars = [
      %{rank: 1, distance: 50.0, pre_speed: 20.0, closed_up: false},
      %{rank: 2, distance: 30.0, pre_speed: 40.0, closed_up: false},
      %{rank: 3, distance: 10.0, pre_speed: 4.0, closed_up: false}
    ]

    stepped = Order.yellow_step(cars)

    assert Enum.map(stepped, & &1.rank) == [1, 2, 3]
    assert Enum.at(stepped, 0).distance == 60.0
    assert Enum.at(stepped, 1).distance == 60.0
    assert Enum.at(stepped, 1).closed_up
    assert Enum.at(stepped, 2).distance == 14.0
    refute Enum.at(stepped, 2).closed_up
  end

  test "ties keep the previous order" do
    cars = [
      %{rank: 1, distance: 5.0},
      %{rank: 2, distance: 5.0}
    ]

    assert Enum.map(Order.rank(cars), & &1.rank) == [1, 2]
  end

  test "season changes on a multiple of 2016 blocks" do
    assert Order.season(0) == 0
    assert Order.season(2015) == 0
    assert Order.season(2016) == 1
  end

  test "places 1 to 10 collect points and later places collect none" do
    assert Order.place_points(1) == 25
    assert Order.place_points(2) == 18
    assert Order.place_points(3) == 15
    assert Order.place_points(4) == 12
    assert Order.place_points(5) == 10
    assert Order.place_points(6) == 8
    assert Order.place_points(7) == 6
    assert Order.place_points(8) == 4
    assert Order.place_points(9) == 2
    assert Order.place_points(10) == 1
    assert Order.place_points(11) == 0
  end

  test "elapsed minutes are whole minutes since the race started" do
    assert Order.elapsed_minute(0) == 0
    assert Order.elapsed_minute(59) == 0
    assert Order.elapsed_minute(60) == 1
    assert Order.elapsed_minute(119) == 1
    assert Order.elapsed_minute(120) == 2
  end

  test "a new minute reports ranks gained and lost since the previous minute" do
    [first, second, third | _] = Field.addresses()

    cars = [
      %{address: first, samples: distances(60, 2.0)},
      %{address: second, samples: distances(60, 1.0)},
      %{address: third, samples: distances(60, 3.0)}
    ]

    assert Order.minute_deltas(cars, 59) == %{}

    deltas = Order.minute_deltas(cars, 60)
    assert deltas[third] == 2
    assert deltas[first] == -1
    assert deltas[second] == -1
    assert Order.minute_deltas(cars, 64) == deltas
    assert Order.minute_deltas(cars, 65) == %{}
  end

  test "an unchanged minute reports zero and the second minute uses the previous minute" do
    [first, second | _] = Field.addresses()

    stable = [
      %{address: first, samples: distances(60, 2.0)},
      %{address: second, samples: distances(60, 1.0)}
    ]

    assert Order.minute_deltas(stable, 60) == %{first => 0, second => 0}

    swapped = [
      %{address: first, samples: minute_samples(1.0, 10.0)},
      %{address: second, samples: minute_samples(2.0, 0.0)}
    ]

    assert Order.minute_deltas(swapped, 60)[first] == -1
    assert Order.minute_deltas(swapped, 120)[first] == 1
    assert Order.minute_deltas(swapped, 120)[second] == -1
  end

  test "a finish under 1 km is not paid" do
    amounts = %{1 => 2.5, 2 => 1.8}
    short = %{rank: 1, distance: 999.9}
    exact = %{rank: 1, distance: 1_000}
    far = %{rank: 2, distance: 1_500}

    assert Race.payout_amount(short, amounts) == 0.0
    assert Race.payout_amount(%{rank: 1}, amounts) == 0.0
    assert Race.payout_amount(exact, amounts) == 2.5
    assert Race.payout_due([short, far], amounts) == 1.8
  end

  test "the purse is the sum of places that exist" do
    amounts = %{1 => 2.5, 2 => 1.8, 3 => 1.5}

    assert Order.purse(amounts, 2) == 4.3
    assert Order.purse(amounts, 19) == 5.8
  end

  defp distances(seconds, speed) do
    Enum.map(1..seconds, &(&1 * speed))
  end

  defp minute_samples(first_speed, second_speed) do
    Enum.map(1..120, fn second ->
      if second <= 60 do
        second * first_speed
      else
        60 * first_speed + (second - 60) * second_speed
      end
    end)
  end
end
