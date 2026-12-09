defmodule NerdminerraceWeb.BlocksLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.Site
  alias Nerdminerrace.Format
  alias Nerdminerrace.Miningcore.Client

  @impl true
  def mount(%{"id" => id}, _params, socket) do
    if connected?(socket), do: Process.send_after(self(), :refresh_detail, 30_000)
    {:ok, socket |> assign(pool_id: id, page_title: "Blocks", blocks: []) |> load_detail()}
  end

  @impl true
  def handle_info(:refresh_detail, socket) do
    Process.send_after(self(), :refresh_detail, 30_000)
    {:noreply, load_detail(socket)}
  end

  defp load_detail(socket) do
    blocks =
      case Client.get_blocks(socket.assigns.pool_id) do
        {:ok, rows} when is_list(rows) -> rows
        _ -> []
      end

    assign(socket, blocks: blocks)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.shell nav_path={@nav_path}>
      <.stale_banner stale={@stale} fetched_at={@fetched_at} />
      <article class="prose glass">
        <p class="kicker"><a href={~p"/pools/#{@pool_id}"}>{@pool_id}</a></p>
        <h1>Blocks</h1>
        <table>
          <thead>
            <tr>
              <th>Height</th><th>Status</th><th>Miner</th><th>Reward</th><th>When</th>
            </tr>
          </thead>
          <tbody>
            <tr :for={block <- @blocks}>
              <td>{block["blockHeight"]}</td>
              <td>{block["status"]}</td>
              <td><a href={~p"/pools/#{@pool_id}/miners/#{block["miner"]}"}>{block["miner"]}</a></td>
              <td>{Format.amount(block["reward"])}</td>
              <td>{Format.time(block["created"])}</td>
            </tr>
          </tbody>
        </table>
        <p :if={@blocks == []} class="empty">No blocks returned.</p>
      </article>
    </.shell>
    """
  end
end
