import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :nerdminerrace, Nerdminerrace.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "nerdminerrace_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :nerdminerrace,
  admin_username: "admin",
  admin_password: "test-admin-password",
  start_race_clock: false

config :nerdminerrace, NerdminerraceWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "xtZDDKTK50iXdZOtY2CYS8tesDg5S4XqK9p2Uqb+siz00qg+7vOQnQa3B+/4tViB",
  server: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true
