defmodule NerdminerraceWeb.GettingStartedLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.Site
  alias Nerdminerrace.Format

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "Getting started")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.shell nav_path={@nav_path}>
      <.stale_banner stale={@stale} fetched_at={@fetched_at} />
      <article class="prose glass">
        <p class="kicker">Connect a miner</p>
        <h1>Getting started</h1>
        <ol>
          <li>The username is your Bitcoin-Blu address. The password can be any string.</li>
          <li>
            Mainnet and testnet are separate endpoints. A mainnet address is not a testnet username.
          </li>
          <li>
            Payouts are SOLO. The minimum shown on each pool is the value published by the pool.
          </li>
        </ol>
        <section :for={pool <- @pools} class="card flat glass">
          <h2>{pool["coin"]["name"]}</h2>
          <p>
            Scheme {get_in(pool, ["paymentProcessing", "payoutScheme"]) || "SOLO"} · minimum {Format.amount(
              get_in(pool, ["paymentProcessing", "minimumPayment"])
            )} {pool["coin"]["symbol"]}
          </p>
          <ul class="ports">
            <li :for={endpoint <- Format.stratum_endpoints(pool)}>
              <code>{endpoint.url}</code>
              <span>{endpoint.name || "port"} · start difficulty {Format.number(endpoint.difficulty)}</span>
            </li>
          </ul>
        </section>
        <p :if={@pools == []} class="empty">
          The pool list is not available yet, so the ports cannot be shown.
        </p>
      </article>
    </.shell>
    """
  end
end
