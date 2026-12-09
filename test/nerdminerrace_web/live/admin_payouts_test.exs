defmodule NerdminerraceWeb.AdminPayoutsTest do
  use NerdminerraceWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  alias Nerdminerrace.Node.Cli
  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.Field
  alias Nerdminerrace.Repo

  setup %{conn: conn} do
    conn =
      put_req_header(
        conn,
        "authorization",
        "Basic " <> Base.encode64("admin:test-admin-password")
      )

    {:ok, conn: conn}
  end

  test "the ledger is empty until a finish is paid", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/admin")
    assert has_element?(view, "#nav-payouts", "Payouts")

    {:ok, view, _html} = live(conn, ~p"/admin/payouts")
    assert has_element?(view, "#nav-payouts[aria-current=page]")
    assert has_element?(view, "#race-wallet-balance", "Race wallet")
    assert has_element?(view, "#payout-wallet-balance", "BBLU")

    case Cli.reading() do
      %{error: nil} ->
        refute has_element?(view, "#payout-wallet-error")

      %{error: error} ->
        for line <- String.split(error, "\n", trim: true) do
          assert has_element?(view, "#payout-wallet-error", line)
        end
    end

    assert has_element?(view, "#payouts-empty", "No payouts yet.")
    assert has_element?(view, "#payout-page", "Page 1 of 1")
    refute has_element?(view, "#payout-next")
    refute has_element?(view, "#payout-prev")
  end

  test "paid finishes are listed a page at a time and unpaid finishes stay off the ledger", %{
    conn: conn
  } do
    address = hd(Field.addresses())
    other = Enum.at(Field.addresses(), 1)

    meeting = Race.start_meeting(1, series: "Pocket Miner Serie", class_index: 1)
    stamp = ~U[2026-06-01 12:00:00Z]

    for place <- 1..20 do
      meeting
      |> Race.record_result(%{rank: place, address: address}, 0.2, 40)
      |> Ecto.Changeset.change(inserted_at: DateTime.add(stamp, place, :second))
      |> Repo.update!()
    end

    meeting
    |> Race.record_result(%{rank: 21, address: address, distance: 2_500}, 9.9, 40)
    |> Ecto.Changeset.change(inserted_at: stamp)
    |> Repo.update!()

    Race.start_meeting(2)
    |> Race.record_result(%{rank: 1, address: other}, 0.0, 41)

    {:ok, view, _html} = live(conn, ~p"/admin/payouts")
    assert has_element?(view, "#payout-page", "Page 1 of 2")
    assert has_element?(view, "#payouts-table", Field.short_name(address))
    assert has_element?(view, "#payouts-table", "Pocket Miner Serie B")
    assert has_element?(view, "#payouts-table", "0.2 BBLU")
    assert has_element?(view, "#payouts-table", "—")
    refute has_element?(view, "#payouts-table", "9.9")
    refute has_element?(view, "#payouts-table", other)
    refute has_element?(view, "#payouts-empty")
    assert has_element?(view, "#payouts-table tbody tr:nth-child(20)")
    refute has_element?(view, "#payouts-table tbody tr:nth-child(21)")

    view |> element("#payout-next") |> render_click()
    assert has_element?(view, "#payout-page", "Page 2 of 2")
    assert has_element?(view, "#payouts-table", "9.9 BBLU")
    assert has_element?(view, "#payouts-table", "2.500 km")
    refute has_element?(view, "#payouts-table", "0.2 BBLU")
    assert has_element?(view, "#payouts-table tbody tr")
    refute has_element?(view, "#payouts-table tbody tr:nth-child(2)")

    view |> element("#payout-prev") |> render_click()
    assert has_element?(view, "#payout-page", "Page 1 of 2")

    {:ok, view, _html} = live(conn, ~p"/admin/payouts?page=99")
    assert has_element?(view, "#payout-page", "Page 2 of 2")

    {:ok, view, _html} = live(conn, ~p"/admin/payouts?page=nope")
    assert has_element?(view, "#payout-page", "Page 1 of 2")
  end
end
