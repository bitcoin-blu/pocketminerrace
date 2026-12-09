# nerdminerrace

Status: architecture only. No Phoenix application in this repository yet.

This repository is the public site. The first release is the Bitcoin-Blu pool website. A nerd-miner race game becomes the main part of the site later. Miningcore, Postgres, and both Bitcoin-Blu nodes stay where they are and are not part of this repository.

## Decisions

- Both pools are on the public homepage: mainnet `BBLU` and testnet `BBLU-TEST`.
- The footer matches https://www.bitcoin-blu.org: the same sentence, the same five community links, the same disclaimer, and “© 2026 Bitcoin-Blu (BBLU). All Rights Reserved.”
- The Elixir application lives in this repository, https://github.com/bitcoin-blu/nerdminerrace. It does not live inside miningcore-blu.
- The release runs beside Miningcore, Postgres, and both nodes.
- The first release includes a getting-started page. Pool statistics are a section of the site. The race game is a later replacement for the main part of the homepage, and the pool routes stay put when that happens.
- Stop `theretromike/miningcorewebui`. Phoenix is the only public website, on port 80.
- Accepted shares are copied so they can be inspected. The open block keeps the 10 highest-difficulty shares. When the next block height arrives, that set is reduced to the single best share for the closed block. A new race deletes the open shares of the miners who start it, and each minute of that race deletes the oldest open share of each of those miners. Miningcore’s HTTP API does not list shares, and the solo payout job deletes a miner’s share rows after their block is credited.
- On the share pages, a miner or worker name shows its first 5 characters and its last 3. Miner software (user agent) is shown in full. The IP address is not copied.

## Why this site exists

The site on port 80 today is `theretromike/miningcorewebui`. Its footer is “Copyright © 2025 Retro Mike Tech. All rights reserved.” and it ships Support Me and Referral Links pages. Configuring that image does not make it ours.

That container is stopped. The site in this repository is the only public website. It uses the Bitcoin-Blu footer. It does not include Support Me or Referral Links. Miningcore remains the MIT pool engine (copyright Coin Foundry). Its license notice stays with that software. The pool engine keeps running. Only the old web UI stops.

## What this site is

A public pool site, and later a nerd-miner race. The homepage shows both pools and links to getting started. Pool statistics, getting started, blocks, payments, miner pages, and share pages stay on fixed routes.

Share pages read the site’s own log. That log keeps the 10 best shares of the open block and one best share for each closed block.

Later, the homepage’s main region becomes the nerd-miner race. The race has one car per miner address per pool. A kept share moves that car forward. The distance is a function of that share’s `difficulty`, chosen when the race is built. The log keeps the difficulty, so a position can be recomputed from the shares that were kept. Pool statistics, getting started, blocks, payments, miner pages, and the share inspector remain available. Those routes are not renamed when the race arrives, so miners’ bookmarks keep working.

The first release does not draw the race. The router and layout leave room for it: a shared shell (header and footer), a homepage whose primary block can be replaced, and pool pages under `/pools`. The share log and the inspector come before any car moves. Rejected shares never reach the log, so they do not move a car.

## What changes, and what does not

| Piece | Role | This work |
|---|---|---|
| Phoenix UI | Public site on port 80 | New, in this repository. The only public website. |
| `miningcore-webui` | Previous website | Stopped. The container is not left listening on another host port. |
| Miningcore | Stratum, shares, blocks, payouts, JSON API on port 4000 | Unchanged. Not in this repository. |
| Postgres `miningcore2` | Shares, blocks, balances, payments | Unchanged. Pool pages do not query it. A later read-only role may `SELECT` new rows from `shares`. |
| Postgres `nerdminerrace` | Append-only copy of accepted shares for the race and the inspector | New database on the existing Postgres server. Created with the share slice, not with the first release. |
| `blu` | Bitcoin-Blu `main-blu`. P2P host port 8343. RPC 8342 on the Docker network. | Unchanged. |
| `blu-test` | Bitcoin-Blu `test-blu`. P2P host port 18343. RPC 18342 on the Docker network. | Unchanged. |
| Stratum | Mainnet 7002 and 7902. Testnet 7102 and 7903. | Unchanged. Miners do not use the website to mine. |

```mermaid
flowchart LR
  browser[Browser]
  miners[Miners]
  ui["Phoenix :80"]
  pool["Miningcore :4000"]
  db[(Postgres)]
  main["blu main-blu"]
  test["blu-test test-blu"]

  browser --> ui
  ui -->|"GET /api"| pool
  ui -->|"read-only SELECT shares, later"| db
  miners -->|Stratum| pool
  pool --> db
  pool --> main
  pool --> test
```

