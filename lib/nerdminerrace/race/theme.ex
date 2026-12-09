defmodule Nerdminerrace.Race.Theme do
  @moduledoc false

  @race_tracks [
    "sounds/pure_raceway_bpm160.mp3",
    "sounds/racing_game_title_bpm140.mp3",
    "sounds/darkness_road_bpm165.ogg"
  ]

  @config_tracks ["sounds/vintage_menu.mp3"]
  @background "images/landing.jpg"

  def for_screen("config"), do: config()
  def for_screen(_screen), do: race()

  def race do
    %{id: "race", background: @background, tracks: @race_tracks}
  end

  def config do
    %{id: "config", background: @background, tracks: @config_tracks}
  end
end
