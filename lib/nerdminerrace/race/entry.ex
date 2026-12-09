defmodule Nerdminerrace.Race.Entry do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "race_entries" do
    field :meeting_id, :binary_id
    field :address, :string
    field :distance, :float, default: 0.0
    field :samples, {:array, :float}, default: []

    timestamps(type: :utc_datetime)
  end

  def changeset(entry, attrs) do
    entry
    |> cast(attrs, [:meeting_id, :address, :distance, :samples])
    |> validate_required([:meeting_id, :address, :distance])
  end
end
