defmodule Nerdminerrace.Shares.KeptShare do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "kept_shares" do
    field :pool_id, :string
    field :block_height, :integer
    field :difficulty, :float
    field :network_difficulty, :float
    field :miner, :string
    field :worker, :string
    field :user_agent, :string
    field :source, :string
    field :hash, :string
    field :observed_at, :utc_datetime_usec
    field :open, :boolean, default: true

    timestamps(type: :utc_datetime)
  end

  def changeset(share, attrs) do
    share
    |> cast(attrs, [
      :pool_id,
      :block_height,
      :difficulty,
      :network_difficulty,
      :miner,
      :worker,
      :user_agent,
      :source,
      :hash,
      :observed_at,
      :open
    ])
    |> validate_required([
      :pool_id,
      :block_height,
      :difficulty,
      :network_difficulty,
      :miner,
      :observed_at,
      :open
    ])
  end
end
