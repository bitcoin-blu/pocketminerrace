defmodule NerdminerraceWeb.ConfigLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.RaceComponents
  alias Nerdminerrace.Format
  alias Nerdminerrace.Miningcore.Report
  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.Field
  alias Nerdminerrace.Race.Livery
  alias Nerdminerrace.Race.Order

  @impl true
  def mount(params, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(Nerdminerrace.PubSub, Race.topic())
    key = Race.class_key(params)

    {:ok,
     socket
     |> assign(:page_title, "Miner configuration")
     |> assign(:class_key, key)
     |> assign(:race, Race.view(key))
     |> assign(:miner, nil)
     |> assign(:livery, nil)
     |> assign(:ask_password, false)
     |> assign(:tool, "paint")
     |> assign(:color, "#1e4f86")
     |> assign(:pixels, %{})
     |> assign(:opened, nil)
     |> assign(:confirm_revert, nil)
     |> assign(:gate, to_form(%{"address" => "", "password" => ""}, as: :gate))
     |> assign(:detail, Report.empty())}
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

  def handle_info({:miner_detail, address, detail}, socket) do
    if socket.assigns.miner && socket.assigns.miner.address == address do
      hashrate = detail.hashrate || race_hashrate(socket.assigns.race, address)
      {:noreply, assign(socket, :detail, %{detail | hashrate: hashrate})}
    else
      {:noreply, socket}
    end
  end

  def handle_info(:refresh_detail, socket) do
    if socket.assigns.miner do
      Process.send_after(self(), :refresh_detail, 30_000)
      {:noreply, request_detail(socket)}
    else
      {:noreply, socket}
    end
  end

  def handle_info(_message, socket), do: {:noreply, socket}

  @impl true
  def handle_event("open", %{"gate" => params}, socket) do
    address = String.trim(params["address"] || "")
    password = params["password"] || ""

    case Race.open_miner(address, password) do
      {:ok, miner} ->
        if connected?(socket), do: Process.send_after(self(), :refresh_detail, 30_000)

        pixels = editor_pixels(miner)

        {:noreply,
         socket
         |> assign(:miner, miner)
         |> assign(:livery, miner.livery)
         |> assign(:pixels, pixels)
         |> assign(:opened, opened_state(miner, pixels))
         |> assign(:confirm_revert, nil)
         |> assign(:miner_form, miner_form(miner))
         |> assign(:team_form, team_form(miner))
         |> assign(:ask_password, false)
         |> assign(:detail, detail_now(socket.assigns.race, miner.address))
         |> assign(:gate, to_form(%{"address" => address, "password" => ""}, as: :gate))
         |> remember_miner(miner.address)
         |> request_detail()}

      {:error, :password} when password == "" ->
        {:noreply,
         socket
         |> assign(:ask_password, true)
         |> assign(:gate, to_form(%{"address" => address, "password" => ""}, as: :gate))}

      {:error, :password} ->
        {:noreply,
         socket
         |> assign(:ask_password, true)
         |> assign(:gate, to_form(%{"address" => address, "password" => ""}, as: :gate))
         |> put_flash(:error, "Password does not match.")}

      {:error, :unknown} ->
        {:noreply, put_flash(socket, :error, "That source address is not in this series.")}
    end
  end

  def handle_event("set_password", %{"password" => password}, socket) do
    case Race.set_password(socket.assigns.miner.address, password) do
      {:ok, _miner} ->
        {:noreply, reload(socket, "Password set.")}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "Enter a password.")}
    end
  end

  def handle_event("reset_password", _params, socket) do
    {:ok, _} = Race.reset_password(socket.assigns.miner.address)
    {:noreply, reload(socket, "Password cleared.")}
  end

  def handle_event("pick_color", %{"color" => color}, socket) do
    {:noreply, assign(socket, :color, color)}
  end

  def handle_event("tool", %{"tool" => "paint"}, socket) do
    {:noreply, assign(socket, :tool, "paint")}
  end

  def handle_event("empty_bitmap", _params, socket) do
    case persist_team(socket, draft_team_name(socket), %{}) do
      {:ok, socket} -> {:noreply, assign(socket, :pixels, %{})}
      {:error, socket} -> {:noreply, socket}
    end
  end

  def handle_event("paint", %{"key" => key}, socket) do
    pixels = Map.put(socket.assigns.pixels, key, socket.assigns.color)

    case persist_team(socket, draft_team_name(socket), pixels) do
      {:ok, socket} -> {:noreply, assign(socket, :pixels, pixels)}
      {:error, socket} -> {:noreply, socket}
    end
  end

  def handle_event("pick_livery", %{"livery" => id}, socket) do
    if Livery.get(id) do
      case persist_miner(socket, draft_miner_name(socket), id) do
        {:ok, socket} -> {:noreply, assign(socket, :livery, id)}
        {:error, socket} -> {:noreply, socket}
      end
    else
      {:noreply, socket}
    end
  end

  def handle_event("draft_miner", %{"miner" => params}, socket) do
    livery = blank(params["livery"]) || socket.assigns.livery

    case persist_miner(socket, blank(params["name"]), livery) do
      {:ok, socket} ->
        {:noreply,
         socket
         |> assign(:livery, livery)
         |> assign(:miner_form, to_form(params, as: :miner))}

      {:error, socket} ->
        {:noreply, socket}
    end
  end

  def handle_event("draft_team", %{"team" => params}, socket) do
    case persist_team(socket, blank(params["name"]), socket.assigns.pixels) do
      {:ok, socket} ->
        {:noreply, assign(socket, :team_form, to_form(params, as: :team))}

      {:error, socket} ->
        {:noreply, socket}
    end
  end

  def handle_event("ask_revert", %{"scope" => scope}, socket) when scope in ["miner", "team"] do
    {:noreply, assign(socket, :confirm_revert, scope)}
  end

  def handle_event("cancel_revert", _params, socket) do
    {:noreply, assign(socket, :confirm_revert, nil)}
  end

  def handle_event("confirm_revert", _params, %{assigns: %{confirm_revert: scope}} = socket)
      when scope in ["miner", "team"] do
    {:noreply, socket |> assign(:confirm_revert, nil) |> revert(scope)}
  end

  def handle_event("confirm_revert", _params, socket), do: {:noreply, socket}

  def handle_event("add_teammate", %{"teammate" => %{"address" => address}}, socket) do
    case Race.add_teammate(socket.assigns.miner.address, String.trim(address)) do
      {:ok, _} ->
        {:noreply, reload(socket, "Miner added to the team.")}

      {:error, :unknown} ->
        {:noreply, put_flash(socket, :error, "That source address is not in this series.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Could not add that miner.")}
    end
  end

  @impl true
  def render(assigns) do
    parts = speed_parts(assigns.race, assigns.miner)

    assigns =
      assigns
      |> assign(:speed_parts, parts)
      |> assign(:speed_total, Order.speed(Enum.map(parts, & &1.bits)))

    ~H"""
    <.shell race={@race} screen="config">
      <div id="config-screen" class="config-screen">
        <section id="browser-panel" class="glass config-card config-browser" phx-update="ignore">
          <h2>Browser</h2>
          <button
            id="music-toggle"
            type="button"
            class="browser-switch"
            data-music-toggle
            aria-pressed="true"
          >
            <span>Background music</span>
            <span class="switch-state">On</span>
          </button>
        </section>
        <%= if is_nil(@miner) do %>
          <.form for={@gate} id="config-gate" class="glass gate" phx-submit="open">
            <.input field={@gate[:address]} label="Source address" />
            <.input
              :if={@ask_password}
              field={@gate[:password]}
              type="password"
              label="Password"
            />
            <button type="submit" class="glass-button">Open</button>
          </.form>
        <% else %>
          <div class="config-columns">
            <section class="glass config-card">
              <h2>Team</h2>
              <.badge pixels={@pixels} />
              <%= if can_edit_team?(@miner) do %>
                <div id="pixel-editor" class="pixel-editor">
                  <button
                    :for={key <- pixel_keys()}
                    type="button"
                    id={"pixel-#{String.replace(key, ",", "-")}"}
                    class="pixel"
                    style={pixel_style(@pixels, key)}
                    phx-click="paint"
                    phx-value-key={key}
                    aria-label={"Pixel #{key}"}
                  ></button>
                </div>
                <div class="tool-row">
                  <button type="button" class="glass-button" phx-click="tool" phx-value-tool="paint">
                    Paint
                  </button>
                  <button
                    type="button"
                    id="empty-bitmap"
                    class="glass-button"
                    phx-click="empty_bitmap"
                  >
                    Empty
                  </button>
                </div>
                <form id="color-form" phx-change="pick_color">
                  <label>
                    Colour <input type="color" name="color" value={@color} />
                  </label>
                </form>
                <.form for={@team_form} id="team-form" phx-change="draft_team" phx-submit="draft_team">
                  <.input field={@team_form[:name]} label="Team name" maxlength="20" />
                  <button
                    type="button"
                    id="revert-team"
                    class="glass-button"
                    phx-click="ask_revert"
                    phx-value-scope="team"
                  >
                    Revert change
                  </button>
                </.form>
                <.form
                  for={to_form(%{"address" => ""}, as: :teammate)}
                  id="teammate-form"
                  phx-submit="add_teammate"
                >
                  <.input
                    field={to_form(%{"address" => ""}, as: :teammate)[:address]}
                    label="Add source address"
                  />
                  <button type="submit" class="glass-button">Add miner</button>
                </.form>
              <% else %>
                <p>{Race.team_name(@miner.team)}</p>
              <% end %>
            </section>
            <section class="glass config-card">
              <h2>Miner</h2>
              <.car livery={@livery} />
              <.form
                for={@miner_form}
                id="miner-form"
                phx-change="draft_miner"
                phx-submit="draft_miner"
              >
                <.input field={@miner_form[:name]} label="Name" maxlength="20" />
                <input type="hidden" name="miner[livery]" id="miner-livery" value={@livery} />
                <div id="livery-picker" class="livery-picker">
                  <button
                    :for={car <- Livery.all()}
                    type="button"
                    id={"livery-#{car.id}"}
                    class={["livery-option", @livery == car.id && "is-selected"]}
                    phx-click="pick_livery"
                    phx-value-livery={car.id}
                    aria-label={car.name}
                    aria-pressed={to_string(@livery == car.id)}
                  >
                    <img src={car_src(car.id)} alt="" />
                  </button>
                </div>
                <button
                  type="button"
                  id="revert-miner"
                  class="glass-button"
                  phx-click="ask_revert"
                  phx-value-scope="miner"
                >
                  Revert change
                </button>
              </.form>
              <%= if password_set?(@miner) do %>
                <button
                  id="reset-password"
                  type="button"
                  class="glass-button"
                  phx-click="reset_password"
                >
                  Reset password
                </button>
              <% else %>
                <form id="password-form" phx-submit="set_password">
                  <label>
                    Password <input type="password" name="password" id="password" />
                  </label>
                  <button type="submit" class="glass-button">Set password</button>
                </form>
              <% end %>
            </section>
            <section id="miner-details" class="glass config-card config-details">
              <h2>Miner details</h2>
              <dl class="config-facts">
                <div>
                  <dt>Submitted shares</dt>
                  <dd id="submitted-shares">{Format.number(@detail.shares)}</dd>
                </div>
                <div>
                  <dt>Current hashrate</dt>
                  <dd id="miner-hashrate">{Format.hashrate(@detail.hashrate)}</dd>
                </div>
                <div>
                  <dt>Payout status</dt>
                  <dd id="payout-status">{@detail.payout}</dd>
                </div>
              </dl>
              <div id="speed-panel" class="speed-panel">
                <h3>Last 10 shares</h3>
                <table :if={@speed_parts != []} id="speed-shares">
                  <thead>
                    <tr>
                      <th>Share</th>
                      <th>Timestamp</th>
                      <th>Block</th>
                      <th>Zero bits</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr
                      :for={{part, index} <- Enum.with_index(@speed_parts, 1)}
                      id={"speed-share-#{index}"}
                    >
                      <td class="share-hash">{share_label(part, index)}</td>
                      <td class="share-time">{share_time(part)}</td>
                      <td class="share-block">{share_block(part)}</td>
                      <td>{Format.number(part.bits)}</td>
                    </tr>
                  </tbody>
                  <tfoot>
                    <tr>
                      <th colspan="3">Speed</th>
                      <td id="speed-total">{Format.number(@speed_total)} m/s</td>
                    </tr>
                  </tfoot>
                </table>
                <p :if={@speed_parts == []} id="speed-shares-empty">No shares on this block yet.</p>
              </div>
              <table id="mined-blocks">
                <thead>
                  <tr>
                    <th>Height</th>
                    <th>Status</th>
                    <th>Reward</th>
                    <th>When</th>
                  </tr>
                </thead>
                <tbody>
                  <tr :for={block <- @detail.blocks} id={"mined-block-#{block.height}"}>
                    <td>{block.height}</td>
                    <td>{block.status}</td>
                    <td>{Format.amount(block.reward)}</td>
                    <td>{Format.time(block.created)}</td>
                  </tr>
                </tbody>
              </table>
              <p :if={@detail.blocks == []} id="mined-blocks-empty">No blocks mined yet.</p>
            </section>
          </div>
          <div
            :if={@confirm_revert}
            id="revert-dialog"
            class="revert-dialog"
            role="dialog"
            aria-modal="true"
            aria-labelledby="revert-prompt"
          >
            <div class="glass revert-card">
              <p id="revert-prompt">{revert_prompt(@confirm_revert)}</p>
              <div class="tool-row">
                <button type="button" id="revert-yes" class="glass-button" phx-click="confirm_revert">
                  Revert
                </button>
                <button type="button" id="revert-no" class="glass-button" phx-click="cancel_revert">
                  Cancel
                </button>
              </div>
            </div>
          </div>
        <% end %>
      </div>
    </.shell>
    """
  end

  defp request_detail(socket) do
    address = socket.assigns.miner.address
    pid = self()

    Task.start(fn ->
      send(pid, {:miner_detail, address, Report.for_miner(address)})
    end)

    socket
  end

  defp detail_now(race, address) do
    %{Report.empty() | hashrate: race_hashrate(race, address)}
  end

  defp speed_parts(%{rows: rows}, %{address: address}) when is_list(rows) do
    case Enum.find(rows, &(&1.address == address)) do
      %{speed_parts: parts} when is_list(parts) -> parts
      _ -> []
    end
  end

  defp speed_parts(_race, _miner), do: []

  defp share_label(%{hash: hash}, _index) when is_binary(hash) and hash != "" do
    if String.length(hash) > 22 do
      String.slice(hash, 0, 10) <> "…" <> String.slice(hash, -8, 8)
    else
      hash
    end
  end

  defp share_label(_part, index), do: "Simulated #{index}"

  defp share_time(part), do: Format.time(Map.get(part, :observed_at))

  defp share_block(part) do
    case Map.get(part, :block_height) do
      height when is_integer(height) -> Format.number(height)
      _ -> "—"
    end
  end

  defp race_hashrate(%{rows: rows}, address) when is_list(rows) do
    case Enum.find(rows, &(&1.address == address)) do
      %{hashrate: hashrate} when is_number(hashrate) -> hashrate
      _ -> nil
    end
  end

  defp race_hashrate(_race, _address), do: nil

  defp reload(socket, message) do
    miner = Race.get_miner(socket.assigns.miner.address)

    socket
    |> assign(:miner, miner)
    |> assign(:livery, miner.livery)
    |> assign(:miner_form, miner_form(miner))
    |> assign(:team_form, team_form(miner))
    |> put_flash(:info, message)
  end

  defp password_set?(%{password_hash: hash}) when hash in [nil, ""], do: false
  defp password_set?(_miner), do: true

  defp can_edit_team?(%{team: nil}), do: true

  defp can_edit_team?(%{team: %{founder_address: founder}, address: address}),
    do: founder == address

  defp opened_state(miner, pixels) do
    %{
      miner_name: miner.name,
      livery: miner.livery,
      team_name: miner.team && miner.team.name,
      pixels: pixels,
      stored_pixels: raw_pixels(miner)
    }
  end

  defp raw_pixels(%{team: %{pixels: pixels}}) when is_map(pixels), do: pixels
  defp raw_pixels(_miner), do: %{}

  defp editor_pixels(miner) do
    raw = raw_pixels(miner)
    if empty_pixels?(raw), do: Race.team_pixels(nil), else: raw
  end

  defp remember_miner(socket, address) do
    push_event(socket, "remember-miner", %{address: address})
  end

  defp draft_miner_name(socket), do: blank(socket.assigns.miner_form[:name].value)
  defp draft_team_name(socket), do: blank(socket.assigns.team_form[:name].value)

  defp persist_miner(socket, name, livery) do
    case Race.save_profile(socket.assigns.miner.address, %{name: name, livery: livery}) do
      {:ok, _} ->
        miner = Race.get_miner(socket.assigns.miner.address)
        {:ok, socket |> assign(:miner, miner) |> remember_miner(miner.address)}

      {:error, changeset} ->
        {:error, assign(socket, :miner_form, to_form(changeset, as: :miner))}
    end
  end

  defp persist_team(socket, name, pixels) do
    case Race.save_team(socket.assigns.miner.address, %{"name" => name, "pixels" => pixels}) do
      {:ok, _} ->
        {:ok, assign(socket, :miner, Race.get_miner(socket.assigns.miner.address))}

      {:error, :locked} ->
        {:error, put_flash(socket, :error, "Only the first config can edit this team.")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:error, assign(socket, :team_form, to_form(changeset, as: :team))}

      {:error, _} ->
        {:error, put_flash(socket, :error, "Could not save the team.")}
    end
  end

  defp revert(socket, "miner") do
    opened = socket.assigns.opened

    case persist_miner(socket, opened.miner_name, opened.livery) do
      {:ok, socket} ->
        socket
        |> assign(:livery, opened.livery)
        |> assign(:miner_form, miner_form(socket.assigns.miner))
        |> put_flash(:info, "Changes reverted.")

      {:error, socket} ->
        socket
    end
  end

  defp revert(socket, "team") do
    opened = socket.assigns.opened

    result =
      if socket.assigns.miner.team do
        persist_team(socket, opened.team_name, opened.stored_pixels)
      else
        {:ok, socket}
      end

    case result do
      {:ok, socket} ->
        socket
        |> assign(:pixels, opened.pixels)
        |> assign(:team_form, team_form(socket.assigns.miner))
        |> put_flash(:info, "Changes reverted.")

      {:error, socket} ->
        socket
    end
  end

  defp revert_prompt("team") do
    "Revert the team name and image to when this config was opened?"
  end

  defp revert_prompt("miner") do
    "Revert the miner name and car to when this config was opened?"
  end

  defp miner_form(miner) do
    to_form(%{"name" => miner.name || Field.short_name(miner.address)}, as: :miner)
  end

  defp team_form(miner) do
    to_form(%{"name" => Race.team_name(miner.team)}, as: :team)
  end

  defp pixel_keys do
    for y <- 0..19, x <- 0..19, do: "#{x},#{y}"
  end

  defp pixel_style(pixels, key) do
    case Map.get(pixels, key) do
      color when color in [nil, ""] -> "background: transparent"
      color -> "background: #{color}"
    end
  end

  defp blank(value) when value in [nil, ""], do: nil
  defp blank(value), do: String.trim(value)
end
