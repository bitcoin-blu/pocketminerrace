# Current miners

The current miners page lists everyone entered in the series. It uses the shared top bar from the [general requirements](general-non-functional-requirements.md).

## Start grid

The list is ordered by the current season points, highest first, like a championship grid: rank 1 first, then 2, and so on through the field. A tie follows the miner name. Each entry is one panel for that miner and car. Inside the panel, the rank number is aligned to the left and the season points are aligned to the right. The points are the season total from the [current race](current-race.md) summary. Under that line, the panel shows the car, the miner name, and the team.

The field is one class. A class holds at most 22 miners, as in [series and class management](series-and-classes.md). This order is the current season points inside that class, not the live order of the block being mined. The current race page is where that live order is shown. The class itself was seated from the previous season's points.

An empty class shows an empty state instead of an empty grid.
