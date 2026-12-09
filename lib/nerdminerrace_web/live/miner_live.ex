defmodule NerdminerraceWeb.MinerLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.Site
  alias Nerdminerrace.Format
  alias Nerdminerrace.Miningcore.Client
  alias Nerdminerrace.Shares.Log

  @impl true
  def mount(%{"id" => id, "address" => address}, _params, socket) do
    if connected?(socket), do: Process.send_after(self(), :refresh_detail, 30_000)

    {:ok,
     socket
     |> assign(
       pool_id: id,
       address: address,
       page_title: "Miner",
       stats: nil,
       payments: [],
       earnings: [],
       open_shares: [],
       missing: false
     )
     |> load_detail()}
  end

  @impl true
  def handle_info(:refresh_detail, socket) do
    Process.send_after(self(), :refresh_detail, 30_000)
    {:noreply, load_detail(socket)}
  end

  defp load_detail(socket) do
    id = socket.assigns.pool_id
    address = socket.assigns.address

    case Client.get_miner(id, address) do
      {:ok, stats} when is_map(stats) ->
        payments =
          case Client.get_miner_payments(id, address) do
            {:ok, rows} when is_list(rows) -> rows
            _ -> []
          end

        earnings =
          case Client.get_miner_earnings(id, address) do
            {:ok, rows} when is_list(rows) -> rows
            _ -> []
          end

        assign(socket,
          stats: stats,
          payments: payments,
          earnings: earnings,
          open_shares: open_shares(id, address),
          missing: false
        )

      _ ->
        assign(socket,
          stats: nil,
          payments: [],
          earnings: [],
          open_shares: open_shares(id, address),
          missing: true
        )
    end
  end

  defp open_shares(pool_id, address) do
    pool_id
    |> Log.list_open_miner(address)
    |> Enum.flat_map(fn share ->
      case Format.leading_zero_bits(share.hash) do
        bits when is_integer(bits) -> [%{hash: share.hash, leading_zero_bits: bits}]
        _ -> []
      end
    end)
    |> Enum.sort_by(& &1.leading_zero_bits, :desc)
    |> Enum.take(10)
  end

  @impl true
  def render(assigns) do
    workers =
      case assigns.stats do
        %{"performance" => %{"workers" => workers}} when is_map(workers) -> workers
        _ -> %{}
      end

    assigns = assign(assigns, :workers, workers)

    ~H"""
    <.shell nav_path={@nav_path}>
      <.stale_banner stale={@stale} fetched_at={@fetched_at} />
      <article class="prose glass">
        <p class="kicker"><a href={~p"/pools/#{@pool_id}"}>{@pool_id}</a></p>
        <h1 class="address">{@address}</h1>
        <h2>Current block</h2>
        <table>
          <thead>
            <tr>
              <th>Hash</th><th>Leading zero bits</th>
            </tr>
          </thead>
          <tbody>
            <tr :for={share <- @open_shares}>
              <td class="share-hash">{share.hash}</td>
              <td>{share.leading_zero_bits}</td>
            </tr>
          </tbody>
        </table>
        <p :if={@open_shares == []} class="empty">No hashes for the current block yet.</p>
        <p :if={@missing && @open_shares == []} class="empty">
          This address has no shares on that pool yet.
        </p>
        <div :if={@stats}>
          <dl class="facts">
            <div>
              <dt>Pending balance</dt><dd>{Format.amount(@stats["pendingBalance"])}</dd>
            </div>
            <div>
              <dt>Pending shares</dt><dd>{Format.number(@stats["pendingShares"])}</dd>
            </div>
            <div>
              <dt>Total paid</dt><dd>{Format.amount(@stats["totalPaid"])}</dd>
            </div>
            <div>
              <dt>Paid today</dt><dd>{Format.amount(@stats["todayPaid"])}</dd>
            </div>
            <div>
              <dt>Last payment</dt><dd>{Format.time(@stats["lastPayment"])}</dd>
            </div>
          </dl>
          <h2>Workers</h2>
          <table>
            <thead>
              <tr>
                <th>Worker</th><th>Hashrate</th><th>Shares/s</th>
              </tr>
            </thead>
            <tbody>
              <tr :for={{name, worker} <- @workers}>
                <td>{name}</td>
                <td>{Format.hashrate(worker["hashrate"])}</td>
                <td>{Format.number(worker["sharesPerSecond"])}</td>
              </tr>
            </tbody>
          </table>
          <h2>Payments</h2>
          <table>
            <thead>
              <tr>
                <th>When</th><th>Amount</th>
              </tr>
            </thead>
            <tbody>
              <tr :for={payment <- @payments}>
                <td>{Format.time(payment["created"])}</td>
                <td>{Format.amount(payment["amount"])}</td>
              </tr>
            </tbody>
          </table>
          <h2>Daily earnings</h2>
          <table>
            <thead>
              <tr>
                <th>Date</th><th>Amount</th>
              </tr>
            </thead>
            <tbody>
              <tr :for={row <- @earnings}>
                <td>{Format.time(row["date"])}</td>
                <td>{Format.amount(row["amount"])}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </article>
    </.shell>
    """
  end
end
