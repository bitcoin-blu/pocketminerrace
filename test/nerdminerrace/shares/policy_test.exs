defmodule Nerdminerrace.Shares.PolicyTest do
  use ExUnit.Case, async: true

  alias Nerdminerrace.Shares.Policy

  test "an open block keeps the ten highest difficulties" do
    shares = Enum.map(1..12, &share(&1, &1))

    kept =
      Enum.reduce(shares, [], fn share, open ->
        {:open, next} = Policy.consider(open, nil, share)
        next
      end)

    assert length(kept) == 10
    assert Enum.map(kept, & &1.difficulty) == Enum.to_list(12..3//-1)
  end

  test "a tied difficulty keeps the later share in the ordering" do
    first = share(5, 1)
    second = share(5, 2)
    {:open, kept} = Policy.consider([first], nil, second)
    assert hd(kept).observed_at == second.observed_at
  end

  test "each miner keeps a separate top ten, including a low-difficulty share" do
    strong = Enum.map(1..12, &share(&1, &1, "strong"))
    weak = Enum.map(1..11, &share(&1 / 100, 20 + &1, "weak"))

    kept =
      Enum.reduce(strong ++ weak, [], fn share, open ->
        {:open, next} = Policy.consider(open, nil, share)
        next
      end)

    assert Enum.count(kept, &(&1.miner == "strong")) == 10

    assert Enum.map(Enum.filter(kept, &(&1.miner == "weak")), & &1.difficulty) ==
             Enum.map(11..2//-1, &(&1 / 100))
  end

  test "a closed block is replaced only by a better share" do
    closed = share(10, 1)
    assert Policy.consider([], closed, share(9, 2)) == :drop
    assert {:closed, best} = Policy.consider([], closed, share(11, 2))
    assert best.difficulty == 11
  end

  defp share(difficulty, second, miner \\ "tt1ql8yezlnu5uvqglnuq5pkyxwxamy7j8alcqnfss") do
    %{
      pool_id: "BBLU",
      miner: miner,
      worker: "",
      block_height: 10,
      difficulty: difficulty * 1.0,
      network_difficulty: 1.0,
      observed_at: DateTime.from_unix!(second),
      user_agent: "bitaxe",
      source: nil,
      open: true
    }
  end
end
