# Simulator

The simulator fills the series from the source addresses below, one nerd miner per address. It uses the shared top bar from the [general requirements](general-non-functional-requirements.md).

## Switch

The simulation is off until an admin turns it on. The admin page has one simulation button. A press turns it on. The next press turns it off. The choice is kept.

While it is off, the field uses only the source pages below. A miner with no leading-zero-bit values stands still. Nothing is invented.

While it is on, each second every source miner is given leading-zero-bit values so the car moves. The values differ by miner and by second. They stay inside the race. They are not written to the pool share log, and balance data is still ignored. The summary shows a simulated hashrate and the software name NerdMiner. Turning the simulation off returns the next second to the source pages. Distance already driven stays.

## Sources

Each source is a public miner page on pool `BBLU`:

`http://pocketminerrace.bitcoin-blu.org/pools/BBLU/miners/<address>`

The field order is this list. The first address is miner 1. The numbers below match the order they were given.

| # | Address |
|---|---|
| 1 | `bb1qmj6wjaeyz2sfv7vv754p83ld7ht6px7rjle9cc` |
| 2 | `bb1qkn2xhw27ttl5dnds3snhutal8cpuwd33t5p4jk` |
| 3 | `bb1q786w50wtsa0psu5s0wtpvzgl0pv5cwgk40e5ff` |
| 4 | `bb1qsuwtmggnw686krtq74gcew267073s2d02t882m` |
| 5 | `bb1q8lfrpz34newynlv5qmgdju7sclpnr72fyneq3f` |
| 6 | `bb1q423sn34qhutplef8mktzm6cqxt4075skkvp3zz` |
| 7 | `bb1qqzlxmq8tqw7n45r07h32xh8lnht25tu3nfqmn0` |
| 8 | `bb1qhsrf8dtayu7azpallksarax25fmm30fmz2arpw` |
| 9 | `bb1qerkf2g5j2jdjpfuq2xke3d5ytqhvax4hg9efs2` |
| 10 | `bb1qx0dapv84e07kv074v66kjrn53ld2c9fe5d8any` |
| 11 | `bb1qgcafxuqvmacp9ahdv259n5uf8wql8eps8p4jcx` |
| 12 | `bb1qpjnm5x004favxyp22x7pqqwd4y8pyruxf4utgt` |
| 13 | `bb1q6qhjykutuqkjgj39waxgju8gxj9w48hvyhs0am` |
| 14 | `bb1qz5ejze7nfw739qhqer5np5wrm4x5eczl8p5470` |
| 15 | `bb1qqjc9r20hvsljzr23fwxfdkepped2pr7jp4pthx` |
| 16 | `bb1qfzpadmtrypyknafxsrakalwk0sxt8mnh0dgev0` |
| 17 | `bb1q3t0gpr5nsma44fzfd2muaja0uk3swhpjzgxmu5` |
| 18 | `bb1qj3fqq0gct2cqe8s806qvausuv0nrt2qekttufh` |
| 19 | `bb1qye5zt7l8uzgnk2v4ccx3wr3qq5e3nulzlxwjtf` |

Balance data is ignored. The simulator does not read or show wallet balance, pending balance, total paid, paid today, last payment, the payments table, or daily earnings.

From each page it reads:

- worker hashrate
- shares/s
- current-block hashes and their leading zero bits

A page with no worker and no current-block hashes leaves that miner in the field with no hashrate and no shares yet. On the reading this list was checked against, every page above was in that state.

## Field

There is one nerd miner per source address, in the order above. The address is that miner's identity. A later reading updates hashrate, shares/s, and current-block shares for that address only.

These addresses are pocket miners. This list has 19, so they are Pocket Miner Serie A. A simulated miner reports the software name NerdMiner and a hashrate inside the pocket range, so it stays in that series. When the simulated field grows past one class, the extra miners follow the class rules in [series and class management](series-and-classes.md). A miner with no leading-zero-bit values stands still while the simulation is off.

Each miner has a car and a team, so the race summary can show them.

## Shares

Each miner follows its own source page. It does not copy another address's hashes, and it does not invent shares the page does not show.

- The current-block list is the source page's list, strongest first, up to the ten the page keeps.
- Shares/s and hashrate are that page's worker values.
- When the chain moves to the next block, a miner's list follows the page: empty until that address has hashes for the new block.

Progress for the [current race statistic](current-race-statistic.md) is that miner's own current-block shares.

Invented leading-zero-bit values exist only while the admin simulation is on, and only inside the race. They are not shares on the source page.

## Where the field shows

- [Current miners](current-miners.md): the field is this list, ranked by season points.
- [Current race](current-race.md): the left table is this list. The right summary is the selected miner.
- [Current race statistic](current-race-statistic.md): one line per source miner.
- [Winners list](winners-list.md): a finished race records the winning source miner and that miner's team when that miner drove at least 1 km.
