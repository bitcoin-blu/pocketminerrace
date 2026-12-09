defmodule Nerdminerrace.FormatTest do
  use ExUnit.Case, async: true

  alias Nerdminerrace.Format

  test "masks a long name as the first five and last three characters" do
    assert Format.mask_name("tt1ql8yezlnu5uvqglnuq5pkyxwxamy7j8alcqnfss") == "tt1ql…fss"
  end

  test "leaves a short name whole" do
    assert Format.mask_name("rig1") == "rig1"
  end

  test "bitcoin-family hashrate uses difficulty times 2^32 over the window" do
    assert Format.hashrate(4_294_967_296) == "4.29 GH/s"
  end

  test "leading zero bits counts zero bits in the 256-bit hash" do
    hash = "000003de60b5eafc58a5b103cc47b083d988b6c93ae3e48c19a632378bfd49c7"

    assert Format.leading_zero_bits(hash) == 22
    assert Format.leading_zero_bits(nil) == nil
    assert Format.leading_zero_bits("") == nil
  end

  test "sums the ten strongest open-block leading zero bit counts per miner" do
    miner = "tt1qexample"
    strong = "000003de60b5eafc58a5b103cc47b083d988b6c93ae3e48c19a632378bfd49c7"
    weak = "000008820c130cf8e40a8931a5640bc43f5870e76b5918750d925716e37e01d0"

    shares =
      Enum.map(1..12, fn _ -> %{open: true, miner: miner, hash: weak} end) ++
        [%{open: true, miner: miner, hash: strong}, %{open: false, miner: miner, hash: strong}]

    %{^miner => sum} = Format.leading_zero_bit_sums(shares)
    assert Format.leading_zero_bits(strong) == 22
    assert Format.leading_zero_bits(weak) == 20
    assert sum == 22 + 20 * 9
  end

  test "lists distinct open-block mining software per miner" do
    miner = "tt1qexample"

    shares = [
      %{open: true, miner: miner, user_agent: "NerdMinerV2"},
      %{open: true, miner: miner, user_agent: "NerdMinerV2"},
      %{open: true, miner: miner, user_agent: "bitaxe"},
      %{open: false, miner: miner, user_agent: "old-miner"},
      %{open: true, miner: miner, user_agent: ""}
    ]

    assert Format.miner_software(shares) == %{miner => "NerdMinerV2, bitaxe"}
  end
end
