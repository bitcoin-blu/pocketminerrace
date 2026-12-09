defmodule Nerdminerrace.Race.Control do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:key, :string, autogenerate: false}
  schema "race_controls" do
    field :enabled, :boolean, default: false

    timestamps(type: :utc_datetime)
  end

  def changeset(control, attrs) do
    control
    |> cast(attrs, [:key, :enabled])
    |> validate_required([:key, :enabled])
  end
end
