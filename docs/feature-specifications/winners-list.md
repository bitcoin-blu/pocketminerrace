# Winners list

The winners list is the record of finished races and the season. It uses the shared pull-down from the [general requirements](general-non-functional-requirements.md).

The page has two tabs: **Winners** and **Season**.

## Winners

The Winners tab is grouped by series. Inside a series, each finished race has one row. A row shows:

- the series
- the race, as the block range from the block where it started to the block that ended it
- the winning miner
- the winning team
- the distance, in kilometres

The open race is not in this list. A finished race has one row. The winner is the best-placed car who drove at least 1 km. That distance is the meters driven in the race, and 1 km is 1,000 meters. When every car drove less than 1 km, the row stays and the miner is **No winner**. The distance column then shows how far the furthest car drove. A finish recorded before distance was stored still lists its 1st place, and the distance shows an em dash. The series column is the class label, such as Pocket Miner Serie A. Places 1 to 10 are paid from the [race wallet](race-wallet.md) when the miner drove at least 1 km. Every class scores the same points. Class A pays the wallet amounts. Each following class pays one tenth of the class before it. Every series uses that same scale. The rule is in [series and class management](series-and-classes.md).

When a series has no finished races, that series shows an empty state instead of a blank table.

## Season

The Season tab shows one season at a time, one row per miner in the series (every class of that series):

- season rank
- miner name
- class letter, the class seated for that season
- season points

Rank 1 has the most points in the series. The points are the season total from the [current race](current-race.md) summary: after each race, places 1 to 10 add 25, 18, 15, 12, 10, 8, 6, 4, 2, and 1, in every class, and those race points are summed. Those points seat the classes for the next season. A season is 2016 blocks.

The open season is selected first. Its total starts at 0 when a new period begins. When a season ends, its rank and points are stored. Each stored season stays in the list. Choosing one shows that stored table, with the block range of the season above it.
