defmodule Nerdminerrace.Miningcore.ReportTest do
  use ExUnit.Case, async: true

  alias Nerdminerrace.Miningcore.Report

  test "payout status follows the pending and paid balances" do
    assert Report.payout(%{}) == "—"
    assert Report.payout(%{"pendingBalance" => 0, "totalPaid" => 0}) == "None"
    assert Report.payout(%{"pendingBalance" => 1.25, "totalPaid" => 0}) == "Pending 1.25"
    assert Report.payout(%{"pendingBalance" => 0, "totalPaid" => 2.5}) == "Paid 2.5"

    assert Report.payout(%{"pendingBalance" => 0.4, "totalPaid" => 2}) ==
             "Pending 0.4 · paid 2"
  end
end
