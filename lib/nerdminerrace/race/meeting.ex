defmodule Nerdminerrace.Race.Meeting do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "race_meetings" do
    field :series, :string
    field :class_index, :integer, default: 0
    field :start_height, :integer
    field :end_height, :integer
    field :status, :string, default: "open"
    field :flag, :string, default: "none"
    field :bands, {:array, :integer}, default: []

    timestamps(type: :utc_datetime)
  end

  def changeset(meeting, attrs) do
    meeting
    |> cast(attrs, [:series, :class_index, :start_height, :end_height, :status, :flag, :bands])
    |> validate_required([:series, :class_index, :start_height, :status, :flag])
    |> validate_number(:class_index, greater_than_or_equal_to: 0)
  end
end
