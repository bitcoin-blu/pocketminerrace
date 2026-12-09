defmodule NerdminerraceWeb.WinnersLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.RaceComponents
  alias Nerdminerrace.Format
  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.{Field, Order}

  @impl true
  def mount(params, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(Nerdminerrace.PubSub, Race.topic())
    key = Race.class_key(params)

    {:ok,
     socket
     |> assign(:page_title, "Winners")
     |> assign(:class_key, key)
     |> assign(:race, Race.view(key))
     |> assign(:tab, "winners")
     |> assign(:season, nil)}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    tab = if params["tab"] == "season", do: "season", else: "winners"
    key = Race.class_key(params)

    {:noreply,
     socket
     |> assign(:tab, tab)
     |> assign(:class_key, key)
     |> assign(:race, Race.view(key))
     |> assign(:season, parse_season(params["season"]))}
  end

  @impl true
  def handle_info({:boards, views}, socket) do
    {:noreply,
     assign(socket, :race, Race.pick(views, socket.assigns.class_key) || socket.assigns.race)}
  end

  def handle_info({:race, race}, %{assigns: %{class_key: nil}} = socket) do
    {:noreply, assign(socket, :race, race)}
  end

  def handle_info(_message, socket), do: {:noreply, socket}

  @impl true
  def render(assigns) do
    height = assigns.race.height || 0
    series_name = Map.get(assigns.race, :series_name) || Field.series_name()
    current = Order.season(height)
    live_rows = Race.season_table(height, series_name)
    past = Enum.reject(Race.stored_seasons(series_name), &(&1 == current))
    chosen = chosen_season(assigns.season, current, past)
    span = Race.season_span(chosen)

    season_rows =
      if chosen == current do
        live_rows
      else
        Race.stored_season_table(chosen, series_name)
      end

    assigns =
      assigns
      |> assign(:winners, Race.winners())
      |> assign(:current_season, current)
      |> assign(:past_seasons, past)
      |> assign(:chosen_season, chosen)
      |> assign(:season_start, span.start_height)
      |> assign(:season_end, span.end_height)
      |> assign(:season, season_rows)

    ~H"""
    <.shell race={@race} screen="winners">
      <section id="winners" class="glass winners">
        <nav class="tabs">
          <.link patch={winners_path(@race, %{})} class={[@tab == "winners" && "is-selected"]}>
            Winners
          </.link>
          <.link
            patch={winners_path(@race, %{"tab" => "season"})}
            class={[@tab == "season" && "is-selected"]}
          >
            Season
          </.link>
        </nav>
        <table :if={@tab == "winners"} id="winners-table">
          <thead>
            <tr>
              <th>Series</th>
              <th>Race</th>
              <th>Miner</th>
              <th>Team</th>
              <th>Distance</th>
            </tr>
          </thead>
          <tbody>
            <tr :for={row <- @winners} id={"winner-#{row.id}"}>
              <td>{row.series}</td>
              <td>{row.start_height}–{row.end_height}</td>
              <td>{row.name || "No winner"}</td>
              <td>{row.team || "—"}</td>
              <td>{Format.kilometers(row.distance)}</td>
            </tr>
            <tr :if={@winners == []} id="winners-empty">
              <td>No finished race yet.</td>
            </tr>
          </tbody>
        </table>
        <div :if={@tab == "season"} id="season-panel">
          <nav class="season-nav" aria-label="Seasons">
            <.link
              id="season-current"
              patch={winners_path(@race, %{"tab" => "season"})}
              class={[@chosen_season == @current_season && "is-selected"]}
            >
              Season {@current_season + 1}
            </.link>
            <.link
              :for={season <- @past_seasons}
              id={"season-link-#{season}"}
              patch={winners_path(@race, %{"tab" => "season", "season" => season})}
              class={[season == @chosen_season && "is-selected"]}
            >
              Season {season + 1}
            </.link>
          </nav>
          <p id="season-range" class="season-range">{@season_start}–{@season_end}</p>
          <table id="season-table">
            <tbody>
              <tr :for={row <- @season} id={"season-#{row.address}"}>
                <td>{row.rank}</td>
                <td>{row.name}</td>
                <td id={"season-class-#{row.address}"}>{row.class}</td>
                <td>{points_label(row.points)}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>
    </.shell>
    """
  end

  defp winners_path(race, query) do
    query =
      case {Map.get(race, :series_id), Map.get(race, :class_index)} do
        {id, index} when is_binary(id) and is_integer(index) ->
          Map.merge(%{"series" => id, "class" => index}, query)

        _ ->
          query
      end

    ~p"/race/winners?#{query}"
  end

  defp parse_season(value) when is_binary(value) do
    case Integer.parse(value) do
      {season, ""} when season >= 0 -> season
      _ -> nil
    end
  end

  defp parse_season(_value), do: nil

  defp chosen_season(season, current, past) when is_integer(season) do
    if season != current and season in past, do: season, else: current
  end

  defp chosen_season(_season, current, _past), do: current
end
