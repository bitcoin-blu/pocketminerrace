defmodule NerdminerraceWeb.AdminMinersTest do
  use NerdminerraceWeb.ConnCase, async: true
  import Phoenix.LiveViewTest

  setup %{conn: conn} do
    conn =
      put_req_header(
        conn,
        "authorization",
        "Basic " <> Base.encode64("admin:test-admin-password")
      )

    {:ok, conn: conn}
  end

  test "the admin page lists known Bitcoin and Bitcoin-Blu miners", %{conn: conn} do
    {:ok, admin, _html} = live(conn, ~p"/admin")
    assert has_element?(admin, "#nav-known-miners", "Miners")

    {:ok, view, _html} = live(conn, ~p"/admin/miners")
    assert has_element?(view, "#known-miners")
    assert has_element?(view, "#known-miner-count", "24")
    assert has_element?(view, "#miner-nerdminer-v2 .miner-name", "NerdMiner V2")
    assert has_element?(view, "#miner-nerdminer-v2 .miner-software", "NerdMinerV2")
    assert has_element?(view, "#miner-nerdminer-v2 .hash-range", "15.00 KH/s – 430.00 KH/s")
    assert has_element?(view, "#miner-nerdminer-v2 .miner-port", "7902")
    assert has_element?(view, "#miner-nerdminer-v2 .miner-port", "start 0.001")
    assert has_element?(view, "#miner-nerdminer-v2 .miner-port", "lowest 0.0001")
    assert has_element?(view, "#miner-usb-lottery-miner .miner-port", "7902")
    assert has_element?(view, "#miner-nmminer .miner-port", "7902")
    assert has_element?(view, "#miner-usb-lottery-miner .miner-name", "USB Lottery Miner")
    assert has_element?(view, "#miner-usb-lottery-miner .miner-software", "NerdMinerV2")
    assert has_element?(view, "#miner-usb-lottery-miner .hash-range", "15.00 KH/s – 430.00 KH/s")
    assert has_element?(view, "#miner-usb-lottery-miner .miner-portrait")
    assert has_element?(view, "#miner-lucky-miner .miner-name", "Lucky Miner")
    assert has_element?(view, "#miner-lucky-miner .miner-software", "bitaxe")
    assert has_element?(view, "#miner-lucky-miner .hash-range", "450.00 GH/s – 4.50 TH/s")
    assert has_element?(view, "#miner-lucky-miner .miner-port", "7002")
    assert has_element?(view, "#miner-lucky-miner .miner-port", "start 1024")
    assert has_element?(view, "#miner-lucky-miner .miner-port", "lowest 1")
    assert has_element?(view, "#miner-bitaxe-gamma .miner-port", "7002")
    assert has_element?(view, "#miner-lucky-miner .miner-portrait")
    assert has_element?(view, "#miner-nerdminer-v2 .miner-portrait")
    assert has_element?(view, "#miner-bitaxe-gamma .miner-software", "bitaxe")
    assert has_element?(view, "#miner-nerdqaxe-plus-plus .miner-name", "NerdQAxe++")
    assert has_element?(view, "#miner-avalon-nano-3 .hash-range", "4.00 TH/s")
    assert has_element?(view, "#miner-avalon-q .miner-software", "cgminer")
    assert has_element?(view, "#nav-known-miners.is-current")
    assert has_element?(view, "#show-footer", "Show footer")
    assert has_element?(view, "#site-footer[hidden] img[alt='Discord']")
    refute has_element?(view, "#screen-fold #site-footer")
  end
end
