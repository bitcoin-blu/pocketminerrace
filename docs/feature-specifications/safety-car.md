# Safety car

A race ends when a block is successfully mined on the BBLU network and that block took at least 1 minute. Payout and the red flag are one admin switch, described in the [race wallet](race-wallet.md). When that switch is on, the race wallet must also cover the payout or the finish is held. When the switch is off, the race ends with no payout and no red flag. A block mined in less than 1 minute does not end the race. Time keeps running, and the same order stays on the [current race](current-race.md) page.

## Yellow flag

Each block mined in less than 1 minute starts a yellow flag of 10 seconds.

For those 10 seconds a yellow bar is shown directly under the menu pull-down from the [general requirements](general-non-functional-requirements.md). The bar is the same width as that pull-down. It reads **yellow flag**. It is on every page. When the 10 seconds end, the bar goes away and the race continues.

A block that took 60 seconds or more ends the race, unless the [race wallet](race-wallet.md) cannot cover the payout. A further block mined in less than 1 minute during the 10 seconds starts another yellow flag.

## Red flag

The red flag exists only while payout and red-flag signaling is on. If the race wallet cannot cover the payout, the finish is held. A red bar is shown in the same place as the yellow bar, directly under the menu pull-down and the same width. It reads **red flag**. It is on every page. While it is up, nothing is sent, no season points are awarded, and the [winners list](winners-list.md) does not gain a row. The next race does not start.

The bar stays until one of two things happens. When the open wallet holds enough BBLU, the bar goes away and the payout proceeds. When a new block is mining, the red flag resets: the bar goes away, nothing is sent, no season points are awarded, the winners list does not gain a row, and that new block starts the next race.

## Speed

The rank order at the start of the yellow flag stays the order for all 10 seconds. Cars close gaps. They do not pass, and the flag does not change the order.

Distance still grows by one slice per second. The slice is the speed in force that second. Speed is meters per second.

- Rank 1 has no car ahead, so that miner runs at speed 10 for the whole 10 seconds.
- Every other miner keeps the speed from the last second before the flag until their distance reaches the miner one place ahead. From that second their speed is 10.
- Once a miner is at speed 10 they stay with the car ahead.
- A miner who has not caught the car ahead by the end of the 10 seconds never drops to 10 for that flag. A miner whose speed is already under 10 keeps that speed until they close up.

The new block resets the last ten leading-zero-bit values. After the 10 seconds, speed is the sum of the values on that new block. Until those values exist, the miner stands still. The race minute keeps counting through the flag, so the oldest open share is still deleted when a minute ends.

## Statistic

The same 10 seconds are marked on the [current race statistic](current-race-statistic.md) chart, so the bunching is visible on the lines. The mark is drawn when those seconds are inside the chart's selected focus.
