defmodule Nerdminerrace.Repo.Migrations.CreateRaceSettings do
  use Ecto.Migration

  def change do
    create table(:race_settings, primary_key: false) do
      add :key, :string, primary_key: true
      add :value, :string, null: false

      timestamps(type: :utc_datetime)
    end
  end
end
