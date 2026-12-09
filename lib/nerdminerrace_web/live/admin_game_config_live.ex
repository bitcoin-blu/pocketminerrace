defmodule NerdminerraceWeb.AdminGameConfigLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.Site
  alias Nerdminerrace.Node.Cli
  alias Nerdminerrace.Race

  @font_choices [
    {"default", "Default"},
    {"audex", "Audex"},
    {"motion-control", "Motion Control"}
  ]

  @place_fields [
    place_1: 1,
    place_2: 2,
    place_3: 3,
    place_4: 4,
    place_5: 5,
    place_6: 6,
    place_7: 7,
    place_8: 8,
    place_9: 9,
    place_10: 10
  ]

  @impl true
  def mount(_params, _session, socket) do
    Race.ensure_defaults()

    {:ok,
     socket
     |> assign(:page_title, "Game config")
     |> assign_wallet()
     |> assign_block()
     |> assign(:simulation, Race.simulation_enabled?())
     |> assign(:simulated_miners, Race.simulated_miner_count())
     |> assign(:miner_limit, Race.simulated_miner_limit())
     |> assign(:miners_error, nil)
     |> assign(:miners_form, miners_form())
     |> assign(:payout, Race.payout_enabled?())
     |> assign(:font_choices, @font_choices)
     |> assign(:place_fields, @place_fields)
     |> assign(:purse_form, purse_form())
     |> assign(:clock_error, nil)
     |> assign(:reset_notice, nil)
     |> assign(:tower_refresh_ms, Race.tower_refresh_ms())
     |> assign(:sample_interval_ms, Race.sample_interval_ms())
     |> assign(:clock_form, clock_form())}
  end

  @impl true
  def handle_event("toggle_simulation", _params, socket) do
    enabled = not socket.assigns.simulation
    Race.set_simulation(enabled)

    {:noreply,
     socket
     |> assign(:simulation, enabled)
     |> put_flash(:info, if(enabled, do: "Simulation on.", else: "Simulation off."))}
  end

  def handle_event("save_simulated_miners", %{"simulation" => %{"count" => raw}}, socket) do
    case parse_count(raw) do
      {:ok, count} ->
        case Race.set_simulated_miners(count) do
          :ok ->
            {:noreply,
             socket
             |> assign(:simulated_miners, count)
             |> assign(:miners_error, nil)
             |> assign(:miners_form, miners_form())
             |> put_flash(:info, "Simulated miners saved.")}

          :error ->
            {:noreply, reject_miner_count(socket, raw)}
        end

      :error ->
        {:noreply, reject_miner_count(socket, raw)}
    end
  end

  def handle_event("toggle_payout", _params, socket) do
    enabled = not socket.assigns.payout
    Race.set_payout(enabled)

    {:noreply,
     socket
     |> assign(:payout, enabled)
     |> put_flash(
       :info,
       if(enabled, do: "Payout and red flag on.", else: "Payout and red flag off.")
     )}
  end

  def handle_event("select_font", %{"font" => font}, socket) do
    case Race.set_font(font) do
      :ok ->
        {:noreply,
         socket
         |> assign(:font, font)
         |> put_flash(:info, "Font saved.")}

      :error ->
        {:noreply, put_flash(socket, :error, "That font is not available.")}
    end
  end

  def handle_event("reset_race", _params, socket) do
    Race.reset_current_race()

    {:noreply,
     assign(
       socket,
       :reset_notice,
       "Current race reset. Distances are back at zero, each miner's top ten hashes are cleared, and the classes were rebuilt from active pool miners."
     )}
  end

  def handle_event("save_clock", %{"clock" => params}, socket) do
    with {:ok, tower} <- parse_interval(params["tower_refresh_ms"]),
         {:ok, sample} <- parse_interval(params["sample_interval_ms"]),
         :ok <- Race.set_tower_refresh_ms(tower),
         :ok <- Race.set_sample_interval_ms(sample) do
      {:noreply,
       socket
       |> assign(:clock_error, nil)
       |> assign(:tower_refresh_ms, tower)
       |> assign(:sample_interval_ms, sample)
       |> assign(:clock_form, clock_form())
       |> put_flash(:info, "Clock saved.")}
    else
      _ -> {:noreply, reject_clock(socket, params)}
    end
  end

  def handle_event("save_purse", %{"purse" => params}, socket) do
    amounts =
      Map.new(@place_fields, fn {field, place} ->
        {place, parse_amount(params[Atom.to_string(field)])}
      end)

    Race.save_purse(amounts)

    {:noreply,
     socket
     |> put_flash(:info, "Payouts saved for the next finished race.")
     |> assign(:purse_form, purse_form())
     |> assign_wallet()}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.shell nav_path={@nav_path}>
      <p class="kicker">Admin</p>
      <h1>Game config</h1>
      <div class="config-stack">
        <section id="app-font-choice" class="card glass">
          <header>
            <h2>Font</h2>
          </header>
          <p id="font-state">{font_label(@font)}</p>
          <div class="font-choices">
            <button
              :for={{id, label} <- @font_choices}
              id={"font-#{id}"}
              type="button"
              class={["go", @font == id && "is-selected"]}
              phx-click="select_font"
              phx-value-font={id}
            >
              {label}
            </button>
          </div>
          <p id="font-sample">Pocket Miner Serie A</p>
        </section>
        <section id="race-clock" class="card glass">
          <header>
            <h2>Clock</h2>
          </header>
          <p id="clock-state">
            The timing tower refreshes every {millisecond_sentence(@tower_refresh_ms)}. A datapoint is collected every {millisecond_sentence(
              @sample_interval_ms
            )}.
          </p>
          <.form for={@clock_form} id="race-clock-form" phx-submit="save_clock">
            <.input
              field={@clock_form[:tower_refresh_ms]}
              id="tower-refresh-ms"
              type="number"
              label="Timing tower refresh (milliseconds)"
              min={Race.interval_min()}
              max={Race.interval_max()}
              class="simulated-miners-input"
            />
            <.input
              field={@clock_form[:sample_interval_ms]}
              id="sample-interval-ms"
              type="number"
              label="Datapoint interval (milliseconds)"
              min={Race.interval_min()}
              max={Race.interval_max()}
              class="simulated-miners-input"
            />
            <button type="submit" class="go">Save clock</button>
          </.form>
          <p :if={@clock_error} id="race-clock-error">{@clock_error}</p>
        </section>
        <section id="race-reset" class="card glass">
          <header>
            <h2>Current race</h2>
          </header>
          <p id="current-block">Block {block_label(@block_height)}</p>
          <p :if={@block_error} id="block-error" class="wallet-error">{@block_error}</p>
          <p id="race-reset-state">
            Reset drops every open class back to the start. Distances return to zero, each miner's top ten hashes are cleared, the classes are cleared, and they fill again from miners active on the pool. Nothing is paid, and the current block starts the race again.
          </p>
          <button
            id="reset-race"
            type="button"
            class="go"
            phx-click="reset_race"
            data-confirm="Reset the current race? Distances return to zero, each miner's top ten hashes are cleared, the classes are cleared, and nothing is paid."
          >
            Reset current race
          </button>
          <p :if={@reset_notice} id="race-reset-notice">{@reset_notice}</p>
        </section>
        <section id="race-simulation" class="card glass">
          <header>
            <h2>Simulation</h2>
          </header>
          <p id="simulation-state">{if @simulation, do: "On", else: "Off"}</p>
          <button id="simulation-toggle" type="button" class="go" phx-click="toggle_simulation">
            {if @simulation, do: "Turn simulation off", else: "Turn simulation on"}
          </button>
          <p id="simulated-miners-state">
            {@simulated_miners} of {@miner_limit} addresses move while simulation is on.
          </p>
          <.form for={@miners_form} id="simulated-miners-form" phx-submit="save_simulated_miners">
            <.input
              field={@miners_form[:count]}
              id="simulated-miners-count"
              type="number"
              label="Miners"
              min="0"
              max={@miner_limit}
              class="simulated-miners-input"
            />
            <button type="submit" class="go">Save miners</button>
          </.form>
          <p :if={@miners_error} id="simulated-miners-error">{@miners_error}</p>
        </section>
        <section id="payout-signaling" class="card glass">
          <header>
            <h2>Payout and red flag</h2>
          </header>
          <p id="payout-state">{if @payout, do: "On", else: "Off"}</p>
          <button id="payout-toggle" type="button" class="go" phx-click="toggle_payout">
            {if @payout, do: "Turn payout off", else: "Turn payout on"}
          </button>
        </section>
        <section id="race-wallet" class="card glass">
          <header>
            <h2>Race wallet</h2>
          </header>
          <p id="wallet-balance">Balance {format_balance(@wallet_balance)} BBLU</p>
          <p :if={@wallet_error} id="wallet-error" class="wallet-error">{@wallet_error}</p>
          <.form for={@purse_form} id="purse-form" phx-submit="save_purse">
            <.input
              :for={{field, place} <- @place_fields}
              field={@purse_form[field]}
              label={"#{place}"}
            />
            <button type="submit" class="go">Save payouts</button>
          </.form>
        </section>
      </div>
    </.shell>
    """
  end

  defp font_label("audex"), do: "Audex"
  defp font_label("motion-control"), do: "Motion Control"
  defp font_label(_font), do: "Default"

  defp assign_block(socket) do
    reading = Cli.block_reading()

    socket
    |> assign(:block_height, reading.height)
    |> assign(:block_error, reading.error)
  end

  defp block_label(nil), do: "—"
  defp block_label(height), do: Integer.to_string(height)

  defp assign_wallet(socket) do
    reading = Cli.reading()

    socket
    |> assign(:wallet_balance, reading.amount)
    |> assign(:wallet_error, reading.error)
  end

  defp format_balance(nil), do: "—"
  defp format_balance(amount), do: :erlang.float_to_binary(amount * 1.0, decimals: 8)

  defp miners_form do
    to_form(%{"count" => Integer.to_string(Race.simulated_miner_count())}, as: :simulation)
  end

  defp millisecond_sentence(ms) when is_integer(ms) do
    "#{ms} milliseconds = #{seconds_label(ms)}"
  end

  defp seconds_label(ms) when is_integer(ms) do
    seconds = ms / 1000

    text =
      if seconds == trunc(seconds) * 1.0 do
        Integer.to_string(trunc(seconds))
      else
        seconds
        |> :erlang.float_to_binary(decimals: 3)
        |> String.trim_trailing("0")
        |> String.trim_trailing(".")
      end

    unit = if text == "1", do: "second", else: "seconds"
    text <> " " <> unit
  end

  defp clock_form do
    to_form(
      %{
        "tower_refresh_ms" => Integer.to_string(Race.tower_refresh_ms()),
        "sample_interval_ms" => Integer.to_string(Race.sample_interval_ms())
      },
      as: :clock
    )
  end

  defp reject_clock(socket, params) do
    socket
    |> assign(
      :clock_error,
      "Enter a whole number from #{Race.interval_min()} to #{Race.interval_max()} for each interval."
    )
    |> assign(
      :clock_form,
      to_form(
        %{
          "tower_refresh_ms" => to_string(params["tower_refresh_ms"] || ""),
          "sample_interval_ms" => to_string(params["sample_interval_ms"] || "")
        },
        as: :clock
      )
    )
  end

  defp parse_interval(value) when is_binary(value) do
    case Integer.parse(String.trim(value)) do
      {ms, ""} ->
        if ms >= Race.interval_min() and ms <= Race.interval_max(), do: {:ok, ms}, else: :error

      _ ->
        :error
    end
  end

  defp parse_interval(_value), do: :error

  defp reject_miner_count(socket, raw) do
    socket
    |> assign(:miners_error, miners_error(socket))
    |> assign(:miners_form, to_form(%{"count" => String.trim(to_string(raw))}, as: :simulation))
  end

  defp parse_count(value) when is_binary(value) do
    case Integer.parse(String.trim(value)) do
      {count, ""} -> {:ok, count}
      _ -> :error
    end
  end

  defp parse_count(_value), do: :error

  defp miners_error(socket) do
    "Enter a whole number from 0 to #{socket.assigns.miner_limit}."
  end

  defp purse_form do
    amounts = Race.purse()

    params =
      Map.new(@place_fields, fn {field, place} ->
        {Atom.to_string(field), amounts[place] || 0.0}
      end)

    to_form(params, as: :purse)
  end

  defp parse_amount(value) when value in [nil, ""], do: 0.0

  defp parse_amount(value) do
    case Float.parse(value) do
      {amount, _} when amount >= 0 -> amount
      _ -> 0.0
    end
  end
end
