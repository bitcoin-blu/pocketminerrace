defmodule NerdminerraceWeb.PoolLiveTest do
  use ExUnit.Case, async: true

  alias NerdminerraceWeb.PoolLive

  test "preview lists ten miners until show all" do
    miners = Enum.map(1..30, &%{"miner" => "m#{&1}", "hashrate" => &1})

    preview = PoolLive.preview_miners(miners, false)
    assert length(preview) == 10
    assert hd(preview)["miner"] == "m1"

    assert length(PoolLive.preview_miners(miners, true)) == 30
  end
end
