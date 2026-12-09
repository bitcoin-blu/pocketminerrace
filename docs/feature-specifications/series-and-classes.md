# Series and class management

A series is a kind of miner. A class is a division inside that series. The public name is the series name plus the class letter, such as **Pocket Miner Serie A**. That name is the line under the icon menu, described in the [general requirements](general-non-functional-requirements.md).

The admin page for this is `/admin/series`, behind the same admin login as the [race wallet](race-wallet.md).

## Series

Three series are created with the app:

| Series | Allowed software | Hashrate |
|---|---|---|
| Pocket Miner Serie | `(?i)nerdminer` | 0 to 5 MH/s |
| Mini Miner Serie | `(?i)mini` | 5 MH/s to 200 GH/s |
| AXE Serie | bitaxe or axeos | 100 GH/s to 20 TH/s |

The software cell is a regular expression matched against the miner software name. The AXE series starts as one pattern, `(?i)bitaxe|axeos`. The hashrate cell is an inclusive range, stored in hashes per second. The admin can change the name, the pattern, and both ends of the range. The three series stay; the page does not add or remove one.

A miner enters the first series whose pattern matches the software and whose range contains the hashrate. A source miner with no software reading and no hashrate yet stays in Pocket Miner Serie, so the field is not empty before the first reading. A reading that matches none of the series leaves that miner out.

## Classes

Each series is split into classes A, B, C, and so on.

- A class holds at most 22 miners.
- A class holds at least 6 miners.
- When the whole series has fewer than 6 miners, they all stay in class A.
- When a further class would otherwise hold fewer than 6, miners move out of the previous class until that class has 6. 23 miners become 17 in class A and 6 in class B. 28 miners become 22 and 6. 45 miners become 22, 17, and 6.

The split is by season points, highest first. A tie follows the miner name, then the address. The points used are the previous season's points in that series. In the first season every miner has 0, so the order is the name. Points earned during the open season do not move a miner into another class. The next season seats them again from the season that just finished.

The highest points in the series go to class A. The next slice goes to class B, and so on.

## Points and payout

Every class uses the same place points: 25, 18, 15, 12, 10, 8, 6, 4, 2, and 1 for places 1 to 10. A later place scores 0. The score does not change with the class or the series.

The BBLU amounts are the amounts on the [race wallet](race-wallet.md). Class A of every series pays those amounts. Class B pays one tenth. Class C pays one tenth of class B, and each further class pays one tenth of the class before it. Pocket Miner Serie, Mini Miner Serie, and AXE Serie use that same scale for the same class.

Each class is its own race. The [landing page](landing-page.md) shows one control for each class that has miners.
