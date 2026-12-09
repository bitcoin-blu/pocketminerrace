defmodule NerdminerraceWeb.AdminLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.Site
  alias Nerdminerrace.Format

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, :page_title, "Pools")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.shell nav_path={@nav_path}>
      <.stale_banner stale={@stale} fetched_at={@fetched_at} />
      <section class="cards">
        <article :for={pool <- @pools} class="card glass">
          <header>
            <h2>{pool["coin"]["name"]}</h2>
            <span>{pool["id"]}</span>
          </header>
          <dl>
            <div>
              <dt>Height</dt><dd>{Format.number(get_in(pool, ["networkStats", "blockHeight"]))}</dd>
            </div>
            <div>
              <dt>Difficulty</dt><dd>
                {Format.number(get_in(pool, ["networkStats", "networkDifficulty"]))}
              </dd>
            </div>
            <div>
              <dt>Pool hashrate</dt><dd>
                {Format.hashrate(get_in(pool, ["poolStats", "poolHashrate"]))}
              </dd>
            </div>
            <div>
              <dt>Miners</dt><dd>{Format.number(get_in(pool, ["poolStats", "connectedMiners"]))}</dd>
            </div>
            <div>
              <dt>Fee</dt><dd>{Format.number(pool["poolFeePercent"])}%</dd>
            </div>
            <div>
              <dt>Minimum payout</dt><dd>
                {Format.amount(get_in(pool, ["paymentProcessing", "minimumPayment"]))} {pool["coin"][
                  "symbol"
                ]}
              </dd>
            </div>
          </dl>
          <ul class="ports">
            <li :for={endpoint <- Format.stratum_endpoints(pool)}>
              <code>{endpoint.url}</code>
              <span>start {Format.number(endpoint.difficulty)}</span>
            </li>
          </ul>
          <a class="go" href={~p"/pools/#{pool["id"]}"}>Open {pool["id"]}</a>
        </article>
        <p :if={@pools == []} class="empty glass">Waiting for the pool list.</p>
      </section>
    </.shell>
    """
  end
end
