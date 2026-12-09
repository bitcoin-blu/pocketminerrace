defmodule Nerdminerrace.Race.NameTest do
  use Nerdminerrace.DataCase, async: true

  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.Field

  test "a miner name and a team name are at most 20 characters" do
    address = Enum.at(Field.addresses(), 8)
    twenty = String.duplicate("a", 20)
    twenty_one = String.duplicate("a", 21)

    assert {:ok, miner} = Race.save_profile(address, %{name: "  #{twenty}  "})
    assert miner.name == twenty

    assert {:error, changeset} = Race.save_profile(address, %{name: twenty_one})
    assert "is at most 20 characters" in errors_on(changeset).name
    assert Race.get_miner(address).name == twenty

    assert {:error, changeset} = Race.save_team(address, %{"name" => twenty_one, "pixels" => %{}})
    assert "is at most 20 characters" in errors_on(changeset).name

    assert {:ok, _} = Race.save_team(address, %{"name" => "  #{twenty}  ", "pixels" => %{}})
    assert Race.get_miner(address).team.name == twenty
  end
end
