defmodule Nerdminerrace.Shares.LogTest do
  use Nerdminerrace.DataCase, async: false

  alias Nerdminerrace.Shares.Log

  test "keeps ten open shares and one best share after the next block" do
    Enum.each(1..12, fn n ->
      assert {:ok, _} = Log.record(share(n, 10, n))
    end)

    open = Enum.filter(Log.list_pool("BBLU-TEST"), & &1.open)
    assert length(open) == 10
    assert Enum.map(open, & &1.difficulty) == Enum.map(12..3//-1, &(&1 * 1.0))

    assert {:ok, _} = Log.record(share(4, 11, 1))

    rows = Log.list_pool("BBLU-TEST")
    closed = Enum.filter(rows, &(not &1.open))
    open = Enum.filter(rows, & &1.open)

    assert length(closed) == 1
    assert hd(closed).block_height == 10
    assert hd(closed).difficulty == 12.0
    assert Enum.map(open, & &1.block_height) == [11]
  end

  test "keeps another miner's low share on the open block and one best share after it closes" do
    Enum.each(1..12, fn n ->
      assert {:ok, _} = Log.record(share(n, 10, n))
    end)

    other = "bc1qotherlowdifficulty000000000000000000000"
    assert {:ok, _} = Log.record(%{share(0.01, 10, 30) | miner: other})

    open = Enum.filter(Log.list_pool("BBLU-TEST"), & &1.open)
    assert Enum.count(open, &(&1.miner != other)) == 10
    assert Enum.any?(open, &(&1.miner == other and &1.difficulty == 0.01))

    assert {:ok, _} = Log.record(share(1, 11, 40))

    rows = Log.list_pool("BBLU-TEST")
    closed = Enum.filter(rows, &(not &1.open and &1.block_height == 10))
    assert length(closed) == 1
    assert hd(closed).difficulty == 12.0
    refute Enum.any?(closed, &(&1.miner == other))
  end

  test "recording one miner leaves the other miner's open share in place" do
    other = "bc1qotherlowdifficulty000000000000000000000"
    assert {:ok, _} = Log.record(share(5, 10, 1))
    assert {:ok, _} = Log.record(%{share(1, 10, 2) | miner: other})

    [kept] = Enum.filter(Log.list_pool("BBLU-TEST"), &(&1.open and &1.miner == other))

    assert {:ok, _} = Log.record(share(9, 10, 3))

    open = Enum.filter(Log.list_pool("BBLU-TEST"), & &1.open)
    [still] = Enum.filter(open, &(&1.miner == other))
    assert still.id == kept.id
    assert Enum.count(open, &(&1.miner != other)) == 2
  end

  test "list_open_at returns every miner's open shares for that block" do
    miner = "tt1ql8yezlnu5uvqglnuq5pkyxwxamy7j8alcqnfss"
    other = "bc1qotherlowdifficulty000000000000000000000"
    assert {:ok, _} = Log.record(share(3, 10, 1))
    assert {:ok, _} = Log.record(%{share(1, 10, 2) | miner: other})

    miners =
      "BBLU-TEST"
      |> Log.list_open_at(10)
      |> Enum.map(& &1.miner)
      |> Enum.sort()

    assert miners == Enum.sort([miner, other])
    assert Log.list_open_at("BBLU-TEST", 11) == []
  end

  test "current shares are the block being mined, not the last found block" do
    assert {:ok, _} = Log.record(share(3, 10, 1))
    assert {:ok, _} = Log.record(share(4, 11, 2))

    assert Log.list_open_at("BBLU-TEST", 10) == []
    assert Enum.map(Log.list_current("BBLU-TEST"), & &1.block_height) == [11]
  end

  test "a new race clears one miner's open shares and leaves the other miner" do
    other = "bc1qotherlowdifficulty000000000000000000000"
    assert {:ok, _} = Log.record(share(8, 9, 1))
    assert {:ok, _} = Log.record(share(9, 10, 2))
    assert {:ok, _} = Log.record(%{share(2, 10, 3) | miner: other})

    assert Log.clear_open_miners("BBLU-TEST", ["tt1ql8yezlnu5uvqglnuq5pkyxwxamy7j8alcqnfss"]) ==
             :ok

    open = Enum.filter(Log.list_pool("BBLU-TEST"), & &1.open)
    assert Enum.map(open, & &1.miner) == [other]

    closed = Enum.filter(Log.list_pool("BBLU-TEST"), &(not &1.open))
    assert Enum.map(closed, & &1.block_height) == [9]
  end

  test "each minute drops the oldest share even when it is the best" do
    assert {:ok, _} = Log.record(share(20, 10, 1))
    assert {:ok, _} = Log.record(share(1, 10, 2))

    assert Log.drop_oldest_open("BBLU-TEST", ["tt1ql8yezlnu5uvqglnuq5pkyxwxamy7j8alcqnfss"]) ==
             :ok

    assert Enum.map(Log.list_current("BBLU-TEST"), & &1.difficulty) == [1.0]
  end

  test "dropping the oldest opens a slot for a weaker share" do
    Enum.each(1..10, fn n ->
      difficulty = if n == 1, do: 100, else: n
      assert {:ok, _} = Log.record(share(difficulty, 10, n))
    end)

    assert Log.drop_oldest_open("BBLU-TEST", ["tt1ql8yezlnu5uvqglnuq5pkyxwxamy7j8alcqnfss"]) ==
             :ok

    assert {:ok, _} = Log.record(share(0.5, 10, 11))

    open = Enum.filter(Log.list_pool("BBLU-TEST"), & &1.open)
    assert length(open) == 10
    assert Enum.any?(open, &(&1.difficulty == 0.5))
    refute Enum.any?(open, &(&1.difficulty == 100.0))
  end

  test "clearing the open tables keeps the closed block and drops the top ten" do
    assert {:ok, _} = Log.record(share(3, 10, 1))
    assert {:ok, _} = Log.record(share(4, 11, 2))
    assert Log.clear_open() == :ok

    assert Log.list_current("BBLU-TEST") == []
    closed = Enum.filter(Log.list_pool("BBLU-TEST"), &(not &1.open))
    assert Enum.map(closed, & &1.block_height) == [10]
  end

  test "keeps a block hash and attaches one only when the share met network difficulty" do
    miner = "tt1ql8yezlnu5uvqglnuq5pkyxwxamy7j8alcqnfss"
    hash = "0000000000000000000abc123"

    assert {:ok, _} = Log.record(Map.put(share(20, 10, 1), :hash, hash))
    assert {:ok, _} = Log.record(%{share(2, 11, 2) | network_difficulty: 100.0})

    found = Enum.find(Log.list_miner("BBLU-TEST", miner), &(&1.block_height == 10))
    assert found.hash == hash

    assert {0, _} = Log.put_block_hash("BBLU-TEST", 11, miner, "should-not-stick")
    below = Enum.find(Log.list_miner("BBLU-TEST", miner), &(&1.block_height == 11))
    assert below.hash == nil
  end

  defp share(difficulty, height, second) do
    %{
      pool_id: "BBLU-TEST",
      block_height: height,
      difficulty: difficulty * 1.0,
      network_difficulty: 1.0,
      miner: "tt1ql8yezlnu5uvqglnuq5pkyxwxamy7j8alcqnfss",
      worker: "rig",
      user_agent: "bitaxe/1.0",
      source: nil,
      observed_at: DateTime.from_unix!(second)
    }
  end
end
