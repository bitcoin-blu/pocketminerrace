defmodule Nerdminerrace.Miners.Catalog do
  @moduledoc """
  SHA-256 miners that can mine Bitcoin and Bitcoin-Blu.

  Hashrate figures are published stock ranges, in hashes per second.
  `software` is the stratum agent prefix the pool records.

  Port 7902 is for NerdMiner and other pocket miners, around tens of KH/s.
  It starts at difficulty 0.001 and will not go below 0.0001.
  Port 7002 is for USB miners and other ASICs from about 1 MH/s upward.
  It starts at difficulty 1024 and will not go below 1.
  """

  @miners [
    %{
      id: "nerdminer-v2",
      name: "NerdMiner V2",
      software: "NerdMinerV2",
      hashrate_min: 15_000,
      hashrate_max: 430_000,
      portrait: :screen,
      accent: "#b8612d"
    },
    %{
      id: "usb-lottery-miner",
      name: "USB Lottery Miner",
      software: "NerdMinerV2",
      hashrate_min: 15_000,
      hashrate_max: 430_000,
      portrait: :screen,
      accent: "#c4922a"
    },
    %{
      id: "nmminer",
      name: "NMMiner",
      software: "NMMiner",
      hashrate_min: 50_000,
      hashrate_max: 1_000_000,
      portrait: :screen,
      accent: "#1e4f86"
    },
    %{
      id: "nerdnos",
      name: "NerdNOS",
      software: "NerdNOS",
      hashrate_min: 150_000_000_000,
      hashrate_max: 200_000_000_000,
      portrait: :addon,
      accent: "#8c3b22"
    },
    %{
      id: "bitaxe-ultra",
      name: "Bitaxe Ultra",
      software: "bitaxe",
      hashrate_min: 400_000_000_000,
      hashrate_max: 500_000_000_000,
      portrait: :board,
      accent: "#b8612d"
    },
    %{
      id: "nerdaxe",
      name: "NerdAxe",
      software: "NerdAxe",
      hashrate_min: 430_000_000_000,
      hashrate_max: 500_000_000_000,
      portrait: :board,
      accent: "#1e4f86"
    },
    %{
      id: "lucky-miner",
      name: "Lucky Miner",
      software: "bitaxe",
      hashrate_min: 450_000_000_000,
      hashrate_max: 4_500_000_000_000,
      portrait: :slab,
      accent: "#2f6b4f"
    },
    %{
      id: "lucky-miner-lv06",
      name: "Lucky Miner LV06",
      software: "bitaxe",
      hashrate_min: 450_000_000_000,
      hashrate_max: 550_000_000_000,
      portrait: :slab,
      accent: "#b4232a"
    },
    %{
      id: "bitaxe-supra",
      name: "Bitaxe Supra",
      software: "bitaxe",
      hashrate_min: 625_000_000_000,
      hashrate_max: 775_000_000_000,
      portrait: :board,
      accent: "#1b2430"
    },
    %{
      id: "lucky-miner-lv07",
      name: "Lucky Miner LV07",
      software: "bitaxe",
      hashrate_min: 900_000_000_000,
      hashrate_max: 1_100_000_000_000,
      portrait: :slab,
      accent: "#1e4f86"
    },
    %{
      id: "bitaxe-gamma",
      name: "Bitaxe Gamma",
      software: "bitaxe",
      hashrate_min: 1_000_000_000_000,
      hashrate_max: 1_600_000_000_000,
      portrait: :board,
      accent: "#6d3fa0"
    },
    %{
      id: "nerdaxe-gamma",
      name: "NerdAxe Gamma",
      software: "NMAxeGamma",
      hashrate_min: 1_000_000_000_000,
      hashrate_max: 1_600_000_000_000,
      portrait: :board,
      accent: "#0f6e6e"
    },
    %{
      id: "bitaxe-gt",
      name: "Bitaxe GT",
      software: "bitaxe",
      hashrate_min: 2_000_000_000_000,
      hashrate_max: 2_150_000_000_000,
      portrait: :dual,
      accent: "#b8612d"
    },
    %{
      id: "futurebit-apollo",
      name: "FutureBit Apollo",
      software: "bfgminer",
      hashrate_min: 2_000_000_000_000,
      hashrate_max: 9_000_000_000_000,
      portrait: :home,
      accent: "#1e4f86"
    },
    %{
      id: "nerdqaxe-plus",
      name: "NerdQAxe+",
      software: "NerdQAxe+",
      hashrate_min: 2_300_000_000_000,
      hashrate_max: 2_600_000_000_000,
      portrait: :quad,
      accent: "#1e4f86"
    },
    %{
      id: "bitaxe-ultra-hex",
      name: "Bitaxe Ultra Hex",
      software: "bitaxe",
      hashrate_min: 3_000_000_000_000,
      hashrate_max: 3_300_000_000_000,
      portrait: :hex,
      accent: "#b8612d"
    },
    %{
      id: "bitaxe-supra-hex",
      name: "Bitaxe Supra Hex",
      software: "bitaxe",
      hashrate_min: 3_750_000_000_000,
      hashrate_max: 4_200_000_000_000,
      portrait: :hex,
      accent: "#1b2430"
    },
    %{
      id: "avalon-nano-3",
      name: "Avalon Nano 3",
      software: "cgminer",
      hashrate_min: 4_000_000_000_000,
      hashrate_max: 4_000_000_000_000,
      portrait: :nano,
      accent: "#b8612d"
    },
    %{
      id: "lucky-miner-lv08",
      name: "Lucky Miner LV08",
      software: "bitaxe",
      hashrate_min: 4_200_000_000_000,
      hashrate_max: 4_500_000_000_000,
      portrait: :slab,
      accent: "#1b2430"
    },
    %{
      id: "nerdqaxe-plus-plus",
      name: "NerdQAxe++",
      software: "NerdQAxe++",
      hashrate_min: 4_500_000_000_000,
      hashrate_max: 6_500_000_000_000,
      portrait: :quad,
      accent: "#8c3b22"
    },
    %{
      id: "avalon-nano-3s",
      name: "Avalon Nano 3S",
      software: "cgminer",
      hashrate_min: 6_000_000_000_000,
      hashrate_max: 6_000_000_000_000,
      portrait: :nano,
      accent: "#1e4f86"
    },
    %{
      id: "nerdoctaxe",
      name: "NerdOctaxe",
      software: "NerdOCTAXE",
      hashrate_min: 8_600_000_000_000,
      hashrate_max: 10_000_000_000_000,
      portrait: :octo,
      accent: "#0f6e6e"
    },
    %{
      id: "avalon-mini-3",
      name: "Avalon Mini 3",
      software: "cgminer",
      hashrate_min: 37_500_000_000_000,
      hashrate_max: 37_500_000_000_000,
      portrait: :home,
      accent: "#b4232a"
    },
    %{
      id: "avalon-q",
      name: "Avalon Q",
      software: "cgminer",
      hashrate_min: 90_000_000_000_000,
      hashrate_max: 90_000_000_000_000,
      portrait: :home,
      accent: "#1b2430"
    }
  ]

  @pocket_port %{port: 7902, starting_difficulty: 0.001, minimum_difficulty: 0.0001}
  @asic_port %{port: 7002, starting_difficulty: 1024, minimum_difficulty: 1}
  # 1 MH/s. A miner whose range starts below this is still in the pocket band.
  @asic_hashrate 1_000_000

  def list, do: @miners

  def stratum_port(%{hashrate_min: min}) when is_number(min) and min < @asic_hashrate do
    @pocket_port
  end

  def stratum_port(_miner), do: @asic_port
end
