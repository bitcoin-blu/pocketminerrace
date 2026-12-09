defmodule NerdminerraceWeb.MinerPortrait do
  @moduledoc false
  use NerdminerraceWeb, :html

  attr :miner, :map, required: true

  def portrait(assigns) do
    ~H"""
    <svg class="miner-portrait" viewBox="0 0 92 68" role="img" aria-label={@miner.name}>
      <rect width="92" height="68" rx="14" fill="#fffaf3" />
      <rect
        x="1.25"
        y="1.25"
        width="89.5"
        height="65.5"
        rx="13"
        fill="none"
        stroke={@miner.accent}
        stroke-opacity="0.55"
      />
      <%= case @miner.portrait do %>
        <% :screen -> %>
          <.screen accent={@miner.accent} />
        <% :addon -> %>
          <.addon accent={@miner.accent} />
        <% :board -> %>
          <.board accent={@miner.accent} chips={[{30, 28}]} />
        <% :dual -> %>
          <.board accent={@miner.accent} chips={[{22, 28}, {38, 28}]} />
        <% :quad -> %>
          <.board accent={@miner.accent} chips={[{20, 22}, {36, 22}, {20, 38}, {36, 38}]} />
        <% :hex -> %>
          <.board
            accent={@miner.accent}
            chips={[{16, 22}, {30, 22}, {44, 22}, {16, 38}, {30, 38}, {44, 38}]}
          />
        <% :octo -> %>
          <.board
            accent={@miner.accent}
            chips={[
              {14, 20},
              {26, 20},
              {38, 20},
              {50, 20},
              {14, 36},
              {26, 36},
              {38, 36},
              {50, 36}
            ]}
          />
        <% :slab -> %>
          <.slab accent={@miner.accent} />
        <% :nano -> %>
          <.nano accent={@miner.accent} />
        <% :home -> %>
          <.home accent={@miner.accent} />
      <% end %>
    </svg>
    """
  end

  attr :accent, :string, required: true

  defp screen(assigns) do
    ~H"""
    <rect x="22" y="12" width="48" height="40" rx="8" fill="#1b2430" />
    <rect x="27" y="17" width="38" height="24" rx="3" fill="#d7e6f5" />
    <rect x="30" y="21" width="22" height="2" rx="1" fill={@accent} />
    <rect x="30" y="26" width="16" height="2" rx="1" fill="#1e4f86" fill-opacity="0.45" />
    <rect x="30" y="31" width="26" height="2" rx="1" fill="#1e4f86" fill-opacity="0.28" />
    <circle cx="60" cy="45" r="2.2" fill={@accent} />
    """
  end

  attr :accent, :string, required: true

  defp addon(assigns) do
    ~H"""
    <rect x="18" y="28" width="56" height="24" rx="4" fill="#163a66" />
    <rect x="28" y="14" width="36" height="16" rx="3" fill={@accent} />
    <rect x="33" y="18" width="10" height="8" rx="1.5" fill="#fffaf3" />
    <rect x="47" y="18" width="10" height="8" rx="1.5" fill="#1b2430" fill-opacity="0.35" />
    <circle cx="26" cy="40" r="3" fill="#f4efe6" />
    """
  end

  attr :accent, :string, required: true
  attr :chips, :list, required: true

  defp board(assigns) do
    ~H"""
    <rect x="12" y="14" width="56" height="40" rx="4" fill="#163a66" />
    <path d="M16 22 H64 M16 46 H64" stroke="#7ea0c8" stroke-width="1" stroke-opacity="0.7" />
    <rect
      :for={{x, y} <- @chips}
      x={x}
      y={y}
      width="10"
      height="10"
      rx="1.5"
      fill={@accent}
    />
    <circle cx="74" cy="24" r="8" fill="#f4efe6" />
    <circle cx="74" cy="24" r="2" fill={@accent} />
    <path d="M74 16.5 V31.5 M66.5 24 H81.5" stroke="#1b2430" stroke-width="0.8" stroke-opacity="0.45" />
    """
  end

  attr :accent, :string, required: true

  defp slab(assigns) do
    ~H"""
    <rect x="16" y="16" width="60" height="36" rx="7" fill="#1b2430" />
    <rect x="22" y="22" width="28" height="16" rx="2" fill="#d7e6f5" />
    <rect x="25" y="26" width="16" height="2" rx="1" fill={@accent} />
    <rect x="25" y="31" width="11" height="2" rx="1" fill="#1e4f86" fill-opacity="0.4" />
    <rect x="56" y="24" width="12" height="2" rx="1" fill="#f4efe6" fill-opacity="0.7" />
    <rect x="56" y="29" width="12" height="2" rx="1" fill="#f4efe6" fill-opacity="0.45" />
    <rect x="56" y="34" width="12" height="2" rx="1" fill="#f4efe6" fill-opacity="0.28" />
    <circle cx="28" cy="45" r="2" fill={@accent} />
    """
  end

  attr :accent, :string, required: true

  defp nano(assigns) do
    ~H"""
    <rect x="26" y="12" width="40" height="44" rx="6" fill="#1b2430" />
    <rect x="32" y="18" width="28" height="3" rx="1" fill="#f4efe6" fill-opacity="0.75" />
    <rect x="32" y="24" width="28" height="3" rx="1" fill="#f4efe6" fill-opacity="0.5" />
    <rect x="32" y="30" width="28" height="3" rx="1" fill="#f4efe6" fill-opacity="0.32" />
    <rect x="38" y="40" width="16" height="8" rx="2" fill={@accent} />
    """
  end

  attr :accent, :string, required: true

  defp home(assigns) do
    ~H"""
    <rect x="30" y="10" width="32" height="48" rx="4" fill="#1b2430" />
    <rect x="34" y="16" width="24" height="2.2" rx="1" fill="#f4efe6" fill-opacity="0.7" />
    <rect x="34" y="21" width="24" height="2.2" rx="1" fill="#f4efe6" fill-opacity="0.5" />
    <rect x="34" y="26" width="24" height="2.2" rx="1" fill="#f4efe6" fill-opacity="0.32" />
    <rect x="34" y="34" width="24" height="2.2" rx="1" fill="#f4efe6" fill-opacity="0.7" />
    <rect x="34" y="39" width="24" height="2.2" rx="1" fill="#f4efe6" fill-opacity="0.5" />
    <rect x="34" y="44" width="24" height="2.2" rx="1" fill="#f4efe6" fill-opacity="0.32" />
    <rect x="40" y="50" width="12" height="4" rx="1" fill={@accent} />
    """
  end
end
