defmodule Nerdminerrace.Repo.Migrations.CreateRaceSeasons do
  use Ecto.Migration

  def change do
    create table(:race_seasons, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :season, :integer, null: false
      add :series, :string, null: false
      add :address, :string, null: false
      add :points, :float, null: false, default: 0.0
      add :rank, :integer, null: false
      add :start_height, :integer, null: false
      add :end_height, :integer, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:race_seasons, [:series, :season, :address])
    create index(:race_seasons, [:season])
  end
end
