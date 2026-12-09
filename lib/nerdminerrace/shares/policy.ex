defmodule Nerdminerrace.Shares.Policy do
  @moduledoc false

  @top 10

  def top, do: @top

  def better?(candidate, current) do
    cond do
      candidate.difficulty > current.difficulty -> true
      candidate.difficulty < current.difficulty -> false
      true -> DateTime.compare(candidate.observed_at, current.observed_at) == :gt
    end
  end

  def consider(open_shares, nil, share) do
    {:open, take_top(open_shares, share)}
  end

  def consider(_open_shares, closed, share) do
    if better?(share, closed), do: {:closed, share}, else: :drop
  end

  defp take_top(open_shares, share) do
    {others, mine} = Enum.split_with(open_shares, &(&1.miner != share.miner))

    kept =
      [share | Enum.reject(mine, &same?(&1, share))]
      |> Enum.sort_by(&{&1.difficulty, DateTime.to_unix(&1.observed_at, :microsecond)}, :desc)
      |> Enum.take(@top)

    others ++ kept
  end

  defp same?(left, right) do
    left.pool_id == right.pool_id and left.miner == right.miner and left.worker == right.worker and
      left.block_height == right.block_height and left.difficulty == right.difficulty and
      left.network_difficulty == right.network_difficulty and
      DateTime.compare(left.observed_at, right.observed_at) == :eq
  end
end
