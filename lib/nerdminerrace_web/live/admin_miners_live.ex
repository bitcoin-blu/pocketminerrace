defmodule NerdminerraceWeb.AdminMinersLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.Site
  alias Nerdminerrace.Format
  alias Nerdminerrace.Miners.Catalog

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Known miners")
     |> assign(:miners, Catalog.list())}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.shell nav_path={@nav_path}>
      <p class="kicker">Admin</p>
      <h1>Known miners</h1>
      <p id="known-miner-note" class="series-rules">
        <span id="known-miner-count">{length(@miners)} devices.</span>
        SHA-256 miners that work on Bitcoin and on Bitcoin-Blu.
        The software name is the stratum agent the pool records, which is the text a series pattern matches.
        Hashrate is the published stock range.
        Port 7902 is for pocket miners around tens of KH/s. Port 7002 is for USB miners and ASICs from about 1 MH/s upward.
      </p>
      <div class="miner-catalog glass">
        <table id="known-miners">
          <thead>
            <tr>
              <th>Image</th>
              <th>Name</th>
              <th>Hashrate</th>
              <th>Software</th>
              <th>Port</th>
            </tr>
          </thead>
          <tbody>
            <tr :for={miner <- @miners} id={"miner-#{miner.id}"}>
              <td>
                <NerdminerraceWeb.MinerPortrait.portrait miner={miner} />
              </td>
              <td class="miner-name">{miner.name}</td>
              <td class="hash-range">{hashrate_range(miner)}</td>
              <td><code class="miner-software">{miner.software}</code></td>
              <td class="miner-port">{port_label(miner)}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </.shell>
    """
  end

  defp hashrate_range(%{hashrate_min: min, hashrate_max: max}) when min == max do
    Format.hashrate(min)
  end

  defp hashrate_range(%{hashrate_min: min, hashrate_max: max}) do
    "#{Format.hashrate(min)} – #{Format.hashrate(max)}"
  end

  defp port_label(miner) do
    port = Catalog.stratum_port(miner)

    "#{port.port} · start #{Format.number(port.starting_difficulty)} · lowest #{Format.number(port.minimum_difficulty)}"
  end
end
