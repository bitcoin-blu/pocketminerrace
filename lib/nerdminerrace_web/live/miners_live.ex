defmodule NerdminerraceWeb.MinersLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.RaceComponents
  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.Field

  @impl true
  def mount(params, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(Nerdminerrace.PubSub, Race.topic())
    key = Race.class_key(params)

    {:ok,
     socket
     |> assign(:page_title, "Miners")
     |> assign(:class_key, key)
     |> assign(:race, Race.view(key))}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    key = Race.class_key(params)
    {:noreply, assign(socket, class_key: key, race: Race.view(key))}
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
    assigns = assign(assigns, :grid, grid(assigns.race))

    ~H"""
    <.shell race={@race} screen="miners">
      <p :if={@grid == []} id="grid-empty" class="empty glass">No miners in this class.</p>
      <ol id="start-grid" class="start-grid">
        <li :for={row <- @grid} id={"grid-#{row.address}"} class="glass grid-card">
          <p class="grid-score">
            <span class="grid-slot" id={"grid-rank-#{row.address}"}>{row.slot}</span>
            <span class="grid-points" id={"grid-points-#{row.address}"}>{points_label(row.points)}</span>
          </p>
          <.car livery={row.livery} />
          <div class="grid-identity">
            <strong id={"grid-name-#{row.address}"}>{row.name}</strong>
            <p class="grid-team" id={"grid-team-#{row.address}"}>
              <.badge pixels={row.pixels} />
              <span>{row.team}</span>
            </p>
          </div>
        </li>
      </ol>
    </.shell>
    """
  end

  defp grid(race) do
    race.rows
    |> Enum.map(fn row ->
      Map.merge(
        %{
          address: row.address,
          name: row.name || Field.short_name(row.address),
          team: nil,
          pixels: %{},
          livery: nil,
          points: 0.0
        },
        row
      )
      |> Map.update!(:team, &team_label/1)
      |> Map.update!(:pixels, &team_mark/1)
    end)
    |> Enum.sort_by(&{-points(&1), &1.name})
    |> Enum.with_index(1)
    |> Enum.map(fn {row, slot} -> Map.put(row, :slot, slot) end)
  end

  defp points(%{points: points}) when is_number(points), do: points * 1.0
  defp points(_row), do: 0.0

  defp team_label(name) when is_binary(name) and name != "", do: name
  defp team_label(_name), do: Race.team_name(nil)

  defp team_mark(pixels) when is_map(pixels) do
    if empty_pixels?(pixels), do: Race.team_pixels(nil), else: pixels
  end

  defp team_mark(_pixels), do: Race.team_pixels(nil)
end
