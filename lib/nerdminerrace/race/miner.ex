defmodule Nerdminerrace.Race.Miner do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:address, :string, autogenerate: false}
  schema "race_miners" do
    field :name, :string
    field :password_hash, :string
    field :livery, :string
    belongs_to :team, Nerdminerrace.Race.Team, type: :binary_id

    timestamps(type: :utc_datetime)
  end

  def changeset(miner, attrs) do
    miner
    |> cast(attrs, [:address, :name, :password_hash, :livery, :team_id])
    |> update_change(:name, &trim_name/1)
    |> validate_required([:address])
    |> validate_length(:name, max: 20, message: "is at most 20 characters")
    |> validate_livery()
  end

  defp trim_name(name) when is_binary(name) do
    case String.trim(name) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp trim_name(name), do: name

  defp validate_livery(changeset) do
    validate_change(changeset, :livery, fn :livery, id ->
      if id in [nil, ""] or Nerdminerrace.Race.Livery.get(id) do
        []
      else
        [livery: "is not a car"]
      end
    end)
  end
end
