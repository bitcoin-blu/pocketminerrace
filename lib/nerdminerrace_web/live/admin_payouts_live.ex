defmodule NerdminerraceWeb.AdminPayoutsLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.Site
  alias Nerdminerrace.Format
  alias Nerdminerrace.Node.Cli
  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.Miner

  @page_size 20

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, :page_title, "Payouts")}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    listing = Race.list_payouts(parse_page(params["page"]), @page_size)

    {:noreply,
     socket
     |> assign(:page, listing.page)
     |> assign(:pages, listing.pages)
     |> assign(:payouts, Enum.map(listing.rows, &present/1))
     |> assign_wallet()}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.shell nav_path={@nav_path}>
      <p class="kicker">Admin</p>
      <h1>Payouts</h1>
      <div class="config-stack">
        <section id="race-wallet-balance" class="card glass">
          <header>
            <h2>Race wallet</h2>
          </header>
          <p id="payout-wallet-balance">{format_balance(@wallet_balance)} BBLU</p>
          <p :if={@wallet_error} id="payout-wallet-error" class="wallet-error">{@wallet_error}</p>
        </section>
        <section id="payout-ledger" class="card glass">
          <header>
            <h2>Paid finishes</h2>
          </header>
          <div class="payout-scroll">
            <table id="payouts-table">
              <thead>
                <tr>
                  <th>When</th>
                  <th>Race</th>
                  <th>Place</th>
                  <th>Miner</th>
                  <th>Address</th>
                  <th>Distance</th>
                  <th>Amount</th>
                  <th>Block</th>
                </tr>
              </thead>
              <tbody>
                <tr :for={payout <- @payouts} id={"payout-#{payout.id}"}>
                  <td>{Format.time(payout.paid_at)}</td>
                  <td>{payout.race}</td>
                  <td>{payout.place}</td>
                  <td>{payout.miner}</td>
                  <td class="clip">{payout.address}</td>
                  <td>{Format.kilometers(payout.distance)}</td>
                  <td>{Format.amount(payout.amount)} BBLU</td>
                  <td>{Format.number(payout.end_height)}</td>
                </tr>
              </tbody>
            </table>
          </div>
          <p :if={@payouts == []} id="payouts-empty">No payouts yet.</p>
          <nav id="payout-pages" class="pager">
            <.link
              :if={@page > 1}
              id="payout-prev"
              patch={~p"/admin/payouts?#{[page: @page - 1]}"}
            >
              Previous
            </.link>
            <span id="payout-page">Page {@page} of {@pages}</span>
            <.link
              :if={@page < @pages}
              id="payout-next"
              patch={~p"/admin/payouts?#{[page: @page + 1]}"}
            >
              Next
            </.link>
          </nav>
        </section>
      </div>
    </.shell>
    """
  end

  defp present(row) do
    miner = if row.name, do: %Miner{address: row.address, name: row.name}, else: nil

    Map.merge(row, %{
      miner: Race.display_name(miner, row.address),
      race: Race.meeting_label(%{series: row.series, class_index: row.class_index})
    })
  end

  defp parse_page(page) when is_binary(page) do
    case Integer.parse(page) do
      {n, ""} when n >= 1 -> n
      _ -> 1
    end
  end

  defp parse_page(_page), do: 1

  defp assign_wallet(socket) do
    reading = Cli.reading()

    socket
    |> assign(:wallet_balance, reading.amount)
    |> assign(:wallet_error, reading.error)
  end

  defp format_balance(nil), do: "—"
  defp format_balance(amount), do: :erlang.float_to_binary(amount * 1.0, decimals: 8)
end
