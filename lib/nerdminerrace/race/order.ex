defmodule Nerdminerrace.Race.Order do
  @moduledoc false

  alias Nerdminerrace.Race.Field

  @yellow_speed 10.0
  @minute_seconds 60
  @flash_seconds 5

  def speed(bits) when is_list(bits) do
    bits
    |> Enum.filter(&is_integer/1)
    |> Enum.sort(:desc)
    |> Enum.take(10)
    |> Enum.sum()
    |> Kernel.*(1.0)
  end

  def add_slice(distance, speed) when is_number(distance) and is_number(speed) do
    distance * 1.0 + speed * 1.0
  end

  def delay(_leader, _distance, speed) when speed <= 0, do: nil
  def delay(leader, distance, _speed) when leader <= distance, do: nil

  def delay(leader, distance, speed) do
    (leader - distance) / speed
  end

  def season(height) when is_integer(height) and height >= 0 do
    div(height, Field.season_blocks())
  end

  def purse(amounts, count) when is_map(amounts) and is_integer(count) do
    1..min(count, 10)
    |> Enum.reduce(0.0, fn place, sum ->
      sum + Map.get(amounts, place, 0.0)
    end)
  end

  def place_amount(amounts, place) when is_map(amounts) do
    Map.get(amounts, place, 0.0)
  end

  @place_points %{
    1 => 25,
    2 => 18,
    3 => 15,
    4 => 12,
    5 => 10,
    6 => 8,
    7 => 6,
    8 => 4,
    9 => 2,
    10 => 1
  }

  @doc """
  Places 1 to 10 collect points after a finished race. Every later place
  collects nothing. The score does not depend on the BBLU paid.
  """
  def place_points(place) when is_integer(place), do: Map.get(@place_points, place, 0)

  @doc """
  One yellow-flag second.

  Cars keep their order. Rank 1 runs at 10 m/s. A car behind keeps the speed
  it had before the flag until it reaches the car ahead, then runs at 10 and
  does not pass.
  """
  def yellow_step(cars) when is_list(cars) do
    cars
    |> Enum.sort_by(& &1.rank)
    |> Enum.reduce({[], nil}, fn car, {acc, ahead} ->
      {speed, closed?} =
        cond do
          car.rank == 1 ->
            {@yellow_speed, true}

          car.closed_up ->
            {@yellow_speed, true}

          true ->
            {car.pre_speed * 1.0, false}
        end

      distance = add_slice(car.distance, speed)

      {distance, closed?} =
        if ahead && distance >= ahead.distance do
          {ahead.distance, true}
        else
          {distance, closed?}
        end

      next = Map.merge(car, %{distance: distance, closed_up: closed?, speed: speed})
      {[next | acc], next}
    end)
    |> elem(0)
    |> Enum.reverse()
  end

  def rank(cars) when is_list(cars) do
    cars
    |> Enum.sort_by(fn car -> {-car.distance, car.rank} end)
    |> Enum.with_index(1)
    |> Enum.map(fn {car, rank} -> %{car | rank: rank} end)
  end

  @doc """
  Whole minutes of race time. Zero until the race has run for 60 seconds.
  """
  def elapsed_minute(count) when is_integer(count) and count >= 0, do: div(count, @minute_seconds)
  def elapsed_minute(_count), do: 0

  @doc """
  Ranks gained since the previous minute, frozen at the minute boundary.

  Positive means the car moved up. The map is empty except for the first
  #{@flash_seconds} seconds of each minute after the first.
  """
  def minute_deltas(cars, count)
      when is_list(cars) and cars != [] and is_integer(count) and count >= @minute_seconds and
             rem(count, @minute_seconds) < @flash_seconds do
    minute = div(count, @minute_seconds)
    earlier = (minute - 1) * @minute_seconds
    later = minute * @minute_seconds
    {previous, current} = boundary_ranks(cars, earlier, later)

    Map.new(current, fn {address, rank} ->
      {address, Map.fetch!(previous, address) - rank}
    end)
  end

  def minute_deltas(_cars, _count), do: %{}

  defp boundary_ranks(cars, earlier, later) do
    initial = initial_cars(cars)
    streams = sample_streams(cars)

    {previous, current, _streams} =
      Enum.reduce(1..later, {rank_map(initial), initial, streams}, fn second, acc ->
        {previous, ranked, streams} = acc
        {stepped, streams} = step_distances(ranked, streams)
        ranked = rank(stepped)
        previous = if second == earlier, do: rank_map(ranked), else: previous
        {previous, ranked, streams}
      end)

    {previous, rank_map(current)}
  end

  defp step_distances(cars, streams) do
    Enum.map_reduce(cars, streams, fn car, streams ->
      {distance, rest} =
        case Map.fetch!(streams, car.address) do
          [distance | rest] -> {distance * 1.0, rest}
          [] -> {car.distance, []}
        end

      {%{car | distance: distance}, Map.put(streams, car.address, rest)}
    end)
  end

  defp initial_cars(cars) do
    known = MapSet.new(cars, & &1.address)

    present =
      Field.addresses()
      |> Enum.filter(&MapSet.member?(known, &1))

    extras =
      cars
      |> Enum.map(& &1.address)
      |> Enum.reject(&(&1 in present))

    (present ++ extras)
    |> Enum.with_index(1)
    |> Enum.map(fn {address, rank} ->
      %{address: address, distance: 0.0, rank: rank}
    end)
  end

  defp sample_streams(cars) do
    Map.new(cars, fn car -> {car.address, sample_list(car)} end)
  end

  defp sample_list(%{samples: samples}) when is_list(samples), do: samples
  defp sample_list(_car), do: []

  defp rank_map(cars), do: Map.new(cars, &{&1.address, &1.rank})
end
