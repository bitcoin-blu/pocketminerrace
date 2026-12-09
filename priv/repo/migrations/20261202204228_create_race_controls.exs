defmodule Nerdminerrace.Repo.Migrations.CreateRaceControls do
  use Ecto.Migration

  def change do
    create table(:race_controls, primary_key: false) do
      add :key, :string, primary_key: true
      add :enabled, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end
  end
end
