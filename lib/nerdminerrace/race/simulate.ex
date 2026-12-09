defmodule Nerdminerrace.Race.Simulate do
  @moduledoc false

  alias Nerdminerrace.Race.{Field, Order}

  @extra_addresses [
    "bb1pr90z6kjc7vjhcm4zew6aa6fg720485ngjlhl928ds4cag6tdy57q8r0tdm",
    "bb1pmh0mr44s8evn34k5aw734640rz56khh8hwmm78mwl473ga4sa0gsmxcpc8",
    "bb1pwuw0gsmtu9ptvjk2mgj4ywqv3dc3wun98e9mxz0wcus8xknstaes7as48j",
    "bb1p36mex53sckddater2xpjmpp986zuf6j2kqeq3aru6qxa2c95j7yqtynxfl",
    "bb1psgsq8arvte2apdzl8d2hhus7fuwyu5qvd22v84834xdllqxjexmsyrfe7f",
    "bb1pquk55rqqw8nvyj76vrlqeapjt402u6ecdcf4r8e8p2k89sa9susslw7xjt",
    "bb1p69hjq2yvdtz6mhn8jrth4mk0yzc9gfa82mknnpr5q8ynpau0nlsq8nxhxm"
  ]

  def roster, do: Field.addresses() ++ @extra_addresses
  def count, do: length(roster())
  def extra_addresses, do: @extra_addresses

  def field(second \\ System.system_time(:second), count \\ nil)

  def field(second, count) when is_integer(second) do
    Map.new(addresses(count), fn address ->
      bits = bits(address, second)

      {address,
       %{
         speed: Order.speed(bits),
         bits: bits,
         hashrate: hashrate(address),
         software: "NerdMiner"
       }}
    end)
  end

  defp addresses(nil), do: roster()

  defp addresses(count) when is_integer(count) and count >= 0 do
    Enum.take(roster(), count)
  end

  def bits(address, second) when is_binary(address) and is_integer(second) do
    :crypto.hash(:sha256, address <> ":" <> Integer.to_string(second))
    |> binary_part(0, 10)
    |> :binary.bin_to_list()
    |> Enum.map(&(rem(&1, 6) + 1))
  end

  defp hashrate(address) do
    <<n::32, _::binary>> = :crypto.hash(:sha256, address)
    20_000.0 + rem(n, 180_000)
  end
end