Pool pages read Miningcore’s public HTTP API. Phoenix does not open RPC to a node, does not speak Stratum, and does not run payouts. The share slice, described below, is the one reader of `miningcore2`, and it only reads `shares`.

## Runtime

One Elixir release, one Docker container, on the same machine as the pool.

- Publish host port 80 to the container’s HTTP port.
- `MININGCORE_API_BASE=http://miningcore-blu:4000`
- No host publish of Miningcore port 4000. The browser never calls Miningcore directly.
- The first release has no Ecto repo and no database of its own.
- The share slice adds one database, `nerdminerrace`, on the Postgres container that already runs `miningcore2`. No second Postgres server.
- One poller for the pool list, so the BEAM process stays small next to Miningcore and the two nodes.

The API base URL is server-side configuration. Pages do not embed the Docker hostname.

## Pages

Both pools come from `GET /api/pools`. The ids in production are `BBLU` (mainnet) and `BBLU-TEST` (testnet). Labels use `coin.name` from that response.

| Route | Data | What the visitor sees |
|---|---|---|
| `/` | `GET /api/pools` | Homepage. Both pools: coin name, network, height, difficulty, pool hashrate, miners, fee, minimum payout, stratum host and ports. A short lead-in and a link to getting started. This primary block is what the race replaces later. |
| `/getting-started` | Pool ports from `GET /api/pools` | How to connect a miner to mainnet and to testnet. |
| `/pools/:id` | `GET /api/pools/:id`, `GET /api/pools/:id/performance` | One pool, top miners, hashrate chart. |
| `/pools/:id/blocks` | `GET /api/pools/:id/blocks` | Recent blocks and status. |
| `/pools/:id/payments` | `GET /api/pools/:id/payments` | Recent payouts. |
| `/pools/:id/miners/:address` | `GET /api/pools/:id/miners/:address`, payments, performance, daily earnings | One miner’s hashrate, pending balance, paid total, and history. Links to that miner’s shares once the share slice exists. |
| `/pools/:id/shares` | Share log for that pool | Accepted shares, newest first, paged. Filter by miner address. |
| `/pools/:id/miners/:address/shares` | Share log for that miner | Every accepted share stored for that address on that pool. |

The miner address is the Stratum username. There is no account login in the first version.

Getting started tells a miner:

- The username is their Bitcoin-Blu address. The password can be any string.
- The URL is `stratum+tcp://pocketminerrace.bitcoin-blu.org:<port>`. The host is `POOL_PUBLIC_HOST`. The ports come from that pool’s `ports` map.
- Mainnet and testnet are separate endpoints. A mainnet address is not a testnet username.
- Payouts are SOLO. The minimum shown is the value from the API.

There is no Support Me page, no Referral Links page, and no admin UI. `GET /api/admin/...` is not called. `POST /api/pools/:id/miners/:address/settings` is not proxied: that endpoint trusts a client IP, and a reverse proxy would have to get that right before it is safe.

## Footer

Every page uses the bitcoin-blu.org footer.

Sentence:

> Engage with miners, developers, and users to support a durable and independent network.

Links, in this order:

- Discord, https://discord.gg/B4sT9MdgYb
- BitcoinTalk, https://bitcointalk.org/index.php?topic=5559729.0
- Telegram, https://t.me/bitcoinbluBBLU
- GitHub, https://github.com/bitcoin-blu/bitcoin-blu
- X, https://x.com/bitcoin_blu

Disclaimer:

> Bitcoin-Blu (BBLU) is an independent, community-driven cryptocurrency project created for learning and exploration. The software is operational, but using it involves risks, and participation is entirely at your own responsibility. BBLU has no connection to, and is not approved by, Bitcoin (BTC), the Bitcoin Foundation, or any related organisations. The information provided through this website and the project is not financial, legal, or investment advice. The creators, contributors, and associated parties of BBLU accept no liability for losses, damages, or legal issues that may result from mining, trading, or using the currency. Users are encouraged to perform their own due diligence and ensure compliance with the laws and regulations that apply in their location.

Copyright line:

> © 2026 Bitcoin-Blu (BBLU). All Rights Reserved.

## How data is refreshed

LiveView renders every page.

A single `Miningcore.Client` module, using Finch, performs the HTTP calls. A `Miningcore.Poller` GenServer refreshes `GET /api/pools` on an interval (start at 15 seconds) and broadcasts on `Phoenix.PubSub` topic `pools`. LiveViews subscribe. Per-page data (blocks, one miner) is fetched when the LiveView mounts, then on a slower timer (start at 30 seconds).

WebSocket notifications are not part of the first release. If they are added later, one process opens `ws://miningcore-blu:4000/notifications` and republishes events. LiveView does not open that socket itself. Polling still updates the pages if the socket drops.

