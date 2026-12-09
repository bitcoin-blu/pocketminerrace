defmodule Nerdminerrace.Repo.Migrations.CreateKeptShares do
  use Ecto.Migration

  def change do
    create table(:kept_shares, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :pool_id, :text, null: false
      add :block_height, :bigint, null: false
      add :difficulty, :float, null: false
      add :network_difficulty, :float, null: false
      add :miner, :text, null: false
      add :worker, :text
      add :user_agent, :text
      add :source, :text
      add :observed_at, :utc_datetime_usec, null: false
      add :open, :boolean, null: false, default: true

      timestamps(type: :utc_datetime)
    end

    create index(:kept_shares, [:pool_id, :open, :block_height])
    create index(:kept_shares, [:pool_id, :miner])

    create unique_index(:kept_shares, [
             :pool_id,
             :miner,
             :worker,
             :block_height,
             :difficulty,
             :network_difficulty,
             :observed_at
           ])

    create table(:share_cursor, primary_key: false) do
      add :id, :integer, primary_key: true, default: 1
      add :last_observed_at, :utc_datetime_usec, null: false
    end
  end
end
