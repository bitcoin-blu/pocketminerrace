defmodule Nerdminerrace.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children =
      [
        NerdminerraceWeb.Telemetry,
        Nerdminerrace.Repo,
        {DNSCluster, query: Application.get_env(:nerdminerrace, :dns_cluster_query) || :ignore},
        {Phoenix.PubSub, name: Nerdminerrace.PubSub},
        {Finch, name: Nerdminerrace.Finch},
        Nerdminerrace.Miningcore.Poller,
        NerdminerraceWeb.Endpoint
      ] ++ share_copier() ++ race_clock()

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Nerdminerrace.Supervisor]
    Supervisor.start_link(children, opts)
  end

  defp race_clock do
    if Application.get_env(:nerdminerrace, :start_race_clock, true) do
      [Nerdminerrace.Race.Clock]
    else
      []
    end
  end

  defp share_copier do
    if Application.get_env(:nerdminerrace, :miningcore_database_url) do
      [Nerdminerrace.Shares.Copier]
    else
      []
    end
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    NerdminerraceWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
