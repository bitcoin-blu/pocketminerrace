defmodule NerdminerraceWeb.PageControllerTest do
  use NerdminerraceWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    html = html_response(conn, 200)
    assert html =~ "Admin"
    assert html =~ ~p"/admin"
    refute html =~ "Two chains, one pool desk."
  end

  test "GET /admin requires the admin password", %{conn: conn} do
    conn = get(conn, ~p"/admin")
    assert conn.status == 401
    assert get_resp_header(conn, "www-authenticate") != []
  end

  test "GET /dev/dashboard requires the admin password", %{conn: conn} do
    conn = get(conn, ~p"/dev/dashboard")
    assert conn.status == 401
  end

  test "GET /admin", %{conn: conn} do
    conn =
      conn
      |> put_req_header("authorization", "Basic " <> Base.encode64("admin:test-admin-password"))
      |> get(~p"/admin")

    html = html_response(conn, 200)
    refute html =~ "Self-hosted"
    refute html =~ "Two chains, one pool desk."
    assert html =~ "0.1.20"
    assert html =~ "app-version"
    assert html =~ "Dashboard"
    assert html =~ ~p"/dev/dashboard"
    assert html =~ "Series"
    assert html =~ ~p"/admin/series"
    assert html =~ "Game config"
    assert html =~ ~p"/admin/game-config"
    refute html =~ "id=\"simulation-toggle\""
    refute html =~ "id=\"race-wallet\""
  end

  test "pool shares page is gone", %{conn: conn} do
    conn = get(conn, "/pools/BBLU/shares")
    assert html_response(conn, 404)
  end
end
