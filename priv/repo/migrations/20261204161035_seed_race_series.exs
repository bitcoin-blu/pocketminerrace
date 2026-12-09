defmodule Nerdminerrace.Repo.Migrations.SeedRaceSeries do
  use Ecto.Migration

  def up do
    execute """
    INSERT INTO race_series (
      id, name, software_pattern, hashrate_min, hashrate_max, position, inserted_at, updated_at
    )
    VALUES
      (
        gen_random_uuid(),
        'Pocket Miner Serie',
        '(?i)nerdminer',
        0,
        5000000,
        0,
        (NOW() AT TIME ZONE 'utc'),
        (NOW() AT TIME ZONE 'utc')
      ),
      (
        gen_random_uuid(),
        'Mini Miner Serie',
        '(?i)mini',
        5000000,
        200000000000,
        1,
        (NOW() AT TIME ZONE 'utc'),
        (NOW() AT TIME ZONE 'utc')
      ),
      (
        gen_random_uuid(),
        'AXE Serie',
        '(?i)bitaxe|axeos',
        100000000000,
        20000000000000,
        2,
        (NOW() AT TIME ZONE 'utc'),
        (NOW() AT TIME ZONE 'utc')
      )
    ON CONFLICT (position) DO NOTHING
    """
  end

  def down do
    execute "DELETE FROM race_series WHERE position IN (0, 1, 2)"
  end
end
