defmodule Nerdminerrace.Race.ThemeTest do
  use ExUnit.Case, async: true
  alias Nerdminerrace.Race.Theme

  test "only the current-race theme and the miner-config theme exist" do
    race = Theme.race()
    config = Theme.config()

    assert race.background == "images/landing.jpg"
    assert config.background == "images/landing.jpg"
    assert length(race.tracks) == 3
    assert config.tracks == ["sounds/vintage_menu.mp3"]
    refute race.tracks == config.tracks

    assert Theme.for_screen("landing") == race
    assert Theme.for_screen("race") == race
    assert Theme.for_screen("statistic") == race
    assert Theme.for_screen("miners") == race
    assert Theme.for_screen("winners") == race
    assert Theme.for_screen("config") == config
  end
end
