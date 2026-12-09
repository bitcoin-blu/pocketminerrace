defmodule NerdminerraceWeb.RaceLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.RaceComponents
  alias Nerdminerrace.Format
  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.Order

  @rank_close_ms 1_120

  @impl true
  def mount(params, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(Nerdminerrace.PubSub, Race.topic())
    race = Race.view(Race.class_key(params))

    {:ok,
     socket
     |> assign(:page_title, "Current race")
     |> assign(:class_key, Race.class_key(params))
     |> assign(:race, race)
     |> assign(:selected, selected_address(race, nil))
     |> assign(:rank_flash, false)
     |> assign(:rank_deltas, %{})
     |> assign(:rank_close_ref, nil)
     |> sync_rank_flash(race)}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    key = Race.class_key(params)
    race = Race.view(key)

    {:noreply,
     socket
     |> assign(:class_key, key)
     |> assign(:race, race)
     |> assign(:selected, selected_address(race, socket.assigns.selected))
     |> sync_rank_flash(race)}
  end

  @impl true
  def handle_info({:boards, views}, socket) do
    race = Race.pick(views, socket.assigns.class_key) || socket.assigns.race
    {:noreply, socket |> assign(:race, race) |> sync_rank_flash(race)}
  end

  def handle_info({:race, race}, socket) do
    if socket.assigns.class_key == nil do
      {:noreply, socket |> assign(:race, race) |> sync_rank_flash(race)}
    else
      {:noreply, socket}
    end
  end

  def handle_info({:close_rank_flash, ref}, %{assigns: %{rank_close_ref: ref}} = socket) do
    {:noreply, assign(socket, rank_deltas: %{}, rank_close_ref: nil)}
  end

  def handle_info(_message, socket), do: {:noreply, socket}

  @impl true
  def handle_event("select", %{"address" => address}, socket) do
    if Enum.any?(socket.assigns.race.rows, &(&1.address == address)) do
      {:noreply, assign(socket, :selected, address)}
    else
      {:noreply, socket}
    end
  end

  @impl true
  def render(assigns) do
    assigns =
      assign(assigns, :picked, Enum.find(assigns.race.rows, &(&1.address == assigns.selected)))

    ~H"""
    <.shell race={@race} screen="race">
      <section class="race-board">
        <div class="race-columns">
          <div
            id="timing-tower"
            class={["glass tower", @rank_flash && "is-flashing"]}
            phx-hook="TimingTower"
          >
            <div class="tower-grid">
              <header class="block-line">
                <div class="block-copy">
                  <p id="current-block">Block {block_label(@race.height)}</p>
                  <p id="race-minute" class="minute-line">Minute {minute(@race)}</p>
                </div>
              </header>
              <div
                :for={row <- Enum.sort_by(@race.rows, & &1.rank)}
                id={"miner-#{row.address}"}
                class={["tower-row", @selected == row.address && "is-selected"]}
                phx-click="select"
                phx-value-address={row.address}
              >
                <span id={"delta-#{row.address}"} class="delta-cell">
                  <.rank_change delta={Map.get(@rank_deltas, row.address)} />
                </span>
                <span class="pos">{row.rank}</span>
                <span class="badge"><.badge pixels={row.pixels} /></span>
                <span class="car"><.car livery={row.livery} /></span>
                <span class="name">{row.name}</span>
                <span class="gap">{delay_label(row.delay)}</span>
              </div>
              <div
                :for={slot <- empty_slots(@race.rows)}
                id={"tower-slot-#{slot}"}
                class="tower-row is-empty"
              >
                <span class="delta-cell"></span>
                <span class="pos">{slot}</span>
                <span class="badge"></span>
                <span class="car"></span>
                <span class="name"></span>
                <span class="gap"></span>
              </div>
            </div>
          </div>
          <article :if={@picked} id="miner-summary" class="glass summary">
            <p class="summary-head">
              <span id="summary-rank">{@picked.rank}</span>
              <span id="summary-name">{@picked.name}</span>
              <span id="summary-points">{points_label(@picked.points)}</span>
            </p>
            <p id="summary-speed">Speed: {speed_text(@picked)} m/s</p>
            <p>Hashrate {Format.hashrate(@picked.hashrate)}</p>
            <div class="summary-split">
              <div>
                <.badge pixels={@picked.pixels} />
                <span>{@picked.team}</span>
              </div>
              <.car livery={@picked.livery} />
            </div>
            <p>Software: {@picked.software || "—"}</p>
          </article>
        </div>
      </section>
    </.shell>
    """
  end

  defp empty_slots(rows) do
    first = length(rows) + 1
    last = Nerdminerrace.Race.Classes.max_miners()
    if first > last, do: [], else: Enum.to_list(first..last)
  end

  defp speed_text(%{speed: speed}) when is_number(speed), do: Format.number(speed)
  defp speed_text(_row), do: "0"

  attr :delta, :integer, default: nil

  defp rank_change(assigns) do
    ~H"""
    <span :if={is_integer(@delta) and @delta > 0} class="delta-mark delta-up">
      <span class="delta-tri" aria-hidden="true"></span>
      {@delta}
    </span>
    <span :if={is_integer(@delta) and @delta < 0} class="delta-mark delta-down">
      <span class="delta-tri" aria-hidden="true"></span>
      {abs(@delta)}
    </span>
    """
  end

  defp selected_address(race, current) do
    if Enum.any?(race.rows, &(&1.address == current)) do
      current
    else
      race.rows |> List.first() |> then(fn row -> row && row.address end)
    end
  end

  defp sync_rank_flash(socket, race) do
    if rank_flash?(race) do
      assign(socket,
        rank_flash: true,
        rank_deltas: delta_map(race),
        rank_close_ref: nil
      )
    else
      if socket.assigns.rank_flash do
        ref = System.unique_integer([:positive])
        Process.send_after(self(), {:close_rank_flash, ref}, @rank_close_ms)
        assign(socket, rank_flash: false, rank_close_ref: ref)
      else
        socket
      end
    end
  end

  defp delta_map(race) do
    Map.new(race.rows, fn row -> {row.address, Map.get(row, :delta)} end)
  end

  defp rank_flash?(%{sample_count: count}) when is_integer(count) and count >= 60 do
    rem(count, 60) < 5
  end

  defp rank_flash?(_race), do: false

  defp minute(race), do: Order.elapsed_minute(Map.get(race, :sample_count))

  defp block_label(nil), do: "—"
  defp block_label(height), do: height
end
