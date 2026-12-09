defmodule Nerdminerrace.Miningcore.Report do
  @moduledoc false

  alias Nerdminerrace.Format
  alias Nerdminerrace.Miningcore.Client
  alias Nerdminerrace.Race.Field

  def empty do
    %{shares: nil, hashrate: nil, blocks: [], payout: "—"}
  end

  def for_miner(address) when is_binary(address) do
    pool = Field.pool()
    stats = stats(pool, address)
    {share_count, mined} = database(pool, address)

    %{
      shares: share_count || number(stats["pendingShares"]),
      hashrate: hashrate(stats),
      blocks: mined || api_blocks(pool, address),
      payout: payout(stats)
    }
  end

  def payout(stats) when stats == %{}, do: "—"

  def payout(stats) when is_map(stats) do
    pending = numeric(stats["pendingBalance"])
    paid = numeric(stats["totalPaid"])

    cond do
      pending > 0 and paid > 0 ->
        "Pending #{Format.amount(pending)} · paid #{Format.amount(paid)}"

      pending > 0 ->
        "Pending #{Format.amount(pending)}"

      paid > 0 ->
        "Paid #{Format.amount(paid)}"

      true ->
        "None"
    end
  end

  defp stats(pool, address) do
    case Client.get_miner(pool, address) do
      {:ok, stats} when is_map(stats) -> stats
      _ -> %{}
    end
  end

  defp hashrate(%{"performance" => %{"workers" => workers}}) when is_map(workers) do
    workers
    |> Map.values()
    |> Enum.map(fn worker -> numeric(worker["hashrate"] || worker["hashRate"]) end)
    |> Enum.sum()
    |> case do
      n when n > 0 -> n
      _ -> nil
    end
  end

  defp hashrate(_stats), do: nil

  defp api_blocks(pool, address) do
    case Client.get_blocks(pool, page_size: 100) do
      {:ok, rows} when is_list(rows) ->
        rows
        |> Enum.filter(&confirmed_for?(&1, address))
        |> Enum.map(fn block ->
          %{
            height: block["blockHeight"],
            status: block["status"],
            reward: block["reward"],
            created: block["created"]
          }
        end)

      _ ->
        []
    end
  end

  defp confirmed_for?(%{"miner" => miner, "status" => status}, address) do
    miner == address and status in ["confirmed", "Confirmed"]
  end

  defp confirmed_for?(_block, _address), do: false

  defp database(pool, address) do
    with url when is_binary(url) and url != "" <-
           Application.get_env(:nerdminerrace, :miningcore_database_url),
         {:ok, conn} <- Postgrex.start_link(postgrex_opts(url)) do
      try do
        {share_count(conn, pool, address), mined_blocks(conn, pool, address)}
      after
        GenServer.stop(conn)
      end
    else
      _ -> {nil, nil}
    end
  end

  defp share_count(conn, pool, address) do
    case Postgrex.query(
           conn,
           "SELECT count(*) FROM shares WHERE poolid = $1 AND miner = $2",
           [pool, address],
           timeout: 4_000
         ) do
      {:ok, %{rows: [[count]]}} when is_integer(count) -> count
      _ -> nil
    end
  end

  defp mined_blocks(conn, pool, address) do
    query = """
    SELECT blockheight, status, reward, created
    FROM blocks
    WHERE poolid = $1 AND miner = $2 AND status = 'confirmed'
    ORDER BY blockheight DESC
    LIMIT 30
    """

    case Postgrex.query(conn, query, [pool, address], timeout: 4_000) do
      {:ok, %{rows: rows}} -> Enum.map(rows, &block_row/1)
      _ -> nil
    end
  end

  defp block_row([height, status, reward, created]) do
    %{
      height: height,
      status: to_string(status),
      reward: to_amount(reward),
      created: to_time(created)
    }
  end

  defp number(n) when is_integer(n), do: n
  defp number(n) when is_float(n), do: n
  defp number(_), do: nil

  defp numeric(n) when is_integer(n), do: n * 1.0
  defp numeric(n) when is_float(n), do: n

  defp numeric(n) when is_binary(n) do
    case Float.parse(n) do
      {value, _} -> value
      _ -> 0.0
    end
  end

  defp numeric(%Decimal{} = value), do: Decimal.to_float(value)
  defp numeric(_), do: 0.0

  defp to_amount(%Decimal{} = value), do: Decimal.to_float(value)
  defp to_amount(n) when is_integer(n), do: n * 1.0
  defp to_amount(n) when is_float(n), do: n
  defp to_amount(_), do: nil

  defp to_time(%DateTime{} = time), do: time
  defp to_time(%NaiveDateTime{} = time), do: DateTime.from_naive!(time, "Etc/UTC")
  defp to_time(time), do: time

  defp postgrex_opts(url) do
    uri = URI.parse(url)
    [username, password] = String.split(uri.userinfo || ":", ":", parts: 2)

    [
      hostname: uri.host,
      port: uri.port || 5432,
      username: URI.decode(username),
      password: URI.decode(password),
      database: String.trim_leading(uri.path || "/miningcore2", "/"),
      ssl: false
    ]
  end
end
