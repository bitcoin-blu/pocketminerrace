defmodule Nerdminerrace.Race.Team do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "race_teams" do
    field :name, :string
    field :pixels, :map, default: %{}
    field :founder_address, :string

    timestamps(type: :utc_datetime)
  end

  def changeset(team, attrs) do
    team
    |> cast(attrs, [:name, :pixels, :founder_address])
    |> update_change(:name, &trim_name/1)
    |> validate_required([:founder_address])
    |> validate_length(:name, max: 20, message: "is at most 20 characters")
  end

  defp trim_name(name) when is_binary(name) do
    case String.trim(name) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp trim_name(name), do: name
end
