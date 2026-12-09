defmodule NerdminerraceWeb.AdminSeriesTest do
  use NerdminerraceWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  alias Nerdminerrace.Race

  setup %{conn: conn} do
    conn =
      put_req_header(
        conn,
        "authorization",
        "Basic " <> Base.encode64("admin:test-admin-password")
      )

    {:ok, conn: conn}
  end

  test "the admin page edits a series and shows its classes", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/admin")
    assert has_element?(view, "#nav-series")
    assert has_element?(view, "#nav-game-config")
    refute has_element?(view, "#series-classes")
    refute has_element?(view, "#race-wallet")

    {:ok, view, html} = live(conn, ~p"/admin/series")
    assert html =~ "Pocket Miner Serie"
    assert html =~ "Mini Miner Serie"
    assert html =~ "AXE Serie"
    assert has_element?(view, "#series-rules")
    assert html =~ "Class A"

    pocket = Enum.find(Race.list_series(), &(&1.position == 0))

    html =
      view
      |> form("#series-form-#{pocket.id}",
        series: %{
          name: "Pocket Miner Serie",
          software_pattern: "(?i)nerdminer|pocket",
          hashrate_min: "0",
          hashrate_max: "5000000"
        }
      )
      |> render_submit()

    assert html =~ "Pocket Miner Serie saved."

    saved = Enum.find(Race.list_series(), &(&1.id == pocket.id))
    assert saved.software_pattern == "(?i)nerdminer|pocket"

    html =
      view
      |> form("#series-form-#{pocket.id}",
        series: %{
          name: "Pocket Miner Serie",
          software_pattern: "(",
          hashrate_min: "0",
          hashrate_max: "5000000"
        }
      )
      |> render_submit()

    assert html =~ "is not a valid regular expression"

    assert Enum.find(Race.list_series(), &(&1.id == pocket.id)).software_pattern ==
             "(?i)nerdminer|pocket"
  end
end
