defmodule Nerdminerrace.Race.SimulateTest do
  use ExUnit.Case, async: true
  alias Nerdminerrace.Race.Field
  alias Nerdminerrace.Race.Simulate

  test "one second gives each miner a stable positive speed" do
    [first, second | _] = Field.addresses()

    assert Simulate.bits(first, 10) == Simulate.bits(first, 10)
    refute Simulate.bits(first, 10) == Simulate.bits(first, 11)
    refute Simulate.bits(first, 10) == Simulate.bits(second, 10)

    sample = Simulate.field(10)[first]
    assert sample.speed > 0
    assert sample.software == "NerdMiner"
    assert sample.hashrate > 0
  end

  test "a miner count keeps the first addresses" do
    [first, second | _] = Field.addresses()
    field = Simulate.field(10, 1)

    assert map_size(field) == 1
    assert Map.has_key?(field, first)
    refute Map.has_key?(field, second)
    assert Simulate.field(10, 0) == %{}
    assert map_size(Simulate.field(10)) == Simulate.count()
  end

  test "added miners follow the serie addresses" do
    roster = Simulate.roster()

    assert Enum.take(roster, Field.count()) == Field.addresses()
    assert Enum.take(roster, -length(Simulate.extra_addresses())) == Simulate.extra_addresses()

    assert Map.has_key?(
             Simulate.field(10, Simulate.count()),
             List.last(Simulate.extra_addresses())
           )
  end
end
