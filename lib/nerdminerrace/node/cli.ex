defmodule Nerdminerrace.Node.Cli do
  @moduledoc false

  @cli "bitcoinblu-cli"

  def block_count do
    with {:ok, out} <- run(["getblockcount"]) do
      parse_integer(out)
    end
  end

  def block_reading do
    case block_count() do
      {:ok, height} -> %{height: height, error: nil}
      {:error, reason} -> %{height: nil, error: block_error(reason)}
    end
  end

  def block_error({_status, message}) when is_binary(message) do
    case String.trim(message) do
      "" -> "The current block could not be read"
      text -> text
    end
  end

  def block_error(:bad_integer), do: "The current block was not a number"
  def block_error(reason), do: error_message(reason)

  def block_time(height) when is_integer(height) and height >= 0 do
    with {:ok, hash} <- run(["getblockhash", Integer.to_string(height)]),
         {:ok, body} <- run(["getblock", String.trim(hash), "1"]),
         {:ok, decoded} <- Jason.decode(body),
         time when is_integer(time) <- decoded["time"] do
      {:ok, time}
    else
      {:error, reason} -> {:error, reason}
      _ -> {:error, :no_time}
    end
  end

  def balance do
    with {:ok, out} <- run(["getbalance"]) do
      parse_float(out)
    end
  end

  def reading do
    case balance() do
      {:ok, amount} -> %{amount: amount, error: nil}
      {:error, reason} -> %{amount: nil, error: error_message(reason)}
    end
  end

  def error_message({_status, message}) when is_binary(message) do
    case String.trim(message) do
      "" -> "The race wallet could not be loaded"
      text -> text
    end
  end

  def error_message(:enoent), do: "bitcoinblu-cli is not available"
  def error_message(:unavailable), do: "bitcoinblu-cli did not answer"
  def error_message(:bad_number), do: "The race wallet balance was not a number"
  def error_message(reason), do: inspect(reason)

  def send_to(address, amount) when is_binary(address) and is_number(amount) and amount > 0 do
    run(["sendtoaddress", address, format_amount(amount)])
  end

  def send_to(_address, _amount), do: {:ok, :skipped}

  defp run(args) do
    args = wallet_args() ++ args

    task =
      Task.async(fn ->
        try do
          System.cmd(@cli, args, stderr_to_stdout: true)
        rescue
          error in ErlangError -> {:error, error.original}
        end
      end)

    case Task.yield(task, 2_000) || Task.shutdown(task, :brutal_kill) do
      {:ok, {:error, reason}} -> {:error, reason}
      {:ok, {out, 0}} -> {:ok, String.trim(out)}
      {:ok, {out, status}} -> {:error, {status, String.trim(out)}}
      _ -> {:error, :unavailable}
    end
  end

  defp wallet_args do
    case Application.get_env(:nerdminerrace, :bitcoinblu_wallet) do
      name when is_binary(name) and name != "" -> ["-rpcwallet=#{name}"]
      _ -> []
    end
  end

  defp parse_integer(out) do
    case Integer.parse(String.trim(out)) do
      {n, ""} -> {:ok, n}
      _ -> {:error, :bad_integer}
    end
  end

  defp parse_float(out) do
    case Float.parse(String.trim(out)) do
      {n, _} -> {:ok, n}
      :error -> {:error, :bad_number}
    end
  end

  defp format_amount(amount) do
    amount
    |> Kernel.*(1.0)
    |> :erlang.float_to_binary(decimals: 8)
    |> String.trim_trailing("0")
    |> String.trim_trailing(".")
  end
end