Miningcore stays the source of truth for balances, blocks, and payouts. A small ETS cache may hold the last successful `/api/pools` body so a brief API failure does not blank the homepage. The stale time is shown on the page. The share log below is a copy for the race and the inspector.

## Application layout

```text
lib/nerdminerrace/
  application.ex
lib/nerdminerrace_web/
  router.ex
  components/footer.ex
  live/home_live.ex
  live/getting_started_live.ex
  live/pool_live.ex
  live/blocks_live.ex
  live/payments_live.ex
  live/miner_live.ex
  live/shares_live.ex
lib/miningcore/
  client.ex
  poller.ex
lib/shares/
  copier.ex
  share.ex
```

`Miningcore.Client` returns `{:ok, map}` or `{:error, reason}`. JSON keys stay as Miningcore sends them (`poolHashrate`, `networkStats`). Formatting (coin amounts, hashrate units, timestamps) lives in one view helper.

The first release has no Ecto repo and no migration against `miningcore2`. The share slice adds an Ecto repo for the `nerdminerrace` database only.

## Errors a visitor can see

- Unknown pool id: 404.
- Unknown miner, or Miningcore returns an empty miner: the page says this address has no shares on that pool yet.
- Miningcore unreachable: the page shows the last good pool summary and the time it was fetched. It does not show a stack trace.

## Cutover

1. Build the Phoenix image and run it on the pool Docker network without publishing port 80. From another container, `GET /` returns both pools.
2. Confirm `BBLU` and `BBLU-TEST` both render, including stratum ports, and that `/getting-started` shows those ports.
3. Stop `miningcore-webui` so host port 80 is free. Leave that container stopped.
4. Publish port 80 on the Phoenix container.
5. Load `http://pocketminerrace.bitcoin-blu.org/` in a browser. Homepage, getting started, one pool, one miner address, blocks, and payments.

Phoenix is the only public website. Stratum ports stay up through the cutover. Restarting the Phoenix site does not restart Miningcore.

## Shares

Miningcore writes every accepted share to `miningcore2.shares` and does not publish those rows on the HTTP API or on `/notifications`. A row has pool id, block height, difficulty, network difficulty, miner address, worker, user agent, source, and `created`. It has no primary key, no job id, and no share hash. The IP address is in the table and is not copied.

Both live pools pay SOLO. When a block is credited, Miningcore deletes that miner’s share rows. The site copies the shares it keeps into its own table before that delete.

Best means highest `difficulty`. A tie keeps the later share.

For each pool, the current block height holds at most 10 shares per miner. A new share joins that set when fewer than 10 are stored, or when its difficulty is higher than the lowest stored share, which is then dropped. When a share arrives at a higher block height, every older height for that pool is closed: only its single best share remains. A later share for a closed height replaces the stored share only when its difficulty is higher.

A new race deletes the open shares of the miners who start that race. Their table is empty, so speed is 0 until a later share is kept. While that race is running, every race minute deletes the oldest open share of each of those miners. The share is deleted even when its difficulty is the highest in the table. That leaves a free slot, so the next accepted share is kept even when its difficulty is lower. A miner who submits nothing has no open shares after ten minutes.

A `Shares.Copier` process polls `shares` on a short interval, ordered by `created`, using a read-only database role. It does not select `ipaddress`. The first run also reads rows still present in `miningcore2`.

The inspector shows time, pool, the masked miner, the masked worker, difficulty, network difficulty, block height, and miner software. A name longer than 8 characters is shown as its first 5 characters, an ellipsis, and its last 3. A shorter name is shown whole, because those two slices cover it. The full address stays in the database so a miner page can still be opened by the address itself. Share list pages do not print the full address. Newest shares are first.

The race reads this same log. One car per miner address per pool. Speed is the sum of the leading-zero-bit counts of that miner’s open shares, at most ten. A new race clears those shares. Each minute of the race removes the oldest one. A closed block keeps only its single best share, and that closed share does not add to speed.

Pool pages show the hashrate Miningcore publishes. The kept shares are the best of each block, so they are not a hashrate series. `minerstats` is not copied.

Shares that Miningcore rejects never reach `shares`, so they do not appear in the inspector. If the copier is stopped until after SOLO has deleted a miner’s rows, those shares are not in the log.

## Out of scope

- Drawing the race and choosing the difficulty-to-distance function. The share log and the inspector come first.
- Changing payout interval, confirmations, or `fallbackfee`.
- Accounts or email. The only database this site adds is the share log.
- Writing miner settings.
- Replacing Miningcore or the nodes.
- Editing the Retro Mike image in place.
- WebSocket events.
- HTTPS. The public name is `pocketminerrace.bitcoin-blu.org`. The site is served over HTTP.
