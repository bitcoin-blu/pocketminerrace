defmodule NerdminerraceWeb.Router do
  use NerdminerraceWeb, :router
  import Phoenix.LiveDashboard.Router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {NerdminerraceWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :assign_font
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :admin do
    plug :admin_basic_auth
  end

  scope "/", NerdminerraceWeb do
    pipe_through :browser

    get "/health", HealthController, :show

    live_session :public, on_mount: {NerdminerraceWeb.PoolLiveHelpers, :pools} do
      live "/", HomeLive
      live "/race", RaceLive
      live "/race/statistic", StatisticLive
      live "/race/miners", MinersLive
      live "/race/winners", WinnersLive
      live "/race/config", ConfigLive
      live "/getting-started", GettingStartedLive
      live "/pools/:id", PoolLive
      live "/pools/:id/blocks", BlocksLive
      live "/pools/:id/payments", PaymentsLive
      live "/pools/:id/miners/:address", MinerLive
    end
  end

  scope "/", NerdminerraceWeb do
    pipe_through [:browser, :admin]

    live_session :admin, on_mount: {NerdminerraceWeb.PoolLiveHelpers, :pools} do
      live "/admin", AdminLive
      live "/admin/series", AdminSeriesLive
      live "/admin/miners", AdminMinersLive
      live "/admin/game-config", AdminGameConfigLive
      live "/admin/payouts", AdminPayoutsLive
    end
  end

  scope "/dev" do
    pipe_through [:browser, :admin]

    live_dashboard "/dashboard", metrics: NerdminerraceWeb.Telemetry
  end

  defp assign_font(conn, _opts) do
    assign(conn, :font, safe_font())
  end

  defp safe_font do
    Nerdminerrace.Race.font()
  rescue
    _ -> "default"
  end

  defp admin_basic_auth(conn, _opts) do
    Plug.BasicAuth.basic_auth(conn,
      username: Application.fetch_env!(:nerdminerrace, :admin_username),
      password: Application.fetch_env!(:nerdminerrace, :admin_password),
      realm: "Admin"
    )
  end
end
