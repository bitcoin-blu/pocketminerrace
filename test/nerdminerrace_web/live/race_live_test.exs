defmodule NerdminerraceWeb.RaceLiveTest do
  use NerdminerraceWeb.ConnCase, async: true
  import Phoenix.LiveViewTest

  test "landing opens the current race", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/")
    assert has_element?(view, "#race-stage[data-screen='landing'][phx-hook='RaceAudio']")
    refute has_element?(view, "#theme-audio")

    assert html =~ "/sounds/pure_raceway_bpm160.mp3"
    assert has_element?(view, "#series-mark", "[BBLU] Bitcoin-Blu Miner Race")
    assert has_element?(view, "a[aria-label='Current race']")
    assert has_element?(view, "#how-to-connect[aria-label='How to connect']")
    assert has_element?(view, "#race-purse", "Every block a race.")
    assert has_element?(view, "#race-purse-line", "Every race 10.1 BBLU.")
    assert has_element?(view, "#bblu-mark[alt='BBLU'][src='/images/bitcoin-blu.png']")
    assert has_element?(view, "#bblu-site[href='https://www.bitcoin-blu.org']", "bitcoin-blu.org")

    assert has_element?(
             view,
             "#bblu-explorer[href='https://blockexplorer.bitcoin-blu.org']",
             "blockexplorer.bitcoin-blu.org"
           )

    assert has_element?(
             view,
             "#race-purse-note",
             "Every mined block pays 10.1 BBLU to the race. Blocks found in under 1 minute don't count."
           )

    assert html =~ ~s(id="race-purse")
    assert :binary.match(html, ~s(id="race-purse")) < :binary.match(html, ~s(id="miner-connect"))
    assert has_element?(view, "#miner-connect", "Connect your pocket Miner!")
    assert has_element?(view, "#miner-connect", "Solo pool")
    assert has_element?(view, "#miner-connect", "63%")
    assert has_element?(view, "#miner-connect", "37%")
    assert has_element?(view, "#stratum-7902", "pocketminerrace.bitcoin-blu.org:7902")
    assert has_element?(view, "#stratum-7902", "NerdMiner")
    assert has_element?(view, "#stratum-7902", "USB Lottery Miner")
    assert has_element?(view, "#stratum-7902", "NMMiner")
    assert has_element?(view, "#stratum-7002", "pocketminerrace.bitcoin-blu.org:7002")
    assert has_element?(view, "#stratum-7002", "Other miners")
    assert has_element?(view, "#example-address", "bb1qv30kwjq9km56ye44hh3lcnr0nvemz3thhjcmnv")
    assert has_element?(view, "#miner-password", "x")
    assert has_element?(view, "#series-menu")
    assert has_element?(view, "#race-info", "Information")
    assert has_element?(view, "#pool-rules", "Solo pool")
    assert has_element?(view, "#pool-rules", "7902")
    assert has_element?(view, "#pool-rules", "7002")
    assert has_element?(view, "#pool-rules", "63%")
    assert has_element?(view, "#pool-rules", "37%")
    assert has_element?(view, "#pool-rules", "password is x")
    assert has_element?(view, "#game-idea", "yellow flag")
    assert has_element?(view, "#winner-payouts", "2.5 BBLU")
    assert has_element?(view, "#winner-payouts", "one tenth")
    assert has_element?(view, "#game-rules", "25")
    assert has_element?(view, "#game-rules", "2016")
    assert has_element?(view, "#game-rules", "Pocket Miner Serie")
    assert has_element?(view, "#game-rules", "any software name")
    assert has_element?(view, "#game-rules", "500 kH/s")
    assert has_element?(view, "#game-rules", "1 GH/s")
    assert has_element?(view, "#game-rules", "20 TH/s")
    assert html =~ "Pocket Miner Serie"
    assert html =~ "Mini Miner Serie"
    assert html =~ "AXE Serie"
    assert has_element?(view, ".series-drop-default", "Pocket Miner Serie")
    refute has_element?(view, "a.series-drop-default")
    assert has_element?(view, "#series-link")
    assert has_element?(view, "#admin-link")
    assert has_element?(view, "#show-footer", "Show footer")
    assert has_element?(view, "#site-footer[hidden]", "Disclaimer")
    assert has_element?(view, "#third-party-licenses", "SIL Open Font License")
    assert has_element?(view, "#third-party-licenses", "Audex")
    assert has_element?(view, "#third-party-licenses", "Motion Control")
    assert has_element?(view, "#site-footer img[alt='Discord']")
    assert has_element?(view, "#site-footer img[alt='Bitcoin Forum']")
    assert has_element?(view, "#site-footer img[alt='Telegram']")
    assert has_element?(view, "#site-footer img[alt='GitHub']")
    assert has_element?(view, "#site-footer img[alt='X']")
    refute has_element?(view, "#race-stage #site-footer")

    page = get(conn, ~p"/")
    document = html_response(page, 200)
    assert document =~ ~s(rel="icon")
    assert document =~ "/favicon.ico"
    assert document =~ "/favicon-32x32.png"
    assert document =~ "/favicon-192x192.png"
    assert document =~ "/images/footer/discord.png"

    {:ok, race, _html} = live(conn, ~p"/race")
    assert has_element?(race, "#site-footer")
    refute has_element?(race, "#race-stage #site-footer")
    assert has_element?(race, "#timing-tower")
    assert has_element?(race, "#miner-summary")
    assert has_element?(race, "#summary-speed", "Speed: 0 m/s")
    assert has_element?(race, "#summary-rank", "1")
    assert has_element?(race, "#summary-name")
    assert has_element?(race, "#summary-points")
    assert has_element?(race, "#current-block", "Block")
    assert has_element?(race, "#race-minute", "Minute 0")
    race_html = render(race)
    {speed_at, _} = :binary.match(race_html, "id=\"summary-speed\"")
    {rate_at, _} = :binary.match(race_html, ">Hashrate")
    assert speed_at < rate_at
    assert has_element?(race, "#tower-slot-22", "22")
    assert length(Regex.scan(~r/\btower-row\b/, render(race))) == 22
    assert has_element?(race, "a[aria-label='Miner configuration'][data-tracks*='vintage_menu']")
    assert has_element?(race, "a[aria-label='Current race'][data-tracks*='pure_raceway_bpm160']")
    assert has_element?(race, "#timing-tower[phx-hook='TimingTower']")
    assert has_element?(race, ".tower-row.is-selected .pos", "1")
    refute has_element?(race, "#timing-tower.is-flashing")
  end

  test "a live class update does not crash the series menu", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    [pocket | _] = Nerdminerrace.Race.list_series()

    send(view.pid, {
      :boards,
      [
        %{
          series: "Pocket Miner Serie A",
          series_id: pocket.id,
          series_name: pocket.name,
          class_index: 0,
          flag: :none,
          rows: []
        }
      ]
    })

    assert Process.alive?(view.pid)
    assert has_element?(view, "#series-link", "Pocket Miner Serie A")
  end

  test "a saved name and car show in the timing tower", %{conn: conn} do
    address = hd(Nerdminerrace.Race.Field.addresses())

    assert {:ok, _} =
             Nerdminerrace.Race.save_profile(address, %{name: "NewCarName", livery: "01"})

    {:ok, view, _html} = live(conn, ~p"/race")

    assert has_element?(view, "#miner-#{address} .name", "NewCarName")
    assert has_element?(view, "#miner-#{address} .car img[src*='/images/cars/01.png']")
  end

  test "the tower shows the miner name and car", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/race")
    race = Nerdminerrace.Race.static_view()
    [first | rest] = race.rows
    named = %{first | name: "abcdefghij1234567890", livery: "01"}

    send(view.pid, {:race, %{race | rows: [named | rest]}})

    assert has_element?(view, "#miner-#{named.address} .name", "abcdefghij1234567890")
    assert has_element?(view, "#miner-#{named.address} .car img[src*='/images/cars/01.png']")
    assert has_element?(view, "#miner-summary", "abcdefghij1234567890")
  end

  test "a rank change keeps the miner on the same tower row", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/race")
    race = Nerdminerrace.Race.static_view()
    [first, second | rest] = race.rows

    send(view.pid, {:race, %{race | rows: [%{second | rank: 1}, %{first | rank: 2} | rest]}})

    assert has_element?(view, "#miner-#{second.address} .pos", "1")
    assert has_element?(view, "#miner-#{first.address} .pos", "2")
    assert has_element?(view, "#timing-tower[phx-hook='TimingTower']")
    refute has_element?(view, "#miner-#{first.address}[phx-hook]")
  end

  test "a new minute opens a rank-change column and then eases it shut", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/race")
    race = Nerdminerrace.Race.static_view()
    [gainer, loser, same | _] = race.rows

    rows =
      Enum.map(race.rows, fn row ->
        delta =
          cond do
            row.address == gainer.address -> 2
            row.address == loser.address -> -1
            true -> 0
          end

        Map.put(row, :delta, delta)
      end)

    send(view.pid, {:race, %{race | sample_count: 60, height: 120, rows: rows}})

    assert has_element?(view, "#current-block", "Block 120")
    assert has_element?(view, "#race-minute", "Minute 1")
    assert has_element?(view, "#timing-tower.is-flashing")
    assert has_element?(view, "#delta-#{gainer.address} .delta-up", "2")
    assert has_element?(view, "#delta-#{loser.address} .delta-down", "1")
    refute has_element?(view, "#delta-#{same.address} .delta-mark")

    send(view.pid, {:race, %{race | sample_count: 65, height: 120, rows: rows}})

    refute has_element?(view, "#timing-tower.is-flashing")
    assert has_element?(view, "#delta-#{gainer.address} .delta-up", "2")
  end

  test "a pool miner in the tower can open config", %{conn: conn} do
    address = "bb1q6ef2lf8vu0ak28etcvjz0vpxkczd2v4jaq9jwn"
    {:ok, config, _} = live(conn, ~p"/race/config")

    config
    |> form("#config-gate", gate: %{address: address})
    |> render_submit()

    assert has_element?(config, "#config-gate")

    Nerdminerrace.Race.ensure_miner(address)

    config
    |> form("#config-gate", gate: %{address: address})
    |> render_submit()

    refute has_element?(config, "#config-gate")
    assert has_element?(config, "#miner-form")
    assert has_element?(config, "#speed-panel", "Last 10 shares")
  end

  test "statistic, miners, winners, and config pages render", %{conn: conn} do
    {:ok, statistic, _} = live(conn, ~p"/race/statistic")
    assert has_element?(statistic, "#race-chart")

    {:ok, miners, _} = live(conn, ~p"/race/miners")
    assert has_element?(miners, "#start-grid li:first-child .grid-slot", "1")
    assert has_element?(miners, "#start-grid .grid-points")
    assert has_element?(miners, "#start-grid .grid-team .team-badge")
    assert has_element?(miners, "#start-grid .grid-team", "BBLU")

    {:ok, winners, _} = live(conn, ~p"/race/winners")
    assert has_element?(winners, "#winners")

    {:ok, season, _} = live(conn, ~p"/race/winners?tab=season")
    assert has_element?(season, "#season-table")
    assert has_element?(season, "#season-current")
    assert has_element?(season, "#season-range")

    {:ok, config, _} = live(conn, ~p"/race/config")
    assert has_element?(config, "#browser-panel", "Browser")
    assert has_element?(config, "#music-toggle", "Background music")
    assert has_element?(config, "#music-toggle", "On")
    refute has_element?(config, "#effects-toggle")
    gate_html = render(config)
    {browser_at, _} = :binary.match(gate_html, "id=\"browser-panel\"")
    {gate_at, _} = :binary.match(gate_html, "id=\"config-gate\"")
    assert browser_at < gate_at
    assert has_element?(config, "#config-gate")

    address = hd(Nerdminerrace.Race.Field.addresses())

    config
    |> form("#config-gate", gate: %{address: address})
    |> render_submit()

    assert has_element?(config, "#browser-panel", "Browser")
    assert has_element?(config, "#music-toggle", "Background music")
    refute has_element?(config, "#effects-toggle")
    refute has_element?(config, "#sound-toggle")
    assert has_element?(config, "#miner-details", "Submitted shares")
    assert has_element?(config, "#speed-panel", "Last 10 shares")
    assert has_element?(config, "#speed-shares-empty", "No shares on this block yet")
    assert has_element?(config, "#submitted-shares")
    assert has_element?(config, "#miner-hashrate")
    assert has_element?(config, "#payout-status")
    assert has_element?(config, "#mined-blocks")
    assert has_element?(config, "#mined-blocks-empty", "No blocks mined yet")

    race = Nerdminerrace.Race.static_view()

    rows =
      Enum.map(race.rows, fn row ->
        if row.address == address do
          %{
            row
            | speed_parts: [
                %{
                  hash: String.duplicate("ab", 32),
                  bits: 4,
                  observed_at: ~U[2026-12-08 06:10:00.000000Z],
                  block_height: 59_862
                },
                %{hash: nil, bits: 5}
              ]
          }
        else
          row
        end
      end)

    send(config.pid, {:race, %{race | rows: rows}})

    assert has_element?(config, "#speed-shares", "Timestamp")
    assert has_element?(config, "#speed-shares", "Block")
    assert has_element?(config, "#speed-share-1", "4")
    assert has_element?(config, "#speed-share-1", "ababababab…abababab")
    assert has_element?(config, "#speed-share-1", "2026-12-08 06:10:00 UTC")
    assert has_element?(config, "#speed-share-1", "59862")
    assert has_element?(config, "#speed-share-2", "Simulated 2")
    assert has_element?(config, "#speed-share-2", "5")
    assert has_element?(config, "#speed-share-2 .share-time", "—")
    assert has_element?(config, "#speed-share-2 .share-block", "—")
    assert has_element?(config, "#speed-total", "9 m/s")
    refute has_element?(config, "#speed-shares-empty")
    assert has_element?(config, "#miner-form input[maxlength='20']")
    assert has_element?(config, "#team-form input[maxlength='20']")
  end

  test "miner and team names stop at 20 characters", %{conn: conn} do
    address = Enum.at(Nerdminerrace.Race.Field.addresses(), 5)
    {:ok, config, _} = live(conn, ~p"/race/config")

    config
    |> form("#config-gate", gate: %{address: address})
    |> render_submit()

    long = String.duplicate("n", 21)

    config
    |> form("#miner-form", miner: %{name: long})
    |> render_submit()

    assert has_element?(config, "#miner-form", "at most 20 characters")
    assert Nerdminerrace.Race.get_miner(address).name in [nil, ""]

    config
    |> form("#miner-form", miner: %{name: String.duplicate("n", 20)})
    |> render_submit()

    assert Nerdminerrace.Race.get_miner(address).name == String.duplicate("n", 20)

    config
    |> form("#team-form", team: %{name: long})
    |> render_submit()

    assert has_element?(config, "#team-form", "at most 20 characters")
    assert Nerdminerrace.Race.get_miner(address).team == nil

    config
    |> form("#team-form", team: %{name: "  Pit Lane Crew  "})
    |> render_submit()

    assert Nerdminerrace.Race.get_miner(address).team.name == "Pit Lane Crew"
  end

  test "empty clears the team image and revert asks before restoring the opened config", %{
    conn: conn
  } do
    address = Enum.at(Nerdminerrace.Race.Field.addresses(), 7)
    {:ok, config, _} = live(conn, ~p"/race/config")

    config
    |> form("#config-gate", gate: %{address: address})
    |> render_submit()

    assert has_element?(config, "#empty-bitmap", "Empty")
    assert has_element?(config, "#revert-team", "Revert change")
    assert has_element?(config, "#revert-miner", "Revert change")
    assert has_element?(config, "#pixel-7-0[style*='#1e8fff']")

    config |> element("#empty-bitmap") |> render_click()
    assert has_element?(config, "#pixel-7-0[style*='transparent']")

    config |> element("#revert-team") |> render_click()
    assert has_element?(config, "#revert-dialog", "when this config was opened")
    config |> element("#revert-no") |> render_click()
    refute has_element?(config, "#revert-dialog")
    assert has_element?(config, "#pixel-7-0[style*='transparent']")

    config |> element("#revert-team") |> render_click()
    config |> element("#revert-yes") |> render_click()
    refute has_element?(config, "#revert-dialog")
    assert has_element?(config, "#pixel-7-0[style*='#1e8fff']")

    config |> element("#livery-02") |> render_click()
    assert has_element?(config, "#livery-02.is-selected")

    config
    |> form("#miner-form", miner: %{name: "Pit Lane"})
    |> render_change()

    assert has_element?(config, "#miner-form input[name='miner[name]'][value='Pit Lane']")

    config |> element("#revert-miner") |> render_click()
    config |> element("#revert-no") |> render_click()
    assert has_element?(config, "#livery-02.is-selected")
    assert has_element?(config, "#miner-form input[name='miner[name]'][value='Pit Lane']")

    config |> element("#revert-miner") |> render_click()
    config |> element("#revert-yes") |> render_click()
    refute has_element?(config, "#livery-02.is-selected")
    refute has_element?(config, "#miner-form input[name='miner[name]'][value='Pit Lane']")
  end

  test "winners show distance, and a short race has no winner", %{conn: conn} do
    [first, second | _] = Nerdminerrace.Race.Field.addresses()

    short = Nerdminerrace.Race.start_meeting(1, class_index: 0)
    Nerdminerrace.Race.record_result(short, %{rank: 1, address: first, distance: 400}, 0.0, 10)
    Nerdminerrace.Race.close_meeting(short, 10)

    long = Nerdminerrace.Race.start_meeting(20, class_index: 1)
    Nerdminerrace.Race.record_result(long, %{rank: 1, address: second, distance: 2_500}, 0.0, 30)
    Nerdminerrace.Race.close_meeting(long, 30)

    {:ok, view, _} = live(conn, ~p"/race/winners")

    assert has_element?(view, "#winners-table", "Distance")
    assert has_element?(view, "#winner-#{long.id}", "2.500 km")
    assert has_element?(view, "#winner-#{short.id}", "No winner")
    assert has_element?(view, "#winner-#{short.id}", "0.400 km")
  end
end
