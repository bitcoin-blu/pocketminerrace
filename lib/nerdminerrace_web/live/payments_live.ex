defmodule NerdminerraceWeb.PaymentsLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.Site
  alias Nerdminerrace.Format
  alias Nerdminerrace.Miningcore.Client

  @impl true
  def mount(%{"id" => id}, _params, socket) do
    if connected?(socket), do: Process.send_after(self(), :refresh_detail, 30_000)
    {:ok, socket |> assign(pool_id: id, page_title: "Payments", payments: []) |> load_detail()}
  end

  @impl true
  def handle_info(:refresh_detail, socket) do
    Process.send_after(self(), :refresh_detail, 30_000)
    {:noreply, load_detail(socket)}
  end

  defp load_detail(socket) do
    payments =
      case Client.get_payments(socket.assigns.pool_id) do
        {:ok, rows} when is_list(rows) -> rows
        _ -> []
      end

    assign(socket, payments: payments)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.shell nav_path={@nav_path}>
      <.stale_banner stale={@stale} fetched_at={@fetched_at} />
      <article class="prose glass">
        <p class="kicker"><a href={~p"/pools/#{@pool_id}"}>{@pool_id}</a></p>
        <h1>Payments</h1>
        <table>
          <thead>
            <tr>
              <th>When</th><th>Address</th><th>Amount</th><th>Transaction</th>
            </tr>
          </thead>
          <tbody>
            <tr :for={payment <- @payments}>
              <td>{Format.time(payment["created"])}</td>
              <td>
                <a href={~p"/pools/#{@pool_id}/miners/#{payment["address"]}"}>{payment["address"]}</a>
              </td>
              <td>{Format.amount(payment["amount"])}</td>
              <td class="clip">{payment["transactionConfirmationData"]}</td>
            </tr>
          </tbody>
        </table>
        <p :if={@payments == []} class="empty">No payments returned.</p>
      </article>
    </.shell>
    """
  end
end
