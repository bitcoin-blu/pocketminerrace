defmodule Nerdminerrace.Repo.Migrations.CreateRaceTables do
  use Ecto.Migration

  def change do
    create table(:race_teams, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string
      add :pixels, :map, null: false, default: %{}
      add :founder_address, :string, null: false

      timestamps(type: :utc_datetime)
    end

    create table(:race_miners, primary_key: false) do
      add :address, :string, primary_key: true
      add :name, :string
      add :password_hash, :string
      add :body_color, :string
      add :accent_color, :string
      add :team_id, references(:race_teams, type: :binary_id, on_delete: :nilify_all)

      timestamps(type: :utc_datetime)
    end

    create index(:race_miners, [:team_id])

    create table(:race_meetings, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :series, :string, null: false
      add :start_height, :integer, null: false
      add :end_height, :integer
      add :status, :string, null: false, default: "open"
      add :flag, :string, null: false, default: "none"
      add :bands, {:array, :integer}, null: false, default: []

      timestamps(type: :utc_datetime)
    end

    create index(:race_meetings, [:status])

    create table(:race_entries, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :meeting_id, references(:race_meetings, type: :binary_id, on_delete: :delete_all),
        null: false

      add :address, :string, null: false
      add :distance, :float, null: false, default: 0.0
      add :samples, {:array, :float}, null: false, default: []

      timestamps(type: :utc_datetime)
    end

    create unique_index(:race_entries, [:meeting_id, :address])

    create table(:race_results, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :meeting_id, references(:race_meetings, type: :binary_id, on_delete: :delete_all),
        null: false

      add :place, :integer, null: false
      add :address, :string, null: false
      add :amount, :float, null: false, default: 0.0
      add :points, :float, null: false, default: 0.0
      add :end_height, :integer, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:race_results, [:end_height])
    create unique_index(:race_results, [:meeting_id, :place])

    create table(:race_purses, primary_key: false) do
      add :place, :integer, primary_key: true
      add :amount, :float, null: false

      timestamps(type: :utc_datetime)
    end
  end
end
