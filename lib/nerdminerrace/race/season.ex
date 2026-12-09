defmodule Nerdminerrace.Race.Season do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "race_seasons" do
    field :season, :integer
    field :series, :string
    field :address, :string
    field :points, :float, default: 0.0
    field :rank, :integer
    field :start_height, :integer
    field :end_height, :integer

    timestamps(type: :utc_datetime)
  end

  def changeset(season, attrs) do
    season
    |> cast(attrs, [
      :season,
      :series,
      :address,
      :points,
      :rank,
      :start_height,
      :end_height
    ])
    |> validate_required([
      :season,
      :series,
      :address,
      :points,
      :rank,
      :start_height,
      :end_height
    ])
    |> unique_constraint([:series, :season, :address])
  end
end
