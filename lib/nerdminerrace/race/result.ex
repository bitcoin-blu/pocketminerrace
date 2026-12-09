defmodule Nerdminerrace.Race.Result do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "race_results" do
    field :meeting_id, :binary_id
    field :place, :integer
    field :address, :string
    field :amount, :float, default: 0.0
    field :points, :float, default: 0.0
    field :distance, :float
    field :end_height, :integer

    timestamps(type: :utc_datetime)
  end

  def changeset(result, attrs) do
    result
    |> cast(attrs, [:meeting_id, :place, :address, :amount, :points, :distance, :end_height])
    |> validate_required([:meeting_id, :place, :address, :end_height])
  end
end
