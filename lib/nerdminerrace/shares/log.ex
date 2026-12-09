defmodule Nerdminerrace.Shares.Log do
  @moduledoc false

  import Ecto.Query
  alias Nerdminerrace.Repo
  alias Nerdminerrace.Shares.{KeptShare, Policy}

  def record(attrs) when is_map(attrs) do
    share = normalize(attrs)

    Repo.transaction(fn ->
      close_older(share.pool_id, share.block_height)

      open_shares = open_for_miner(share.pool_id, share.block_height, share.miner)
      closed = get_closed(share.pool_id, share.block_height)

      case Policy.consider(open_shares, closed, share) do
        :drop ->
          :ok

        {:closed, best} ->
          if closed, do: Repo.delete!(closed)
          insert!(best, false)

        {:open, list} ->
          replace_miner_open(share, list)
      end
    end)
  end

  def list_pool(pool_id) do
    KeptShare
    |> where([s], s.pool_id == ^pool_id)
    |> order_by([s], desc: s.open, desc: s.difficulty, desc: s.block_height)
    |> Repo.all()
  end

  def list_miner(pool_id, miner) do
    KeptShare
    |> where([s], s.pool_id == ^pool_id and s.miner == ^miner)
    |> order_by([s], desc: s.open, desc: s.difficulty, desc: s.block_height)
    |> Repo.all()
  end

  def list_open_miner(pool_id, miner) do
    KeptShare
    |> where([s], s.pool_id == ^pool_id and s.miner == ^miner and s.open == true)
    |> Repo.all()
  end

  def list_open_at(pool_id, height) when is_binary(pool_id) and is_integer(height) do
    KeptShare
    |> where([s], s.pool_id == ^pool_id and s.block_height == ^height and s.open == true)
    |> Repo.all()
  end

  @doc """
  Drops every miner's open top-ten table.

  Closed blocks keep their one best share. The copier cursor stays where it
  is, so shares already copied are not read again. The next accepted share
  starts a new table.
  """
  def clear_open do
    Repo.delete_all(from s in KeptShare, where: s.open == true)
    :ok
  end

  @doc """
  Drops the open top-ten table for these miners only.

  Closed shares stay. Other miners keep their open shares. A new race uses
  this so those miners start with an empty table and speed 0.
  """
  def clear_open_miners(_pool_id, []), do: :ok

  def clear_open_miners(pool_id, miners) when is_binary(pool_id) and is_list(miners) do
    Repo.delete_all(
      from s in KeptShare,
        where: s.pool_id == ^pool_id and s.open == true and s.miner in ^miners
    )

    :ok
  end

  @doc """
  Deletes the oldest open share of each miner.

  Age is `observed_at`, then id. Difficulty does not protect a share: the
  best share is removed when it is the oldest. One share per miner, so a
  miner who stops submitting is empty after ten minutes of a race.
  """
  def drop_oldest_open(_pool_id, []), do: :ok

  def drop_oldest_open(pool_id, miners) when is_binary(pool_id) and is_list(miners) do
    ids =
      KeptShare
      |> where([s], s.pool_id == ^pool_id and s.open == true and s.miner in ^miners)
      |> order_by([s], asc: s.observed_at, asc: s.id)
      |> select([s], {s.miner, s.id})
      |> Repo.all()
      |> Enum.uniq_by(fn {miner, _id} -> miner end)
      |> Enum.map(fn {_miner, id} -> id end)

    if ids != [] do
      Repo.delete_all(from s in KeptShare, where: s.id in ^ids)
    end

    :ok
  end

  @doc """
  Open shares for the block miners are working on.

  That height is the mining template, one above `getblockcount`. The node
  tip is the last block already found, so a lookup at the tip misses the
  shares that are still open.
  """
  def list_current(pool_id) when is_binary(pool_id) do
    height =
      KeptShare
      |> where([s], s.pool_id == ^pool_id and s.open == true)
      |> select([s], max(s.block_height))
      |> Repo.one()

    case height do
      nil -> []
      height -> list_open_at(pool_id, height)
    end
  end

  def replace_snapshot(rows) when is_list(rows) do
    tips =
      rows
      |> Enum.group_by(& &1.pool_id)
      |> Map.new(fn {pool, list} -> {pool, Enum.max_by(list, & &1.block_height).block_height} end)

    now = DateTime.utc_now() |> DateTime.truncate(:second)

    entries =
      rows
      |> Enum.map(fn row ->
        %{
          id: Ecto.UUID.generate(),
          pool_id: row.pool_id,
          block_height: row.block_height,
          difficulty: row.difficulty * 1.0,
          network_difficulty: row.network_difficulty * 1.0,
          miner: row.miner,
          worker: row.worker || "",
          user_agent: row.user_agent,
          source: row.source,
          hash: row.hash,
          observed_at: row.observed_at,
          open: row.block_height == Map.fetch!(tips, row.pool_id),
          inserted_at: now,
          updated_at: now
        }
      end)
      |> Enum.uniq_by(
        &{&1.pool_id, &1.miner, &1.worker, &1.block_height, &1.difficulty, &1.network_difficulty,
         &1.observed_at}
      )

    Repo.transaction(fn ->
      Repo.delete_all(KeptShare)
      entries |> Enum.chunk_every(500) |> Enum.each(&Repo.insert_all(KeptShare, &1))
    end)
  end

  def cursor do
    case Repo.query("SELECT last_observed_at FROM share_cursor WHERE id = 1") do
      {:ok, %{rows: [[at]]}} when not is_nil(at) -> to_datetime(at)
      _ -> nil
    end
  end

  def put_block_hash(pool_id, height, miner, hash)
      when is_binary(pool_id) and is_integer(height) and is_binary(miner) and is_binary(hash) do
    Repo.update_all(
      from(s in KeptShare,
        where:
          s.pool_id == ^pool_id and s.block_height == ^height and s.miner == ^miner and
            s.difficulty >= s.network_difficulty and (is_nil(s.hash) or s.hash != ^hash)
      ),
      set: [hash: hash]
    )
  end

  def put_cursor(%DateTime{} = at) do
    Repo.query!(
      """
      INSERT INTO share_cursor (id, last_observed_at) VALUES (1, $1)
      ON CONFLICT (id) DO UPDATE SET last_observed_at = EXCLUDED.last_observed_at
      """,
      [at]
    )

    :ok
  end

  defp close_older(pool_id, height) do
    heights =
      KeptShare
      |> where([s], s.pool_id == ^pool_id and s.open == true and s.block_height < ^height)
      |> select([s], s.block_height)
      |> distinct(true)
      |> Repo.all()

    Enum.each(heights, &close_height(pool_id, &1))
  end

  defp close_height(pool_id, height) do
    open_shares = list_open(pool_id, height)

    case open_shares do
      [] ->
        :ok

      shares ->
        best =
          Enum.max_by(shares, &{&1.difficulty, DateTime.to_unix(&1.observed_at, :microsecond)})

        Repo.delete_all(
          from s in KeptShare,
            where: s.pool_id == ^pool_id and s.block_height == ^height and s.open == true
        )

        insert!(best, false)
    end
  end

  defp list_open(pool_id, height) do
    Repo.all(
      from s in KeptShare,
        where: s.pool_id == ^pool_id and s.block_height == ^height and s.open == true
    )
  end

  defp open_for_miner(pool_id, height, miner) do
    Repo.all(
      from s in KeptShare,
        where:
          s.pool_id == ^pool_id and s.block_height == ^height and s.miner == ^miner and
            s.open == true
    )
  end

  defp get_closed(pool_id, height) do
    Repo.one(
      from s in KeptShare,
        where: s.pool_id == ^pool_id and s.block_height == ^height and s.open == false,
        limit: 1
    )
  end

  defp replace_miner_open(share, shares) do
    Repo.delete_all(
      from s in KeptShare,
        where:
          s.pool_id == ^share.pool_id and s.block_height == ^share.block_height and
            s.miner == ^share.miner and s.open == true
    )

    shares
    |> Enum.filter(&(&1.miner == share.miner))
    |> Enum.each(&insert!(&1, true))
  end

  defp insert!(share, open) do
    attrs = share |> share_attrs() |> Map.put(:open, open)

    %KeptShare{}
    |> KeptShare.changeset(attrs)
    |> Repo.insert!()
  end

  defp share_attrs(%KeptShare{} = share) do
    Map.take(Map.from_struct(share), [
      :pool_id,
      :block_height,
      :difficulty,
      :network_difficulty,
      :miner,
      :worker,
      :user_agent,
      :source,
      :hash,
      :observed_at
    ])
  end

  defp share_attrs(share) when is_map(share), do: share

  defp blank_hash(hash) when hash in [nil, ""], do: nil
  defp blank_hash(hash) when is_binary(hash), do: hash

  defp to_datetime(%DateTime{} = at), do: at
  defp to_datetime(%NaiveDateTime{} = at), do: DateTime.from_naive!(at, "Etc/UTC")

  defp normalize(attrs) do
    observed_at = attrs.observed_at || attrs[:created]

    %{
      pool_id: attrs.pool_id,
      block_height: attrs.block_height,
      difficulty: attrs.difficulty * 1.0,
      network_difficulty: attrs.network_difficulty * 1.0,
      miner: attrs.miner,
      worker: attrs.worker || "",
      user_agent: attrs.user_agent,
      source: attrs.source,
      hash: blank_hash(attrs[:hash]),
      observed_at: observed_at,
      open: true
    }
  end
end
