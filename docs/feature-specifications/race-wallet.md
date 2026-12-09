# Race wallet

The race wallet holds the BBLU that pays the finishers of a race. The public pages do not show this wallet. Both views below are admin sections. The mainnet pool `main-blu` fills this wallet: each block that pool finds pays 37% of its reward here, as set in the [race mining pool](race-mining-pool.md). The testnet pool pays 5% to a different address and does not fill this wallet.

The web app is `http://pocketminerrace.bitcoin-blu.org`. `bitcoinblu-cli` reads the open wallet `bb1qv30kwjq9km56ye44hh3lcnr0nvemz3thhjcmnv` for the balance and sends the payout.

## Balance

The admin section shows the balance of the race BBLU wallet. The figure is the open wallet's current balance in BBLU, read through `bitcoinblu-cli`.

## Payouts

A separate admin section sets how much BBLU each finishing place receives. The amounts are editable. The saved amounts are what the next finished race pays.

The admin page has one switch for payout and red-flag signaling. It starts on. A press turns both off. The next press turns both on. The choice is kept.

When the switch is off, a finished race sends nothing and shows no red flag. The winners list still records the winning miner and team when a car drove at least 1 km. A race where every car drove less has no winner. Places 1 to 10 still collect their place points.

When the switch is on, a block that would end the race compares the balance with the sum of the amounts that would be sent. If the balance is less than that sum, the race is held under the [red flag](safety-car.md). Nothing is sent and no season points are awarded. The flag resets when a new block is mining, as that page describes. When the balance covers the sum before that, the race finishes and the payout proceeds.

When the balance covers that sum, the order is the final order of that race: rank 1 has driven the greatest distance, as on the [current race](current-race.md) page. Each paid place is paid by `bitcoinblu-cli` from the open wallet to that miner's source address. A miner who drove less than 1 km is not paid. That distance is the meters driven in the race, and 1 km is 1,000 meters. The wallet comparison counts only amounts for miners who drove at least 1 km. The paid finishes list shows each payment's distance in kilometres. A finish from before that distance was stored shows an em dash. Places 1 to 10 still collect the place points shown on the [current race](current-race.md) summary, including a miner who was not paid. Places after 10 collect none. Those race points are summed for the season, and a finished season is stored.

The starting amounts are class A of every series:

| Place | BBLU |
|---|---|
| 1st | 2.5 |
| 2nd | 1.8 |
| 3rd | 1.5 |
| 4th | 1.2 |
| 5th | 1 |
| 6th | 0.8 |
| 7th | 0.6 |
| 8th | 0.4 |
| 9th | 0.2 |
| 10th | 0.1 |

Places after 10th are not in the starting schedule. A place with no configured amount is not paid. The [winners list](winners-list.md) still records the winning miner and team for the race.

Class A pays these amounts in every series. Class B pays one tenth. Each further class pays one tenth of the class before it. Pocket Miner Serie, Mini Miner Serie, and AXE Serie share that scale. The points for places 1 to 10 stay 25, 18, 15, 12, 10, 8, 6, 4, 2, and 1 in every class. See [series and class management](series-and-classes.md).
