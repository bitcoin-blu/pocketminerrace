defmodule Nerdminerrace.Node.CliTest do
  use ExUnit.Case, async: true

  alias Nerdminerrace.Node.Cli

  test "a wallet load failure keeps the node error" do
    reason =
      {18,
       """
       error code: -18
       error message:
       Requested wallet does not exist or is not loaded
       """}

    assert Cli.error_message(reason) ==
             """
             error code: -18
             error message:
             Requested wallet does not exist or is not loaded\
             """
  end

  test "a block read failure keeps the node error" do
    reason =
      {1,
       """
       error code: -28
       error message:
       Verifying blocks...
       """}

    assert Cli.block_error(reason) ==
             """
             error code: -28
             error message:
             Verifying blocks...\
             """

    assert Cli.block_error(:bad_integer) == "The current block was not a number"
    assert Cli.block_error({1, "  "}) == "The current block could not be read"
    assert Cli.block_error(:enoent) == "bitcoinblu-cli is not available"
  end

  test "a missing node client and a timeout have their own messages" do
    assert Cli.error_message(:enoent) == "bitcoinblu-cli is not available"
    assert Cli.error_message(:unavailable) == "bitcoinblu-cli did not answer"
    assert Cli.error_message(:bad_number) == "The race wallet balance was not a number"
    assert Cli.error_message({1, "  "}) == "The race wallet could not be loaded"
  end
end
