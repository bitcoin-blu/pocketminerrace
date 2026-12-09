defmodule NerdminerraceWeb.PoolLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.Site
  alias Nerdminerrace.Format
  alias Nerdminerrace.Miningcore.Client
  alias Nerdminerrace.Shares.Log
  alias NerdminerraceWeb.PoolLiveHelpers

  @preview_limit 10

  @impl true
  def mount(%{"id" => id}, _params, socket) do
    if connected?(socket), do: Process.send_after(self(), :refresh_detail, 30_000)

    {:ok,
     socket
     |> assign(
       pool_id: id,
       page_title: id,
       performance: [],
       miner: "",
       show_all: false,
       miners: []
     )
     |> load_detail()}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    {:noreply, assign(socket, :show_all, params["miners"] == "all")}
  end

  def preview_miners(miners, show_all?) when is_list(miners) do
    if show_all?, do: miners, else: Enum.take(miners, @preview_limit)
  end

  @impl true
  def handle_event("lookup", %{"miner" => miner}, socket) do
    miner = String.trim(miner)

    if miner == "" do
      {:noreply, socket}
    else
      {:noreply, push_navigate(socket, to: ~p"/pools/#{socket.assigns.pool_id}/miners/#{miner}")}
    end
  end

  @impl true
  def handle_info(:refresh_detail, socket) do
    Process.send_after(self(), :refresh_detail, 30_000)
    {:noreply, load_detail(socket)}
  end

  defp load_detail(socket) do
    id = socket.assigns.pool_id

    performance =
      case Client.get_pool_performance(id) do
        {:ok, %{"stats" => stats}} when is_list(stats) -> stats
        _ -> []
      end

    shares = Log.list_pool(id)

    assign(socket,
      performance: performance,
      miners: load_miners(id, socket),
      leading_zero_sums: Format.leading_zero_bit_sums(shares),
      miner_software: Format.miner_software(shares)
    )
  end

  defp load_miners(id, socket) do
    case Client.get_miners(id) do
      {:ok, miners} when is_list(miners) ->
        sort_miners(miners)

      _ ->
        pool = PoolLiveHelpers.find_pool(socket.assigns.pools, id)
        sort_miners((pool && pool["topMiners"]) || [])
    end
  end

  defp sort_miners(miners) do
    Enum.sort_by(miners, &(&1["hashrate"] || 0), :desc)
  end

  @impl true
  def render(assigns) do
    pool = PoolLiveHelpers.find_pool(assigns.pools, assigns.pool_id)
    assigns = assign(assigns, :pool, pool)
    values = Enum.map(assigns.performance, &(&1["poolHashrate"] || 0))

    max_hash =
      case values do
        [] -> 1
        values -> max(Enum.max(values), 1)
      end

    assigns = assign(assigns, :max_hash, if(max_hash == 0, do: 1, else: max_hash))
    visible = preview_miners(assigns.miners, assigns.show_all)
    assigns = assign(assigns, visible_miners: visible, miner_total: length(assigns.miners))

    ~H"""
    <.shell nav_path={@nav_path}>
      <.stale_banner stale={@stale} fetched_at={@fetched_at} />
      <p :if={!@pool} class="empty glass">This pool is not in the current list.</p>
      <article :if={@pool} class="prose glass">
        <p class="kicker">{@pool["id"]}</p>
        <h1>{@pool["coin"]["name"]}</h1>
        <dl class="facts">
          <div>
            <dt>Height</dt><dd>{Format.number(get_in(@pool, ["networkStats", "blockHeight"]))}</dd>
          </div>
          <div>
            <dt>Network difficulty</dt><dd>
              {Format.number(get_in(@pool, ["networkStats", "networkDifficulty"]))}
            </dd>
          </div>
          <div>
            <dt>Network hashrate</dt><dd>
              {Format.hashrate(get_in(@pool, ["networkStats", "networkHashrate"]))}
            </dd>
          </div>
          <div>
            <dt>Pool hashrate</dt><dd>
              {Format.hashrate(get_in(@pool, ["poolStats", "poolHashrate"]))}
            </dd>
          </div>
          <div>
            <dt>Miners</dt><dd>{Format.number(get_in(@pool, ["poolStats", "connectedMiners"]))}</dd>
          </div>
          <div>
            <dt>Blocks</dt><dd>{Format.number(@pool["totalBlocks"])}</dd>
          </div>
          <div>
            <dt>Paid</dt><dd>{Format.amount(@pool["totalPaid"])}</dd>
          </div>
          <div>
            <dt>Fee</dt><dd>{Format.number(@pool["poolFeePercent"])}%</dd>
          </div>
        </dl>
        <nav class="subnav">
          <a href={~p"/pools/#{@pool["id"]}/blocks"}>Blocks</a>
          <a href={~p"/pools/#{@pool["id"]}/payments"}>Payments</a>
        </nav>
        <h2>Stratum</h2>
        <ul class="ports">
          <li :for={endpoint <- Format.stratum_endpoints(@pool)}>
            <code>{endpoint.url}</code>
            <span>start {Format.number(endpoint.difficulty)}</span>
          </li>
        </ul>
        <div class="section-head">
          <h2>
            Top miners <span class="count">({length(@visible_miners)} / {@miner_total})</span>
          </h2>
          <a
            :if={!@show_all && @miner_total > length(@visible_miners)}
            id="show-all-miners"
            class="go"
            href={~p"/pools/#{@pool["id"]}?miners=all"}
          >
            Show all
          </a>
        </div>
        <table>
          <thead>
            <tr>
              <th>Miner</th><th>Software</th><th>Hashrate</th><th>Shares/s</th><th>
                Leading zero bits
              </th>
            </tr>
          </thead>
          <tbody>
            <tr :for={miner <- @visible_miners}>
              <td>
                <a href={~p"/pools/#{@pool["id"]}/miners/#{miner["miner"]}"}>{miner["miner"]}</a>
              </td>
              <td>{software_name(Map.get(@miner_software, miner["miner"]))}</td>
              <td>{Format.hashrate(miner["hashrate"])}</td>
              <td>{Format.number(miner["sharesPerSecond"])}</td>
              <td>{Format.number(Map.get(@leading_zero_sums, miner["miner"]))}</td>
            </tr>
          </tbody>
        </table>
        <h2>Hashrate today</h2>
        <div :if={@performance != []} class="bars">
          <div :for={sample <- @performance} class="bar-wrap" title={Format.time(sample["created"])}>
            <div class="bar" style={"height: #{sample_height(sample, @max_hash)}%"}></div>
          </div>
        </div>
        <p :if={@performance == []} class="empty">No hashrate samples yet.</p>
        <h2>Look up a miner</h2>
        <form phx-submit="lookup" class="lookup">
          <input
            type="text"
            name="miner"
            value={@miner}
            placeholder="Payout address"
            autocomplete="off"
            spellcheck="false"
          />
          <button type="submit">Open</button>
        </form>
      </article>
    </.shell>
    """
  end

  defp software_name(name) when name in [nil, ""], do: "—"
  defp software_name(name), do: name

  defp sample_height(sample, max_hash) do
    round((sample["poolHashrate"] || 0) / max_hash * 100)
  end
end
