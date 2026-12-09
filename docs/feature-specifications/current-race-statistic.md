# Current race statistic

The current race statistic page shows how the field is moving in the open race. It uses the shared pull-down from the [general requirements](general-non-functional-requirements.md).

## Line chart

The page shows one line chart. Every miner in this series is a line. Each line is that car's distance, the sum of its one-second slices.

- One series per car, one line for each source miner in the [simulator](simulator.md).
- A line uses the car's colours so a car can be picked out on the chart.
- As the race updates, the lines extend. They are not a history of earlier races.

The chart card fills the space under the pull-down and stops at the screen. The focus control, both scales, the diagram, and the legend stay inside the viewport on a notebook and on a phone. This page does not scroll.

### Focus

A control above the chart sets the window. The latest sample stays on the right. When the race is shorter than the window, the lines sit on the right and the rest of the window stays empty.

| Focus | Window | Selected when the page opens |
|---|---|---|
| Last 5 seconds | The latest 5 seconds | |
| Last minute | The latest 60 seconds | yes |
| Last hour | The latest 60 minutes | |
| All | From the block where this race started to the block being mined now | |

### Scale

Both axes are painted: a line, tick marks, and numbers.

- The horizontal axis is time. Last 5 seconds is labelled in seconds back from now, `5s` through `0`. Last minute is labelled in seconds back from now, `60s` through `0`. Last hour is labelled in minutes back from now, `60m` through `0`. All is labelled as elapsed time from the start of the race. On All, the left end also shows the block where the race started and the right end shows the block being mined now. When the race is still on its first block, both numbers are that block.
- The vertical axis is distance, in metres or kilometres. Its range is the distance in the selected window. The ticks sit just outside the lowest and highest distance in that window, so a short window opens the gaps between the cars.

A legend lists each miner next to the colour of that line. Selecting a miner in the legend highlights that car's line.

## Yellow flag

Each yellow flag from the [safety car](safety-car.md) is a 10-second stretch on this chart. Those seconds are marked in yellow across the full height of the plot, and the lines through that stretch show the cars closing up. The order of the cars does not change in that stretch. The mark stays for the rest of the race. It is drawn when that stretch falls inside the selected focus.
