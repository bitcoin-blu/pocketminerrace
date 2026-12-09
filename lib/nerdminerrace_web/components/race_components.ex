defmodule NerdminerraceWeb.RaceComponents do
  use NerdminerraceWeb, :html
  alias Nerdminerrace.Race.Theme

  attr :race, :map, required: true
  attr :screen, :string, required: true
  slot :inner_block, required: true

  def shell(assigns) do
    theme = Theme.for_screen(assigns.screen)

    assigns =
      assigns
      |> assign(:theme_image, background_url(theme.background))
      |> assign(:theme_tracks, track_urls(theme.tracks))
      |> assign(:font, assigns[:font] || Nerdminerrace.Race.font())

    ~H"""
    <div
      id="race-stage"
      class="race-stage"
      phx-hook="RaceAudio"
      data-screen={@screen}
      data-tracks={Enum.join(@theme_tracks, "|")}
      style={"--theme-image: url('#{@theme_image}')"}
    >
      <div id="app-font" phx-hook="AppFont" data-font={@font} hidden></div>
      <div class="series-slot">
        <p
          id="series-mark"
          class={["series-mark", @screen == "landing" && "is-title"]}
        >
          {if(@screen == "landing",
            do: "[BBLU] Bitcoin-Blu Miner Race",
            else: @race.series
          )}
        </p>
      </div>
      <div class="race-nav">
        <nav class="pull-down" aria-label="Race">
          <.link
            navigate={race_href(@race, ~p"/race")}
            data-tracks={screen_tracks("race")}
            aria-label="Current race"
          >
            <img src={~p"/images/menu/02-current-race.png"} alt="" />
          </.link>
          <.link
            navigate={race_href(@race, ~p"/race/miners")}
            data-tracks={screen_tracks("race")}
            aria-label="Miners and teams"
          >
            <img src={~p"/images/menu/01-miners-teams.png"} alt="" />
          </.link>
          <.link
            navigate={race_href(@race, ~p"/race/statistic")}
            data-tracks={screen_tracks("race")}
            aria-label="Current race statistic"
          >
            <img src={~p"/images/menu/03-current-race-statistic.png"} alt="" />
          </.link>
          <.link
            navigate={race_href(@race, ~p"/race/winners")}
            data-tracks={screen_tracks("race")}
            aria-label="Winners"
          >
            <img src={~p"/images/menu/04-winners.png"} alt="" />
          </.link>
          <.link
            navigate={race_href(@race, ~p"/race/config")}
            data-tracks={screen_tracks("config")}
            aria-label="Miner configuration"
          >
            <img src={~p"/images/menu/05-miner-configuration.png"} alt="" />
          </.link>
          <.link
            id="how-to-connect"
            navigate={~p"/"}
            data-tracks={screen_tracks("landing")}
            aria-label="How to connect"
          >
            <img src={~p"/images/menu/06-how-to-connect.png"} alt="" />
          </.link>
        </nav>
        <p :if={@race.flag == :yellow} id="flag-bar" class="flag-bar flag-yellow">yellow flag</p>
        <p :if={@race.flag == :red} id="flag-bar" class="flag-bar flag-red">red flag</p>
      </div>
      {render_slot(@inner_block)}
    </div>
    <NerdminerraceWeb.Site.footer />
    """
  end

  def race_href(race, path) do
    case {Map.get(race, :series_id), Map.get(race, :class_index)} do
      {id, index} when is_binary(id) and is_integer(index) ->
        path <> "?" <> URI.encode_query(%{"series" => id, "class" => Integer.to_string(index)})

      _ ->
        path
    end
  end

  attr :pixels, :map, default: %{}

  def badge(assigns) do
    ~H"""
    <span class="team-badge">
      <svg
        :if={not empty_pixels?(@pixels)}
        viewBox="0 0 20 20"
        width="20"
        height="20"
        aria-hidden="true"
      >
        <rect
          :for={{key, color} <- painted(@pixels)}
          x={coordinate(key, 0)}
          y={coordinate(key, 1)}
          width="1"
          height="1"
          fill={color}
        />
      </svg>
    </span>
    """
  end

  attr :livery, :string, default: nil
  attr :id, :string, default: nil

  def car(assigns) do
    ~H"""
    <span id={@id} class="car-badge">
      <img src={car_src(@livery) || ~p"/images/cars/default.png"} alt="" />
    </span>
    """
  end

  def car_src(id) do
    if Nerdminerrace.Race.Livery.get(id), do: ~p"/images/cars/#{id <> ".png"}"
  end

  def delay_label(nil), do: ""

  def delay_label(seconds) when is_number(seconds) do
    "+" <> :erlang.float_to_binary(seconds * 1.0, decimals: 1)
  end

  def points_label(points) when is_number(points) do
    if points == trunc(points * 1.0) do
      Integer.to_string(trunc(points))
    else
      :erlang.float_to_binary(points * 1.0, decimals: 1)
    end
  end

  def empty_pixels?(pixels) when pixels in [nil, %{}], do: true

  def empty_pixels?(pixels) when is_map(pixels) do
    not Enum.any?(pixels, fn {_key, color} -> color not in [nil, ""] end)
  end

  defp painted(pixels) do
    Enum.filter(pixels, fn {_key, color} -> color not in [nil, ""] end)
  end

  defp background_url("images/landing.jpg"), do: ~p"/images/landing.jpg"

  defp screen_tracks(screen) do
    screen |> Theme.for_screen() |> Map.fetch!(:tracks) |> track_urls() |> Enum.join("|")
  end

  defp track_urls(tracks) do
    Enum.map(tracks, fn
      "sounds/pure_raceway_bpm160.mp3" -> ~p"/sounds/pure_raceway_bpm160.mp3"
      "sounds/racing_game_title_bpm140.mp3" -> ~p"/sounds/racing_game_title_bpm140.mp3"
      "sounds/darkness_road_bpm165.ogg" -> ~p"/sounds/darkness_road_bpm165.ogg"
      "sounds/vintage_menu.mp3" -> ~p"/sounds/vintage_menu.mp3"
    end)
  end

  defp coordinate(key, index) do
    key
    |> String.split(",")
    |> Enum.at(index, "0")
    |> Integer.parse()
    |> case do
      {n, _} -> n
      :error -> 0
    end
  end
end
