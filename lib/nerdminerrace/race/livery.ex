defmodule Nerdminerrace.Race.Livery do
  @moduledoc false

  @cars [
    %{id: "01", name: "Orange & Yellow", color: "#c3601c"},
    %{id: "02", name: "Blue & Red", color: "#1c3e9c"},
    %{id: "03", name: "Red & White", color: "#ad292f"},
    %{id: "04", name: "Green & Yellow", color: "#1d8f3a"},
    %{id: "05", name: "Silver & Teal", color: "#4dabaf"},
    %{id: "06", name: "Black & Gold", color: "#ae9347"},
    %{id: "07", name: "White & Black", color: "#5c5c62"},
    %{id: "08", name: "Purple & Lime", color: "#662897"},
    %{id: "09", name: "Pink & Blue", color: "#bb3e77"},
    %{id: "10", name: "Dark Green & Lime", color: "#1b683b"},
    %{id: "11", name: "Navy & Orange", color: "#182f74"},
    %{id: "12", name: "Cyan & Magenta", color: "#22aec1"},
    %{id: "13", name: "Yellow & Black", color: "#c2a42e"},
    %{id: "14", name: "Light Blue & Pink", color: "#569bca"},
    %{id: "15", name: "Maroon & Gold", color: "#781e28"},
    %{id: "16", name: "Teal & Orange", color: "#1a8a84"},
    %{id: "17", name: "White & Red", color: "#ae3c42"},
    %{id: "18", name: "Lime & Black", color: "#91bc2e"},
    %{id: "19", name: "Purple & Gold", color: "#672798"},
    %{id: "20", name: "Bronze & Cream", color: "#945c2f"},
    %{id: "21", name: "Magenta & White", color: "#ac2671"},
    %{id: "22", name: "Dark Grey & Neon Green", color: "#419253"},
    %{id: "23", name: "Teal", color: "#15c75d"},
    %{id: "24", name: "Indigo", color: "#1527cd"},
    %{id: "25", name: "Red & Green", color: "#9a163a"},
    %{id: "26", name: "Lime & Blue", color: "#7c9a16"},
    %{id: "27", name: "Green & White", color: "#28a920"},
    %{id: "28", name: "Blue & White", color: "#2270af"},
    %{id: "29", name: "Purple & Cyan", color: "#33168d"},
    %{id: "30", name: "Red & Purple", color: "#8d1734"},
    %{id: "31", name: "Amber & Blue", color: "#946122"},
    %{id: "32", name: "Teal & Magenta", color: "#219327"},
    %{id: "33", name: "Green & Red", color: "#71b535"},
    %{id: "34", name: "Cyan & Lime", color: "#3bbcb6"},
    %{id: "35", name: "Red & Teal", color: "#73132c"},
    %{id: "36", name: "Lime & Indigo", color: "#5c7213"},
    %{id: "37", name: "Magenta & Lime", color: "#c11aaf"},
    %{id: "38", name: "Amber & Cyan", color: "#c07f1b"},
    %{id: "39", name: "Cyan & Black", color: "#29caa8"},
    %{id: "40", name: "Purple & Black", color: "#5829ca"},
    %{id: "41", name: "Magenta & Teal", color: "#811289"},
    %{id: "42", name: "Amber & Indigo", color: "#884612"},
    %{id: "43", name: "Blue & Black", color: "#2795c2"},
    %{id: "44", name: "Magenta & Black", color: "#a227c2"}
  ]

  @by_id Map.new(@cars, &{&1.id, &1})

  def all, do: @cars

  def get(id) when is_binary(id), do: Map.get(@by_id, id)
  def get(_id), do: nil

  def color(id) do
    case get(id) do
      %{color: color} -> color
      _ -> "#b4bcc6"
    end
  end
end
