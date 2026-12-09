# Current race

The current race page shows the race that is open now: the block the series is mining. The series name and the glass pull-down menu are the shared chrome in the [general requirements](general-non-functional-requirements.md).

## Current block

The page states which race is current by showing the block being mined as the header inside the timing tower: `Block` followed by the block number. That line is centered. Directly under it, a second centered line reads `Minute` followed by the number of whole minutes since this race started. The minute is 0 at the start. It increases by one when race time reaches 60 seconds, and again every 60 seconds after that. A yellow flag does not reset it. That block number comes from `bitcoinblu-cli`. A block mined in at least 1 minute ends this race, and the next block is a new race, unless a [red flag](safety-car.md) is holding the finish. A block mined in less than 1 minute does not end it. That case is the [safety car](safety-car.md).

The season is one difficulty-adjustment period, 2016 blocks, as on Bitcoin. The period changes when the block number crosses a multiple of 2016.

## Order

Cars are ranked by the distance they have driven in this race. The table is recalculated every second.

- Time is the number of seconds since this race started. Time starts again at 0 only when a new race starts. A yellow flag does not reset it.
- Speed, in meters per second, is the sum of the leading-zero-bit values of that miner's open shares, at most ten. Those are the highest-difficulty shares kept for the block being mined. Fewer than ten values sums the values that exist. None means speed 0, and that miner stands still. A new race deletes that miner's open shares, so the table is empty and speed is 0 until a new share arrives. When the race minute increases, the oldest of those shares is deleted, even when that share is the best one. That leaves a slot for a new share. A miner who stops submitting shares loses one share each minute and stands still once ten minutes have passed. A new block replaces the set with the shares of that block. During a yellow flag, the [safety car](safety-car.md) speed replaces this.
- Each second adds one slice. The slice is the speed in force that second, in meters. Total distance is the sum of the slices.

The greatest distance is rank 1. A tie keeps the previous order between those miners.

The delay behind the leader is the time that car still needs, at its current speed, to reach the leader's distance: (leader distance − this distance) / this speed, in seconds. Rank 1 has no delay. A car with speed 0 has no delay figure.

## Miner table, left

The left side is a glassy section, the same smoked navy glass as the [general requirements](general-non-functional-requirements.md). It stays on the left. At rest it is a little wider than its four columns, so the tower keeps the same width when a figure needs more space. It does not grow to fill the page. Inside it, the centered block line and the centered minute line sit above the table. The table is a timing tower in the style of a Formula 1 television graphic: the current order of the cars, updated every second as the distances change.

The table has one row per miner in this class. A class has at most 22 miners, so the ranks run from 1 through the size of the field. A shorter field has fewer rows. The columns are:

| Column | Content |
|---|---|
| 1 | Current rank |
| 2 | The team image, 20 × 20 pixels. Until a team image is saved, a 20 × 20 pixel drawing of the BBLU logo. Until a team name is saved, the name is BBLU |
| 3 | Miner name. Until it is edited, the last 5 characters of the source address |
| 4 | Delay to the miner on rank 1 |

Rank 1 leaves the delay cell empty. Every other row shows its delay behind that miner. Clicking a row still selects that miner for the summary on the right, and the mark follows the miner when the order changes.

When a new minute starts, and this race has already been running for at least one minute, the tower eases open on the left by one column. The block line, the minute line, and the four standing columns shift right with that column, so the tower moves right. The column stays for 5 seconds, then eases shut and the tower moves back.

The column shows the change in rank over the minute that just finished. The comparison is the car's rank at the previous minute against its rank at the new minute. Those figures stay fixed for the 5 seconds. A gain is a greenish triangle pointing up and the number of ranks gained. A loss is a reddish triangle pointing down and the number of ranks lost. A car whose rank did not change shows nothing in that cell.

## Miner summary, right

The right side is empty until a miner is chosen. Clicking a row selects that miner and shows the summary. The summary panel is only as wide and only as tall as those lines and the team and car images. It does not stretch. One miner is selected at a time. Clicking another row replaces the summary. The selected row stays marked in the table so the summary and the row refer to the same miner.

The difficulty adjustment period of the BBLU network is the season. After each finished race, places 1 to 10 collect points: 25, 18, 15, 12, 10, 8, 6, 4, 2, and 1. Places after 10 collect 0. The points do not depend on the BBLU paid. The summary shows the sum of those points for races whose finish block is in the current period. When the block number crosses a multiple of 2016, that season's table is stored and the next season starts again at 0.

The summary has four lines:

1. Current rank in this race, the miner name, and the season points.
2. `Hashrate ` followed by that miner's hashrate. When none is recorded, the line is `Hashrate —`.
3. Center left: the 20 × 20 team image and the team name. Center right: the car image from [miner config](miner-config.md). Until a team image is saved, that place shows the default BBLU pixel logo and the name BBLU. Until a car is saved, it shows the soft grayscale car.
4. `Software: ` followed by the mining software recorded for that miner. When none is recorded, the line is `Software: —`.
