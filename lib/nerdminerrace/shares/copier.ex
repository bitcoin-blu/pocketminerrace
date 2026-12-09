defmodule Nerdminerrace.Shares.Copier do
  @moduledoc false
  use GenServer

  require Logger

  @interval :timer.seconds(2)
  @page 200

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @impl true
  def init(_opts) do
    Process.send_after(self(), :poll, 1_000)
    {:ok, %{conn: nil, cursor: nil}}
  end

  @impl true
  def handle_info(:poll, state) do
    state =
      state
      |> ensure_conn()
      |> pull()

    Process.send_after(self(), :poll, @interval)
    {:noreply, state}
  end

  defp ensure_conn(%{conn: conn} = state) when is_pid(conn) do
    if Process.alive?(conn), do: state, else: connect(state)
  end

  defp ensure_conn(state), do: connect(state)

  defp connect(state) do
    url = Application.fetch_env!(:nerdminerrace, :miningcore_database_url)

    case Postgrex.start_link(postgrex_opts(url)) do
      {:ok, conn} ->
        %{state | conn: conn}

      {:error, reason} ->
        Logger.warning("Share source connection failed: #{inspect(reason)}")
        %{state | conn: nil}
    end
  end

  defp pull(%{conn: nil} = state), do: state

  defp pull(%{conn: conn} = state) do
    cursor = state.cursor || Nerdminerrace.Shares.Log.cursor()

    state =
      if is_nil(cursor) do
        snapshot(conn)
      else
        follow(conn, cursor)
      end

    if state.conn, do: attach_block_hashes(state.conn)
    state
  end

  defp snapshot(conn) do
    case Postgrex.query(conn, "SELECT max(created) FROM shares", []) do
      {:ok, %{rows: [[nil]]}} ->
        now = DateTime.utc_now()
        Nerdminerrace.Shares.Log.put_cursor(now)
        %{conn: conn, cursor: now}

      {:ok, %{rows: [[max_at]]}} ->
        Postgrex.query(conn, "SET work_mem = '16MB'", [])

        case Postgrex.query(conn, snapshot_sql(shares_hash_expr(conn)), [max_at],
               timeout: 120_000
             ) do
          {:ok, result} ->
            rows = map_rows(result)
            Nerdminerrace.Shares.Log.replace_snapshot(rows)
            Nerdminerrace.Shares.Log.put_cursor(max_at)
            Logger.info("Kept #{length(rows)} best shares from the existing pool history")
            %{conn: conn, cursor: max_at}

          {:error, reason} ->
            Logger.warning("Share snapshot failed: #{inspect(reason)}")
            %{conn: conn, cursor: nil}
        end

      {:error, reason} ->
        Logger.warning("Share snapshot failed: #{inspect(reason)}")
        %{conn: conn, cursor: nil}
    end
  end

  defp follow(conn, cursor) do
    case Postgrex.query(conn, after_sql(shares_hash_expr(conn)), [cursor, @page]) do
      {:ok, %{rows: []}} ->
        %{conn: conn, cursor: cursor}

      {:ok, result} ->
        rows = map_rows(result)
        Enum.each(rows, &Nerdminerrace.Shares.Log.record/1)
        last = List.last(rows).observed_at
        Nerdminerrace.Shares.Log.put_cursor(last)
        %{conn: conn, cursor: last}

      {:error, reason} ->
        Logger.warning("Share copy failed: #{inspect(reason)}")
        %{conn: nil, cursor: cursor}
    end
  end

  defp shares_hash_expr(conn) do
    case Postgrex.query(
           conn,
           """
           SELECT 1
           FROM information_schema.columns
           WHERE table_schema = 'public' AND table_name = 'shares' AND column_name = 'hash'
           """,
           []
         ) do
      {:ok, %{num_rows: n}} when n > 0 -> "s.hash"
      _ -> "NULL::text"
    end
  end

  defp snapshot_sql(hash_expr) do
    """
    SELECT ranked.poolid, ranked.blockheight, ranked.difficulty, ranked.networkdifficulty,
           ranked.miner, ranked.worker, ranked.useragent, ranked.source, ranked.created,
           COALESCE(NULLIF(ranked.share_hash, ''), block.hash)
    FROM (
      SELECT s.poolid, s.blockheight, s.difficulty, s.networkdifficulty, s.miner, s.worker,
             s.useragent, s.source, s.created, #{hash_expr} AS share_hash,
             row_number() OVER (
               PARTITION BY s.poolid, s.blockheight, s.miner
               ORDER BY s.difficulty DESC, s.created DESC
             ) AS miner_rn,
             row_number() OVER (
               PARTITION BY s.poolid, s.blockheight
               ORDER BY s.difficulty DESC, s.created DESC
             ) AS block_rn,
             max(s.blockheight) OVER (PARTITION BY s.poolid) AS tip
      FROM shares s
      WHERE s.created <= $1
    ) ranked
    LEFT JOIN LATERAL (
      SELECT b.hash
      FROM blocks b
      WHERE b.poolid = ranked.poolid
        AND b.blockheight = ranked.blockheight
        AND b.miner = ranked.miner
        AND ranked.difficulty >= ranked.networkdifficulty
        AND b.hash IS NOT NULL
        AND b.hash <> ''
      ORDER BY b.created DESC
      LIMIT 1
    ) block ON true
    WHERE (ranked.blockheight < ranked.tip AND ranked.block_rn = 1)
       OR (ranked.blockheight = ranked.tip AND ranked.miner_rn <= 10)
    ORDER BY ranked.poolid, ranked.blockheight, ranked.difficulty DESC
    """
  end

  defp after_sql(hash_expr) do
    """
    SELECT s.poolid, s.blockheight, s.difficulty, s.networkdifficulty, s.miner, s.worker,
           s.useragent, s.source, s.created, COALESCE(NULLIF(#{hash_expr}, ''), block.hash)
    FROM shares s
    LEFT JOIN LATERAL (
      SELECT b.hash
      FROM blocks b
      WHERE b.poolid = s.poolid
        AND b.blockheight = s.blockheight
        AND b.miner = s.miner
        AND s.difficulty >= s.networkdifficulty
        AND b.hash IS NOT NULL
        AND b.hash <> ''
      ORDER BY b.created DESC
      LIMIT 1
    ) block ON true
    WHERE s.created > $1
    ORDER BY s.created ASC
    LIMIT $2
    """
  end

  defp attach_block_hashes(conn) do
    query = """
    SELECT poolid, blockheight, miner, hash
    FROM blocks
    WHERE hash IS NOT NULL AND hash <> ''
    """

    case Postgrex.query(conn, query, []) do
      {:ok, %{rows: rows}} ->
        Enum.each(rows, fn [pool_id, height, miner, hash] ->
          if is_binary(miner) and is_binary(hash) and is_integer(height) do
            Nerdminerrace.Shares.Log.put_block_hash(pool_id, height, miner, hash)
          end
        end)

      {:error, reason} ->
        Logger.warning("Block hash lookup failed: #{inspect(reason)}")
    end
  end

  defp map_rows(%{rows: rows}) do
    Enum.map(rows, fn [
                        pool_id,
                        height,
                        difficulty,
                        network_difficulty,
                        miner,
                        worker,
                        user_agent,
                        source,
                        created,
                        hash
                      ] ->
      %{
        pool_id: pool_id,
        block_height: height,
        difficulty: difficulty,
        network_difficulty: network_difficulty,
        miner: miner,
        worker: worker,
        user_agent: user_agent,
        source: source,
        hash: hash,
        observed_at: created
      }
    end)
  end

  defp postgrex_opts(url) do
    uri = URI.parse(url)
    [username, password] = String.split(uri.userinfo, ":", parts: 2)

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
