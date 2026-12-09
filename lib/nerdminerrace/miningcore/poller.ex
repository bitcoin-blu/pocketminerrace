defmodule Nerdminerrace.Miningcore.Poller do
  @moduledoc false
  use GenServer

  require Logger

  @table :miningcore_pools
  @interval :timer.seconds(15)
  @topic "pools"

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  def snapshot do
    case :ets.lookup(@table, :pools) do
      [{:pools, pools, fetched_at, stale}] ->
        %{pools: pools, fetched_at: fetched_at, stale: stale}

      [] ->
        %{pools: [], fetched_at: nil, stale: false}
    end
  end

  @impl true
  def init(_opts) do
    :ets.new(@table, [:named_table, :public, :set])
    {:ok, %{}, {:continue, :refresh}}
  end

  @impl true
  def handle_continue(:refresh, state) do
    {:noreply, refresh(state)}
  end

  @impl true
  def handle_info(:refresh, state) do
    {:noreply, refresh(state)}
  end

  defp refresh(state) do
    case Nerdminerrace.Miningcore.Client.get_pools() do
      {:ok, %{"pools" => pools}} when is_list(pools) ->
        now = DateTime.utc_now()
        :ets.insert(@table, {:pools, pools, now, false})
        Phoenix.PubSub.broadcast(Nerdminerrace.PubSub, @topic, {:pools, pools, now, false})

      other ->
        Logger.warning("Miningcore pool list failed: #{inspect(other)}")
        now = DateTime.utc_now()
        {pools, fetched_at} = last_good()
        :ets.insert(@table, {:pools, pools, fetched_at, true})

        Phoenix.PubSub.broadcast(
          Nerdminerrace.PubSub,
          @topic,
          {:pools, pools, fetched_at || now, true}
        )
    end

    Process.send_after(self(), :refresh, @interval)
    state
  end

  defp last_good do
    case :ets.lookup(@table, :pools) do
      [{:pools, pools, fetched_at, _stale}] -> {pools, fetched_at}
      [] -> {[], nil}
    end
  end
end
