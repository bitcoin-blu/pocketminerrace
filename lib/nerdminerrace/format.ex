defmodule Nerdminerrace.Format do
  @moduledoc false

  def mask_name(nil), do: "—"
  def mask_name(""), do: "—"

  def mask_name(name) when is_binary(name) do
    if String.length(name) <= 8 do
      name
    else
      String.slice(name, 0, 5) <> "…" <> String.slice(name, -3, 3)
    end
  end

  def hashrate(nil), do: "—"
  def hashrate(n) when is_integer(n), do: hashrate(n * 1.0)

  def hashrate(n) when is_float(n) and n < 0, do: "—"

  def hashrate(n) when is_float(n) do
    {value, unit} =
      cond do
        n >= 1.0e15 -> {n / 1.0e15, "PH/s"}
        n >= 1.0e12 -> {n / 1.0e12, "TH/s"}
        n >= 1.0e9 -> {n / 1.0e9, "GH/s"}
        n >= 1.0e6 -> {n / 1.0e6, "MH/s"}
        n >= 1.0e3 -> {n / 1.0e3, "KH/s"}
        true -> {n, "H/s"}
      end

    :erlang.float_to_binary(value, decimals: 2) <> " " <> unit
  end

  def number(nil), do: "—"
  def number(n) when is_integer(n), do: Integer.to_string(n)

  def number(n) when is_float(n) do
    if n == trunc(n) * 1.0 do
      Integer.to_string(trunc(n))
    else
      n
      |> :erlang.float_to_binary(decimals: 4)
      |> String.trim_trailing("0")
      |> String.trim_trailing(".")
    end
  end

  def kilometers(nil), do: "—"

  def kilometers(meters) when is_number(meters) do
    km = meters / 1_000
    :erlang.float_to_binary(km * 1.0, decimals: 3) <> " km"
  end

  def amount(nil), do: "—"
  def amount(n) when is_integer(n), do: amount(n * 1.0)

  def amount(n) when is_float(n) do
    n
    |> :erlang.float_to_binary(decimals: 8)
    |> String.trim_trailing("0")
    |> String.trim_trailing(".")
  end

  @doc """
  Leading zero bits in a 256-bit hash. A larger number is a smaller hash.
  """
  def leading_zero_bits(hash) when is_binary(hash) do
    case hash |> String.trim() |> String.replace_prefix("0x", "") |> Integer.parse(16) do
      {hash_int, ""} when hash_int > 0 ->
        width = hash_int |> Integer.to_string(2) |> byte_size()
        256 - width

      _ ->
        nil
    end
  end

  def leading_zero_bits(_), do: nil

  @doc """
  Sum of leading zero bits for each miner's best open-block shares, at most ten.
  """
  def leading_zero_bit_sums(shares) when is_list(shares) do
    shares
    |> Enum.filter(& &1.open)
    |> Enum.group_by(& &1.miner)
    |> Map.new(fn {miner, rows} ->
      sum =
        rows
        |> Enum.map(&leading_zero_bits(&1.hash))
        |> Enum.reject(&is_nil/1)
        |> Enum.sort(:desc)
        |> Enum.take(10)
        |> Enum.sum()

      {miner, if(sum == 0, do: nil, else: sum)}
    end)
  end

  @doc """
  Distinct mining software names for each miner's open-block shares.
  """
  def miner_software(shares) when is_list(shares) do
    shares
    |> Enum.filter(& &1.open)
    |> Enum.group_by(& &1.miner)
    |> Map.new(fn {miner, rows} ->
      labels =
        rows
        |> Enum.map(& &1.user_agent)
        |> Enum.reject(&(&1 in [nil, ""]))
        |> Enum.uniq()
        |> Enum.sort()

      {miner, Enum.join(labels, ", ")}
    end)
  end

  def time(nil), do: "—"

  def time(%DateTime{} = dt) do
    Calendar.strftime(dt, "%Y-%m-%d %H:%M:%S UTC")
  end

  def time(iso) when is_binary(iso) do
    case DateTime.from_iso8601(iso) do
      {:ok, dt, _} -> time(dt)
      _ -> iso
    end
  end

  def stratum_endpoints(pool) when is_map(pool) do
    host = Application.get_env(:nerdminerrace, :pool_public_host)

    (pool["ports"] || %{})
    |> Enum.map(fn {port, meta} ->
      meta = meta || %{}

      %{
        port: port,
        url: "stratum+tcp://#{host}:#{port}",
        difficulty: meta["difficulty"],
        name: meta["name"]
      }
    end)
    |> Enum.sort_by(& &1.port)
  end
end
