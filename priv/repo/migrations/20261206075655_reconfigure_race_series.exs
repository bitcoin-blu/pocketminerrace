defmodule Nerdminerrace.Repo.Migrations.ReconfigureRaceSeries do
  use Ecto.Migration

  def up do
    execute """
    UPDATE race_series
    SET software_pattern = '.*',
        hashrate_min = 0,
        hashrate_max = 500000,
        updated_at = (NOW() AT TIME ZONE 'utc')
    WHERE name = 'Pocket Miner Serie'
    """

    execute """
    UPDATE race_series
    SET software_pattern = '.*',
        hashrate_min = 500000,
        hashrate_max = 1000000000,
        updated_at = (NOW() AT TIME ZONE 'utc')
    WHERE name = 'Mini Miner Serie'
    """

    execute """
    UPDATE race_series
    SET software_pattern = '.*',
        hashrate_min = 1000000000,
        hashrate_max = 20000000000000,
        updated_at = (NOW() AT TIME ZONE 'utc')
    WHERE name = 'AXE Serie'
    """
  end

  def down do
    execute """
    UPDATE race_series
    SET software_pattern = '(?i)nerdminer',
        hashrate_min = 0,
        hashrate_max = 5000000,
        updated_at = (NOW() AT TIME ZONE 'utc')
    WHERE name = 'Pocket Miner Serie'
    """

    execute """
    UPDATE race_series
    SET software_pattern = '(?i)mini',
        hashrate_min = 5000000,
        hashrate_max = 200000000000,
        updated_at = (NOW() AT TIME ZONE 'utc')
    WHERE name = 'Mini Miner Serie'
    """

    execute """
    UPDATE race_series
    SET software_pattern = '(?i)bitaxe|axeos',
        hashrate_min = 100000000000,
        hashrate_max = 20000000000000,
        updated_at = (NOW() AT TIME ZONE 'utc')
    WHERE name = 'AXE Serie'
    """
  end
end
