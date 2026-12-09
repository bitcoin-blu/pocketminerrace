# Race mining pool

This feature is a setting of the pool engine, miningcore-blu. It is not a change to the place amounts. Those stay as written on the [race wallet](race-wallet.md) page. The mainnet split is how a found block on `main-blu` fills that wallet.

Both live pools stay on the SOLO scheme. The miner who finds the block is still the only miner paid from that block. The two pools do not share a percentage or an address.

## Mainnet `main-blu`

Pool id `BBLU`. When this pool finds a block, the block reward is split:

| Share | Percent | Paid to |
|---|---:|---|
| Miner | 63% | The miner who found the block |
| Race | 37% | `bb1qv30kwjq9km56ye44hh3lcnr0nvemz3thhjcmnv` |

The 37% is the money the race pays to its finishers. How those finishers are paid is the [race wallet](race-wallet.md). That address is the mainnet race wallet, the same wallet `bitcoinblu-cli` pays race winners from.

Miners and the web app for this pool use `pocketminerrace.bitcoin-blu.org`.

- A miner connects to `stratum+tcp://pocketminerrace.bitcoin-blu.org:<port>`. The port comes from this pool.
- The web app is `http://pocketminerrace.bitcoin-blu.org`.

The pool page shows this share as Fee, from `poolFeePercent`. For `BBLU` that fee reads 37.

## Testnet

Pool id `BBLU-TEST`. When this pool finds a block, 5% of the block reward is paid to `tt1ql8yezlnu5uvqglnuq5pkyxwxamy7j8alcqnfss`. The miner who found the block receives the remaining 95%.

The pool page fee for `BBLU-TEST` reads 5. This percentage does not fill the mainnet race wallet.

## Configurable

The miner share, the race share, and the race wallet address are settings of each pool. They are not fixed in the pool program.

- The two shares are percentages of the block reward.
- They add up to 100.
- On `main-blu` the values are 63 for the finder and 37 for the race wallet.
- On `BBLU-TEST` the race share is 5, so the finder receives 95.
- A percentage is a number of percent. 37 means 37%, and 5 means 5%. Neither means 0.37 or 0.05.

The recipient address is an address on that pool's network. It is not the pool's own address. If it were the pool's own address, that share would stay in the pool wallet and would not be sent.

A change applies to blocks found after the pool has loaded the new setting. A block that was already credited keeps the split it was paid with.

## Where it is set

The setting is the pool's `rewardRecipients` list in the miningcore-blu configuration. It is not in this repository. The sample in `miningcore-blu` is `examples/butcoin_blu_testnet_pool.json`.

Each pool has its own list. SOLO pays the finder what remains.

`BBLU`, mainnet `main-blu`:

```json
"rewardRecipients": [
    {
        "address": "bb1qv30kwjq9km56ye44hh3lcnr0nvemz3thhjcmnv",
        "percentage": 37
    }
]
```

`BBLU-TEST`:

```json
"rewardRecipients": [
    {
        "address": "tt1ql8yezlnu5uvqglnuq5pkyxwxamy7j8alcqnfss",
        "percentage": 5
    }
]
```
