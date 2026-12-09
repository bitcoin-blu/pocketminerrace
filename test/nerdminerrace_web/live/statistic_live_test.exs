defmodule NerdminerraceWeb.StatisticLiveTest do
  use NerdminerraceWeb.ConnCase, async: true
  import Phoenix.LiveViewTest

  alias Nerdminerrace.Race.Clock
  alias NerdminerraceWeb.StatisticLive

  test "statistic page opens on the last minute and can change focus", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/race/statistic")

    assert has_element?(view, "#race-chart")
    assert has_element?(view, "#race-plot")
    assert has_element?(view, "#y-axis")
    assert has_element?(view, "#x-axis")
    assert has_element?(view, "#focus-minute.is-selected")
    refute has_element?(view, "#focus-hour.is-selected")

    view |> element("#focus-five") |> render_click()
    assert has_element?(view, "#focus-five.is-selected")
    refute has_element?(view, "#focus-minute.is-selected")

    view |> element("#focus-hour") |> render_click()
    assert has_element?(view, "#focus-hour.is-selected")

    view |> element("#focus-all") |> render_click()
    assert has_element?(view, "#focus-all.is-selected")
    assert has_element?(view, "#x-axis .axis-block")
  end

  test "distance scale follows the selected window" do
    five = StatisticLive.chart(race_fixture(), :five)
    minute = StatisticLive.chart(race_fixture(), :minute)
    hour = StatisticLive.chart(race_fixture(), :hour)
    all = StatisticLive.chart(race_fixture(), :all)

    assert Enum.all?(minute.y_ticks, &(&1.value > 9_000))
    assert Enum.all?(hour.y_ticks, &(&1.value > 7_000))
    assert Enum.any?(all.y_ticks, &(&1.value < 500))

    assert Enum.any?(minute.y_ticks, &(&1.label =~ "km"))
    five_labels = Enum.map(five.y_ticks, & &1.label)
    assert length(five_labels) > 1
    assert five_labels == Enum.uniq(five_labels)

    assert "5s" in Enum.map(five.x_ticks, & &1.label)
    assert "0" in Enum.map(five.x_ticks, & &1.label)
    assert "60s" in Enum.map(minute.x_ticks, & &1.label)
    assert "0" in Enum.map(minute.x_ticks, & &1.label)
    assert "60m" in Enum.map(hour.x_ticks, & &1.label)

    assert hd(all.x_ticks).sublabel == "10"
    assert List.last(all.x_ticks).sublabel == "14"
    assert hd(all.x_ticks).label == "0:00"
  end

  test "a yellow flag is drawn only inside the focus" do
    minute = StatisticLive.chart(race_fixture(), :minute)
    all = StatisticLive.chart(race_fixture(), :all)

    assert length(minute.bands) == 1
    assert length(all.bands) == 2
  end

  test "chart samples keep the ends of each window" do
    samples = Enum.map(0..4_999, &(&1 * 1.0))
    chart = Clock.chart_samples(samples)

    assert {0.0, 0} == hd(chart.all)
    assert {4_999.0, 4_999} == List.last(chart.all)

    assert {1_399.0, 0} == hd(chart.hour)
    assert {4_999.0, 3_600} == List.last(chart.hour)

    assert length(chart.minute) == 61
    assert {4_939.0, 0} == hd(chart.minute)
    assert {4_999.0, 60} == List.last(chart.minute)

    assert length(chart.five) == 6
    assert {4_994.0, 0} == hd(chart.five)
    assert {4_999.0, 5} == List.last(chart.five)
  end

  test "a full window touches the left and right edges" do
    samples = Enum.map(0..4_999, &(&1 * 1.0))

    race = %{
      sample_count: length(samples),
      start_height: 1,
      height: 2,
      bands: [],
      rows: [
        %{
          address: "a",
          livery: "03",
          distance: 4_999.0,
          samples: Clock.chart_samples(samples)
        }
      ]
    }

    for focus <- [:five, :minute, :hour] do
      line = StatisticLive.chart(race, focus).lines["a"]
      [left | _] = String.split(line, " ")
      right = line |> String.split(" ") |> List.last()

      assert String.starts_with?(left, "0.00,"), "#{focus} starts inset"
      assert String.starts_with?(right, "100.00,"), "#{focus} ends inset"
    end
  end

  defp race_fixture do
    %{
      sample_count: 3_600,
      start_height: 10,
      height: 14,
      bands: [0, 10, 3_560, 3_570],
      rows: [
        %{
          address: "a",
          livery: "03",
          distance: 10_000.0,
          samples: %{
            all: [{0.0, 0}, {10_000.0, 3_599}],
            hour: [{8_000.0, 0}, {10_000.0, 3_599}],
            minute: [{9_800.0, 0}, {10_000.0, 60}],
            five: [{9_995.0, 0}, {10_000.0, 5}]
          }
        }
      ]
    }
  end
end
