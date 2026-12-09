defmodule Nerdminerrace.Miningcore.Client do
  @moduledoc false

  def get(path) when is_binary(path) do
    request(base() <> path)
  end

  def get_pools, do: get("/api/pools")

  def get_pool(id), do: get("/api/pools/#{encode(id)}")

  def get_pool_performance(id), do: get("/api/pools/#{encode(id)}/performance?r=Day&i=Hour")

  def get_miners(id), do: get("/api/pools/#{encode(id)}/miners")

  def get_blocks(id, opts \\ []) do
    size = opts |> Keyword.get(:page_size, 20) |> min(100) |> max(1)
    get("/api/pools/#{encode(id)}/blocks?page=0&pageSize=#{size}")
  end

  def get_payments(id), do: get("/api/pools/#{encode(id)}/payments?page=0&pageSize=20")

  def get_miner(id, address) do
    get("/api/pools/#{encode(id)}/miners/#{encode(address)}")
  end

  def get_miner_payments(id, address) do
    get("/api/pools/#{encode(id)}/miners/#{encode(address)}/payments?page=0&pageSize=20")
  end

  def get_miner_earnings(id, address) do
    get("/api/pools/#{encode(id)}/miners/#{encode(address)}/earnings/daily?page=0&pageSize=14")
  end

  defp request(url) do
    req = Finch.build(:get, url)

    case Finch.request(req, Nerdminerrace.Finch, receive_timeout: 8_000) do
      {:ok, %Finch.Response{status: status, body: body}} when status in 200..299 ->
        case Jason.decode(body) do
          {:ok, decoded} -> {:ok, decoded}
          {:error, reason} -> {:error, reason}
        end

      {:ok, %Finch.Response{status: status}} ->
        {:error, {:http, status}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp base do
    Application.get_env(:nerdminerrace, :miningcore_api_base, "http://miningcore-blu:4000")
    |> String.trim_trailing("/")
  end

  defp encode(value), do: URI.encode(to_string(value), &URI.char_unreserved?/1)
end
