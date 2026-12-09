defmodule NerdminerraceWeb.AdminSimulationTest do
  use NerdminerraceWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  alias Nerdminerrace.Node.Cli
  alias Nerdminerrace.Shares.Log
  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.Field
  alias Nerdminerrace.Race.Meeting
  alias Nerdminerrace.Race.Setting
  alias Nerdminerrace.Race.Simulate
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

  test "the simulation button turns invented movement on and off", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/admin/game-config")
    assert has_element?(view, "#simulation-toggle")
    assert html =~ "Turn simulation on"
    refute Race.simulation_enabled?()

    html = view |> element("#simulation-toggle") |> render_click()
    assert html =~ "Turn simulation off"
    assert Race.simulation_enabled?()

    html = view |> element("#simulation-toggle") |> render_click()
    assert html =~ "Turn simulation on"
    refute Race.simulation_enabled?()
  end

  test "the miner count chooses how many addresses the simulation moves", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/admin/game-config")
    assert has_element?(view, "#simulated-miners-form")
    assert has_element?(view, "#simulated-miners-count")
    assert html =~ "#{Simulate.count()} of #{Simulate.count()} addresses move"
    assert Race.simulated_miner_count() == Simulate.count()

    html =
      view
      |> form("#simulated-miners-form", %{simulation: %{count: "4"}})
      |> render_submit()

    assert html =~ "4 of #{Simulate.count()} addresses move"
    assert has_element?(view, "#simulated-miners-count[value='4']")
    assert Race.simulated_miner_count() == 4

    html =
      view
      |> form("#simulated-miners-form", %{simulation: %{count: "0"}})
      |> render_submit()

    assert html =~ "0 of #{Simulate.count()} addresses move"
    assert Race.simulated_miner_count() == 0

    html =
      view
      |> form("#simulated-miners-form", %{simulation: %{count: "99"}})
      |> render_submit()

    assert html =~ "Enter a whole number from 0 to #{Simulate.count()}."
    assert has_element?(view, "#simulated-miners-error")
    assert Race.simulated_miner_count() == 0

    view
    |> form("#simulated-miners-form", %{simulation: %{count: "nope"}})
    |> render_submit()

    assert Race.simulated_miner_count() == 0
  end

  test "a full serie count grows to include miners added to the simulation" do
    Race.ensure_defaults()
    assert Race.set_simulated_miners(Field.count()) == :ok

    case Repo.get(Setting, "simulated_miners_roster") do
      nil -> :ok
      setting -> Repo.delete!(setting)
    end

    assert Race.simulated_miner_count() == Simulate.count()
    assert Simulate.extra_addresses() |> length() == 7
  end

  test "the font choices change the typeface used by the app", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/admin/game-config")
    assert has_element?(view, "#font-default.is-selected")
    assert has_element?(view, "#font-sample", "Pocket Miner Serie A")
    assert Race.font() == "default"

    html = view |> element("#font-audex") |> render_click()
    assert html =~ "Audex"
    assert has_element?(view, "#font-audex.is-selected")
    assert Race.font() == "audex"

    view |> element("#font-motion-control") |> render_click()
    assert has_element?(view, "#font-motion-control.is-selected")
    assert Race.font() == "motion-control"

    view |> element("#font-default") |> render_click()
    assert has_element?(view, "#font-default.is-selected")
    assert Race.font() == "default"
    assert Race.set_font("comic") == :error
  end

  test "resetting the current race aborts it without a payout", %{conn: conn} do
    address = hd(Field.addresses())
    meeting = Race.start_meeting(40, series: "Pocket Miner Serie", class_index: 0)
    Race.replace_entries(meeting, [%{address: address, distance: 50.0, samples: [50.0]}])

    assert {:ok, _} =
             Log.record(%{
               pool_id: Field.pool(),
               block_height: 50,
               difficulty: 2.0,
               network_difficulty: 1.0,
               miner: address,
               worker: "",
               user_agent: "NerdMinerV2",
               source: nil,
               hash: "000000ea7e98723aaa81d8ab7f028cae386a1ed43abdd81ca969c1d962724d1f",
               observed_at: DateTime.utc_now()
             })

    assert Log.list_current(Field.pool()) != []

    {:ok, view, _html} = live(conn, ~p"/admin/game-config")
    assert has_element?(view, "#reset-race", "Reset current race")
    assert has_element?(view, "#race-reset-state", "top ten hashes")

    view |> element("#reset-race") |> render_click()
    assert has_element?(view, "#race-reset-notice", "top ten hashes are cleared")
    assert Log.list_current(Field.pool()) == []

    assert Repo.get!(Meeting, meeting.id).status == "aborted"
    assert Race.entries(meeting.id) == []
    assert Race.result_places(meeting.id) == %{}
  end

  test "the clock intervals save the tower refresh and the datapoint interval", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/admin/game-config")
    assert has_element?(view, "#race-clock-form")
    assert has_element?(view, "#tower-refresh-ms")
    assert has_element?(view, "#sample-interval-ms")
    assert html =~ "refreshes every 2000 milliseconds = 2 seconds"
    assert html =~ "collected every 1000 milliseconds = 1 second"
    assert Race.tower_refresh_ms() == 2_000
    assert Race.sample_interval_ms() == 1_000

    html =
      view
      |> form("#race-clock-form", %{
        clock: %{tower_refresh_ms: "2500", sample_interval_ms: "500"}
      })
      |> render_submit()

    assert html =~ "refreshes every 2500 milliseconds = 2.5 seconds"
    assert html =~ "collected every 500 milliseconds = 0.5 seconds"
    assert Race.tower_refresh_ms() == 2_500
    assert Race.sample_interval_ms() == 500

    view
    |> form("#race-clock-form", %{
      clock: %{tower_refresh_ms: "50", sample_interval_ms: "1000"}
    })
    |> render_submit()

    assert has_element?(view, "#race-clock-error")
    assert Race.tower_refresh_ms() == 2_500
    assert Race.sample_interval_ms() == 500
  end

  test "a current block read failure is written on the race card", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/admin/game-config")

    case Cli.block_reading() do
      %{error: nil, height: height} ->
        assert has_element?(view, "#current-block", "Block #{height}")
        refute has_element?(view, "#block-error")

      %{error: error} ->
        assert has_element?(view, "#current-block", "Block —")

        for line <- String.split(error, "\n", trim: true) do
          assert has_element?(view, "#block-error", line)
        end
    end
  end

  test "a race wallet load failure is written on the card", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/admin/game-config")
    html = render(view)

    case Cli.reading() do
      %{error: nil, amount: amount} ->
        assert html =~ :erlang.float_to_binary(amount * 1.0, decimals: 8)
        refute has_element?(view, "#wallet-error")

      %{error: error} ->
        for line <- String.split(error, "\n", trim: true) do
          assert has_element?(view, "#wallet-error", line)
        end
    end
  end

  test "the payout switch turns payout and the red flag on and off", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/admin/game-config")
    assert has_element?(view, "#payout-toggle")
    assert html =~ "Turn payout off"
    assert Race.payout_enabled?()

    html = view |> element("#payout-toggle") |> render_click()
    assert html =~ "Turn payout on"
    refute Race.payout_enabled?()

    html = view |> element("#payout-toggle") |> render_click()
    assert html =~ "Turn payout off"
    assert Race.payout_enabled?()
  end
end
