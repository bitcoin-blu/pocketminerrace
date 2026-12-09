defmodule Nerdminerrace.Repo.Migrations.CreateRaceSeries do
  use Ecto.Migration

  def change do
    create table(:race_series, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :software_pattern, :string, null: false
      add :hashrate_min, :float, null: false
      add :hashrate_max, :float, null: false
      add :position, :integer, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:race_series, [:position])
    create unique_index(:race_series, [:name])

    alter table(:race_meetings) do
      add :class_index, :integer, null: false, default: 0
    end

    execute(
      "UPDATE race_meetings SET series = 'Pocket Miner Serie', class_index = 0 WHERE series = 'Pocket Miner Serie A'",
      "UPDATE race_meetings SET series = 'Pocket Miner Serie A' WHERE series = 'Pocket Miner Serie' AND class_index = 0"
    )
  end
end
