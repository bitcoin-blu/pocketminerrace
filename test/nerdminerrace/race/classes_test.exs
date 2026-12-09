defmodule Nerdminerrace.Race.ClassesTest do
  use ExUnit.Case, async: true

  alias Nerdminerrace.Race.Classes

  test "a field under six miners stays in class A" do
    assert Classes.sizes(0) == []
    assert Classes.sizes(5) == [5]
    assert Classes.letter(0) == "A"
  end

  test "a full class holds 22 and the next class keeps at least six" do
    assert Classes.sizes(6) == [6]
    assert Classes.sizes(22) == [22]
    assert Classes.sizes(23) == [17, 6]
    assert Classes.sizes(26) == [20, 6]
    assert Classes.sizes(28) == [22, 6]
    assert Classes.sizes(29) == [22, 7]
    assert Classes.sizes(44) == [22, 22]
    assert Classes.sizes(45) == [22, 17, 6]
  end

  test "the highest points fill class A" do
    miners =
      for index <- 1..23 do
        %{address: "m#{index}", name: "Miner #{index}", points: index * 1.0}
      end

    [class_a, class_b] = Classes.split(miners)

    assert class_a.letter == "A"
    assert length(class_a.miners) == 17
    assert hd(class_a.miners).address == "m23"
    assert length(class_b.miners) == 6
    assert Enum.map(class_b.miners, & &1.points) |> Enum.max() <= 6.0
    assert Classes.label("Pocket Miner Serie", 1) == "Pocket Miner Serie B"
  end

  test "each following class pays one tenth and the points stay the same scale" do
    amounts = %{1 => 2.5, 2 => 1.8, 10 => 0.1}

    assert Classes.scale_purse(amounts, 0)[1] == 2.5
    assert Classes.scale_purse(amounts, 1)[1] == 0.25
    assert Classes.scale_purse(amounts, 1)[2] == 0.18
    assert Classes.scale_purse(amounts, 1)[10] == 0.01
    assert Classes.scale_purse(amounts, 2)[1] == 0.025
  end
end
