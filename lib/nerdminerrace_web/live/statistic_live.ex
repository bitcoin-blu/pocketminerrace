defmodule NerdminerraceWeb.StatisticLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.RaceComponents
  alias Nerdminerrace.Race

  @five 5
  @minute 60
  @hour 3_600

  @impl true
  def mount(params, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(Nerdminerrace.PubSub, Race.topic())
    key = Race.class_key(params)

    {:ok,
     socket
     |> assign(:page_title, "Current race statistic")
     |> assign(:class_key, key)
     |> assign(:race, Race.view(key))
     |> assign(:focus, :minute)
     |> assign(:selected, nil)}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    key = Race.class_key(params)
    {:noreply, assign(socket, class_key: key, race: Race.view(key))}
  end

  @impl true
  def handle_info({:boards, views}, socket) do
    {:noreply,
     assign(socket, :race, Race.pick(views, socket.assigns.class_key) || socket.assigns.race)}
  end

  def handle_info({:race, race}, %{assigns: %{class_key: nil}} = socket) do
    {:noreply, assign(socket, :race, race)}
  end

  def handle_info(_message, socket), do: {:noreply, socket}

  @impl true
  def handle_event("select", %{"address" => address}, socket) do
    selected = if socket.assigns.selected == address, do: nil, else: address
    {:noreply, assign(socket, :selected, selected)}
  end

  def handle_event("focus", %{"focus" => focus}, socket) do
    {:noreply, assign(socket, :focus, focus_of(focus))}
  end

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :chart, chart(assigns.race, assigns.focus))

    ~H"""
    <.shell race={@race} screen="statistic">
      <section id="race-chart" class="glass chart-card">
        <div id="chart-focus" class="chart-focus" role="group" aria-label="Chart focus">
          <button
            type="button"
            id="focus-five"
            phx-click="focus"
            phx-value-focus="five"
            aria-pressed={to_string(@focus == :five)}
            class={@focus == :five && "is-selected"}
          >
            Last 5 seconds
          </button>
          <button
            type="button"
            id="focus-minute"
            phx-click="focus"
            phx-value-focus="minute"
            aria-pressed={to_string(@focus == :minute)}
            class={@focus == :minute && "is-selected"}
          >
            Last minute
          </button>
          <button
            type="button"
            id="focus-hour"
            phx-click="focus"
            phx-value-focus="hour"
            aria-pressed={to_string(@focus == :hour)}
            class={@focus == :hour && "is-selected"}
          >
            Last hour
          </button>
          <button
            type="button"
            id="focus-all"
            phx-click="focus"
            phx-value-focus="all"
            title="Since the block where the race started"
            aria-label="All, since the block where the race started"
            aria-pressed={to_string(@focus == :all)}
            class={@focus == :all && "is-selected"}
          >
            All
          </button>
        </div>
        <div class="chart-frame">
          <div id="y-axis" class="y-scale">
            <span class="y-tick y-sizer">{@chart.y_width}</span>
            <span :for={tick <- @chart.y_ticks} class="y-tick" style={tick.style}>
              {tick.label}
            </span>
          </div>
          <svg
            id="race-plot"
            class="plot"
            viewBox="0 0 100 100"
            preserveAspectRatio="none"
            role="img"
            aria-label={@chart.label}
          >
            <rect
              :for={band <- @chart.bands}
              x={band.x}
              y="0"
              width={band.width}
              height="100"
              fill="rgba(250, 204, 21, 0.38)"
            />
            <line
              :for={tick <- @chart.y_ticks}
              x1="0"
              y1={tick.y}
              x2="100"
              y2={tick.y}
              class="chart-grid"
            />
            <line
              :for={tick <- @chart.x_ticks}
              x1={tick.x}
              y1="0"
              x2={tick.x}
              y2="100"
              class="chart-grid"
            />
            <polyline
              :for={row <- @race.rows}
              id={"line-#{row.address}"}
              points={Map.get(@chart.lines, row.address, "")}
              fill="none"
              stroke={stroke(row)}
              stroke-linejoin="round"
              stroke-linecap="round"
              class={@selected == row.address && "is-selected"}
            />
          </svg>
          <div id="x-axis" class={["x-scale", @focus == :all && "has-blocks"]}>
            <span :for={tick <- @chart.x_ticks} class={["x-tick", tick.edge]} style={tick.style}>
              {tick.label}
              <small :if={tick.sublabel} class="axis-block">{tick.sublabel}</small>
            </span>
          </div>
        </div>
        <ul class="legend">
          <li :for={row <- @race.rows}>
            <button
              type="button"
              id={"legend-#{row.address}"}
              phx-click="select"
              phx-value-address={row.address}
              class={[@selected == row.address && "is-selected"]}
            >
              <.car livery={row.livery} />
              <span>{row.name}</span>
            </button>
          </li>
        </ul>
      </section>
    </.shell>
    """
  end

  @doc false
  def chart(race, focus) do
    focus = focus_of(focus)
    {y_min, y_max} = y_domain(distances(race, focus))

    y_ticks = y_ticks(y_min, y_max)
    x_ticks = x_ticks(race, focus)

    %{
      label: chart_label(focus),
      y_width: widest_label(y_ticks),
      y_ticks: y_ticks,
      x_ticks: x_ticks,
      bands: band_shapes(race, focus),
      lines:
        Map.new(race.rows, fn row ->
          {row.address, line_points(row, race, focus, y_min, y_max)}
        end)
    }
  end

  defp focus_of("five"), do: :five
  defp focus_of("hour"), do: :hour
  defp focus_of("all"), do: :all
  defp focus_of("minute"), do: :minute
  defp focus_of(focus) when focus in [:five, :minute, :hour, :all], do: focus
  defp focus_of(_focus), do: :minute

  defp chart_label(:five), do: "Race distance, last 5 seconds"
  defp chart_label(:hour), do: "Race distance, last hour"
  defp chart_label(:all), do: "Race distance since the start block"
  defp chart_label(:minute), do: "Race distance, last minute"

  defp distances(race, focus) do
    Enum.flat_map(race.rows, fn row ->
      Enum.map(series(row, focus), &elem(&1, 0))
    end)
  end

  defp y_domain([]), do: {0.0, 1.0}

  defp y_domain(values) do
    lo = Enum.min(values) * 1.0
    hi = Enum.max(values) * 1.0
    span = hi - lo

    if span < 1.0 do
      {if(lo >= 0.0, do: max(lo - 1.0, 0.0), else: lo - 1.0), hi + 1.0}
    else
      pad = span * 0.08
      bottom = if lo >= 0.0, do: max(lo - pad, 0.0), else: lo - pad
      {bottom, hi + pad}
    end
  end

  defp y_ticks(y_min, y_max) do
    span = max(y_max - y_min, 1.0e-9)
    values = ticks(y_min, y_max)
    step = tick_step(values)

    Enum.map(values, fn value ->
      y = (1 - (value - y_min) / span) * 100

      %{
        value: value,
        y: Float.round(y, 2),
        label: format_distance(value, step),
        style: "top: #{float_text(y)}%"
      }
    end)
  end

  defp tick_step(values) do
    values
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.map(fn [left, right] -> abs(right - left) end)
    |> case do
      [] -> 1.0
      steps -> Enum.min(steps)
    end
  end

  defp x_ticks(_race, :five), do: ago_ticks(@five, 1, "s")
  defp x_ticks(_race, :minute), do: ago_ticks(@minute, 15, "s")
  defp x_ticks(_race, :hour), do: ago_ticks(@hour, 600, "m")

  defp x_ticks(race, :all) do
    span = axis_span(race, :all)
    step = nice_time_step(span)
    values = elapsed_marks(span, step)
    left = block_text(race.start_height || race.height)
    right = block_text(race.height)

    values
    |> Enum.map(fn seconds ->
      pct = seconds / span * 100

      %{
        x: Float.round(pct, 2),
        label: format_elapsed(seconds),
        sublabel: nil,
        value: seconds,
        style: "left: #{float_text(pct)}%"
      }
    end)
    |> tag_edges()
    |> Enum.map(fn tick ->
      sublabel =
        case tick.edge do
          "is-start" -> left
          "is-end" -> right
          _ -> nil
        end

      %{tick | sublabel: sublabel}
    end)
  end

  defp ago_ticks(span, step, unit) do
    0..span//step
    |> Enum.map(fn from_left ->
      ago = span - from_left
      pct = from_left / span * 100

      %{
        x: Float.round(pct, 2),
        label: ago_label(ago, unit),
        sublabel: nil,
        value: ago,
        style: "left: #{float_text(pct)}%"
      }
    end)
    |> tag_edges()
  end

  defp ago_label(0, _unit), do: "0"
  defp ago_label(ago, "m"), do: "#{div(ago, 60)}m"
  defp ago_label(ago, "s"), do: "#{ago}s"

  defp elapsed_marks(span, step) do
    marks = Enum.to_list(0..span//step)
    if List.last(marks) == span, do: marks, else: marks ++ [span]
  end

  defp tag_edges(ticks) do
    last = length(ticks) - 1

    ticks
    |> Enum.with_index()
    |> Enum.map(fn {tick, index} ->
      edge =
        cond do
          last <= 0 -> "is-mid"
          index == 0 -> "is-start"
          index == last -> "is-end"
          true -> "is-mid"
        end

      Map.put(tick, :edge, edge)
    end)
  end

  defp ticks(min_v, max_v) do
    step = nice_step((max_v - min_v) / 4)
    first = Float.ceil(min_v / step - 1.0e-9) * step

    0..8
    |> Enum.map(fn index -> clean(first + index * step, step) end)
    |> Enum.filter(fn tick -> tick >= min_v - step * 1.0e-6 and tick <= max_v + step * 1.0e-6 end)
    |> Enum.uniq()
  end

  defp nice_step(rough) when rough <= 0, do: 1.0

  defp nice_step(rough) do
    exponent = :math.floor(:math.log10(rough))
    magnitude = :math.pow(10, exponent)
    normalized = rough / magnitude

    factor =
      cond do
        normalized <= 1 -> 1
        normalized <= 2 -> 2
        normalized <= 2.5 -> 2.5
        normalized <= 5 -> 5
        true -> 10
      end

    factor * magnitude
  end

  defp nice_time_step(span) do
    rough = max(span / 4, 1)

    [
      1,
      2,
      5,
      10,
      15,
      30,
      60,
      120,
      300,
      600,
      900,
      1800,
      3600,
      7200,
      14_400,
      21_600,
      43_200,
      86_400
    ]
    |> Enum.find(86_400, &(&1 >= rough))
  end

  defp clean(tick, step) do
    Float.round(tick, decimals(step))
  end

  defp decimals(step) do
    text =
      step
      |> :erlang.float_to_binary(decimals: 8)
      |> String.trim_trailing("0")
      |> String.trim_trailing(".")

    case String.split(text, ".") do
      [_whole, frac] -> min(String.length(frac), 4)
      _ -> 0
    end
  end

  defp band_shapes(race, focus) do
    last = last_index(race)
    span = axis_span(race, focus)

    race
    |> band_pairs()
    |> Enum.flat_map(fn {start, stop} ->
      left = x_fraction(start, last, span)
      right = x_fraction(stop, last, span)
      visible_left = max(min(left, right), 0.0)
      visible_right = min(max(left, right), 1.0)

      if visible_right - visible_left > 0 do
        width = max((visible_right - visible_left) * 100, 0.45)
        x = min(visible_left * 100, 100 - width)
        [%{x: Float.round(x, 2), width: Float.round(width, 2)}]
      else
        []
      end
    end)
  end

  defp band_pairs(%{bands: bands}) when is_list(bands), do: pair(bands)
  defp band_pairs(_race), do: []

  defp pair([start, stop | rest]), do: [{start, stop} | pair(rest)]
  defp pair(_), do: []

  defp line_points(row, race, focus, y_min, y_max) do
    points = series(row, focus)

    case points do
      [] ->
        ""

      [{distance, index}] ->
        {x, y} = xy(distance, index, race, focus, y_min, y_max)
        x0 = max(x - 0.6, 0.0)
        x1 = min(x + 0.6, 100.0)
        "#{float_text(x0)},#{float_text(y)} #{float_text(x1)},#{float_text(y)}"

      _ ->
        points
        |> Enum.map(fn {distance, index} ->
          {x, y} = xy(distance, index, race, focus, y_min, y_max)
          "#{float_text(x)},#{float_text(y)}"
        end)
        |> Enum.join(" ")
    end
  end

  defp xy(distance, index, race, focus, y_min, y_max) do
    count = sample_count(race)
    absolute = absolute_index(index, focus, count)
    fraction = x_fraction(absolute, last_index(race), axis_span(race, focus))
    height = (distance * 1.0 - y_min) / max(y_max - y_min, 1.0e-9)
    {clamp(fraction) * 100, (1 - clamp(height)) * 100}
  end

  defp series(row, focus) do
    case Map.get(row, :samples) do
      %{^focus => points} when is_list(points) -> points
      list when is_list(list) and focus == :all -> Enum.with_index(list)
      list when is_list(list) -> list |> Enum.take(-window_seconds(focus)) |> Enum.with_index()
      _ -> []
    end
  end

  defp absolute_index(index, :all, _count), do: index

  defp absolute_index(index, focus, count) do
    count - min(window_seconds(focus), count) + index
  end

  defp window_seconds(:five), do: @five + 1
  defp window_seconds(:hour), do: @hour + 1
  defp window_seconds(:minute), do: @minute + 1
  defp window_seconds(:all), do: @hour

  defp axis_span(_race, :five), do: @five
  defp axis_span(_race, :minute), do: @minute
  defp axis_span(_race, :hour), do: @hour
  defp axis_span(race, :all), do: max(sample_count(race) - 1, 1)

  defp x_fraction(index, last, span), do: (index - last + span) / span

  defp last_index(race), do: max(sample_count(race) - 1, 0)

  defp sample_count(race) do
    case Map.get(race, :sample_count) do
      count when is_integer(count) -> count
      _ -> 0
    end
  end

  defp clamp(value) when value < 0, do: 0.0
  defp clamp(value) when value > 1, do: 1.0
  defp clamp(value), do: value * 1.0

  defp widest_label([]), do: "0 m"

  defp widest_label(ticks) do
    ticks
    |> Enum.map(& &1.label)
    |> Enum.max_by(&String.length/1)
  end

  defp format_distance(n, step) do
    n = n * 1.0

    cond do
      abs(n) >= 1_000 -> format_unit(n / 1000, "km", km_decimals(step))
      abs(n) >= 100 or n == trunc(n) * 1.0 -> Integer.to_string(round(n)) <> " m"
      abs(n) >= 10 -> float_text(Float.round(n, 1), 1) <> " m"
      true -> float_text(Float.round(n, 2), 2) <> " m"
    end
  end

  defp km_decimals(step) when step >= 1_000, do: 0
  defp km_decimals(step) when step >= 100, do: 1
  defp km_decimals(step) when step >= 10, do: 2
  defp km_decimals(step) when step >= 1, do: 3
  defp km_decimals(_step), do: 4

  defp format_unit(n, unit, 0), do: Integer.to_string(round(n)) <> " " <> unit

  defp format_unit(n, unit, decimals) do
    float_text(Float.round(n, decimals), decimals) <> " " <> unit
  end

  defp format_elapsed(seconds) do
    seconds = max(round(seconds), 0)
    hours = div(seconds, 3600)
    minutes = div(rem(seconds, 3600), 60)
    remainder = rem(seconds, 60)

    cond do
      hours > 0 and remainder == 0 -> "#{hours}:#{pad(minutes)}"
      hours > 0 -> "#{hours}:#{pad(minutes)}:#{pad(remainder)}"
      true -> "#{minutes}:#{pad(remainder)}"
    end
  end

  defp pad(n), do: n |> Integer.to_string() |> String.pad_leading(2, "0")

  defp block_text(nil), do: "—"
  defp block_text(height), do: Integer.to_string(height)

  defp float_text(n, decimals \\ 2) do
    :erlang.float_to_binary(n * 1.0, decimals: decimals)
  end

  defp stroke(row) do
    Nerdminerrace.Race.Livery.color(row.livery)
  end
end
