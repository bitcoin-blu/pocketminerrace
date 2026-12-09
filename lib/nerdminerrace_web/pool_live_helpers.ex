defmodule NerdminerraceWeb.PoolLiveHelpers do
  @moduledoc false

  def on_mount(:pools, _params, _session, socket) do
    socket =
      socket
      |> Phoenix.Component.assign(:nav_path, nil)
      |> subscribe()
      |> assign_snapshot()
      |> Phoenix.LiveView.attach_hook(:pool_feed, :handle_info, &handle_feed/2)
      |> Phoenix.LiveView.attach_hook(:nav_path, :handle_params, &track_nav/3)

    {:cont, socket}
  end

  defp track_nav(_params, url, socket) do
    path = url |> URI.parse() |> Map.fetch!(:path)
    {:cont, Phoenix.Component.assign(socket, :nav_path, path)}
  end

  defp handle_feed({:font, font}, socket) do
    {:halt, Phoenix.Component.assign(socket, :font, font)}
  end

  defp handle_feed({:pools, pools, fetched_at, stale}, socket) do
    {:halt, apply_pools(socket, pools, fetched_at, stale)}
  end

  defp handle_feed(_message, socket), do: {:cont, socket}

  def subscribe(socket) do
    if Phoenix.LiveView.connected?(socket) do
      Phoenix.PubSub.subscribe(Nerdminerrace.PubSub, "pools")
      Phoenix.PubSub.subscribe(Nerdminerrace.PubSub, "app:font")
    end

    socket
  end

  def assign_snapshot(socket) do
    snap = Nerdminerrace.Miningcore.Poller.snapshot()

    Phoenix.Component.assign(socket,
      pools: snap.pools,
      fetched_at: snap.fetched_at,
      stale: snap.stale,
      font: Nerdminerrace.Race.font()
    )
  end

  def apply_pools(socket, pools, fetched_at, stale) do
    Phoenix.Component.assign(socket, pools: pools, fetched_at: fetched_at, stale: stale)
  end

  def find_pool(pools, id) do
    Enum.find(pools, &(&1["id"] == id))
  end
end
