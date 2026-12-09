defmodule Nerdminerrace.Race.Classes do
  @moduledoc false

  @max_miners 22
  @min_miners 6

  def max_miners, do: @max_miners
  def min_miners, do: @min_miners

  @doc """
  How many miners each class holds, class A first.

  A class holds at most 22. Every class holds at least 6, except when the
  whole field has fewer than 6: those miners all stay in class A. A remainder
  under 6 is filled by moving miners out of the previous class, so 23 miners
  become 17 and 6.
  """
  def sizes(0), do: []
  def sizes(count) when is_integer(count) and count < @min_miners, do: [count]
  def sizes(count) when is_integer(count) and count <= @max_miners, do: [count]

  def sizes(count) when is_integer(count) and count > @max_miners do
    full = div(count, @max_miners)
    remainder = rem(count, @max_miners)

    cond do
      remainder == 0 ->
        List.duplicate(@max_miners, full)

      remainder >= @min_miners ->
        List.duplicate(@max_miners, full) ++ [remainder]

      true ->
        borrowed = @min_miners - remainder
        List.duplicate(@max_miners, full - 1) ++ [@max_miners - borrowed, @min_miners]
    end
  end

  @doc """
  Split miners into classes. The highest points are class A.
  A tie follows the name, then the address.
  """
  def split(miners) when is_list(miners) do
    ranked =
      Enum.sort_by(miners, fn miner ->
        {-points(miner), name(miner), miner.address}
      end)

    {classes, _rest} =
      sizes(length(ranked))
      |> Enum.with_index()
      |> Enum.reduce({[], ranked}, fn {size, index}, {classes, rest} ->
        {taken, rest} = Enum.split(rest, size)

        class = %{
          index: index,
          letter: letter(index),
          miners: taken
        }

        {classes ++ [class], rest}
      end)

    classes
  end

  def letter(index) when is_integer(index) and index >= 0 do
    index
    |> Stream.iterate(fn n -> div(n, 26) - 1 end)
    |> Enum.take_while(&(&1 >= 0))
    |> Enum.map(fn n -> <<?A + rem(n, 26)>> end)
    |> Enum.reverse()
    |> IO.iodata_to_binary()
  end

  def label(name, index) when is_binary(name) and is_integer(index) do
    name <> " " <> letter(index)
  end

  @doc """
  Class A pays the saved amounts. Each following class pays one tenth of the
  class before it. The divisor is the same in every series.
  """
  def scale_purse(amounts, index) when is_map(amounts) and is_integer(index) and index >= 0 do
    Map.new(amounts, fn {place, amount} -> {place, scale_amount(amount, index)} end)
  end

  def scale_amount(amount, 0) when is_number(amount), do: amount * 1.0

  def scale_amount(amount, index) when is_number(amount) and is_integer(index) and index > 0 do
    amount
    |> Kernel.*(1.0)
    |> Decimal.from_float()
    |> Decimal.div(Decimal.new(Integer.pow(10, index)))
    |> Decimal.round(8)
    |> Decimal.to_float()
  end

  defp points(%{points: points}) when is_number(points), do: points * 1.0
  defp points(_miner), do: 0.0

  defp name(%{name: name}) when is_binary(name) and name != "", do: name
  defp name(%{address: address}), do: address
end
