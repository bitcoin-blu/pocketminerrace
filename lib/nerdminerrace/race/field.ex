defmodule Nerdminerrace.Race.Field do
  @moduledoc false

  @series_name "Pocket Miner Serie"
  @series "Pocket Miner Serie A"
  @pool "BBLU"

  @addresses [
    "bb1qmj6wjaeyz2sfv7vv754p83ld7ht6px7rjle9cc",
    "bb1qkn2xhw27ttl5dnds3snhutal8cpuwd33t5p4jk",
    "bb1q786w50wtsa0psu5s0wtpvzgl0pv5cwgk40e5ff",
    "bb1qsuwtmggnw686krtq74gcew267073s2d02t882m",
    "bb1q8lfrpz34newynlv5qmgdju7sclpnr72fyneq3f",
    "bb1q423sn34qhutplef8mktzm6cqxt4075skkvp3zz",
    "bb1qqzlxmq8tqw7n45r07h32xh8lnht25tu3nfqmn0",
    "bb1qhsrf8dtayu7azpallksarax25fmm30fmz2arpw",
    "bb1qerkf2g5j2jdjpfuq2xke3d5ytqhvax4hg9efs2",
    "bb1qx0dapv84e07kv074v66kjrn53ld2c9fe5d8any",
    "bb1qgcafxuqvmacp9ahdv259n5uf8wql8eps8p4jcx",
    "bb1qpjnm5x004favxyp22x7pqqwd4y8pyruxf4utgt",
    "bb1q6qhjykutuqkjgj39waxgju8gxj9w48hvyhs0am",
    "bb1qz5ejze7nfw739qhqer5np5wrm4x5eczl8p5470",
    "bb1qqjc9r20hvsljzr23fwxfdkepped2pr7jp4pthx",
    "bb1qfzpadmtrypyknafxsrakalwk0sxt8mnh0dgev0",
    "bb1q3t0gpr5nsma44fzfd2muaja0uk3swhpjzgxmu5",
    "bb1qj3fqq0gct2cqe8s806qvausuv0nrt2qekttufh",
    "bb1qye5zt7l8uzgnk2v4ccx3wr3qq5e3nulzlxwjtf"
  ]

  @default_purse [
    {1, 2.5},
    {2, 1.8},
    {3, 1.5},
    {4, 1.2},
    {5, 1.0},
    {6, 0.8},
    {7, 0.6},
    {8, 0.4},
    {9, 0.2},
    {10, 0.1}
  ]

  def series_name, do: @series_name
  def series, do: @series
  def pool, do: @pool
  def addresses, do: @addresses
  def count, do: length(@addresses)
  def default_purse, do: @default_purse
  def season_blocks, do: 2016

  def member?(address), do: address in @addresses

  def short_name(address) when is_binary(address) do
    String.slice(address, -5, 5)
  end
end
