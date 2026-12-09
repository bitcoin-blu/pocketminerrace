import Config

# config/runtime.exs is executed for all environments, including
# during releases. It is executed after compilation and before the
# system starts, so it is typically used to load production configuration
# and secrets from environment variables or elsewhere. Do not define
# any compile-time configuration in here, as it won't be applied.
# The block below contains prod specific runtime configuration.

# ## Using releases
#
# If you use `mix release`, you need to explicitly enable the server
# by passing the PHX_SERVER=true when you start it:
#
#     PHX_SERVER=true bin/nerdminerrace start
#
# Alternatively, you can use `mix phx.gen.release` to generate a `bin/server`
# script that automatically sets the env var above.
if System.get_env("PHX_SERVER") do
  config :nerdminerrace, NerdminerraceWeb.Endpoint, server: true
end

config :nerdminerrace, NerdminerraceWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

config :nerdminerrace,
  miningcore_api_base: System.get_env("MININGCORE_API_BASE") || "http://miningcore-blu:4000",
  pool_public_host:
    System.get_env("POOL_PUBLIC_HOST") || "pocketminerrace.bitcoin-blu.org",
  miningcore_database_url: System.get_env("MININGCORE_DATABASE_URL"),
  admin_username: System.get_env("ADMIN_USERNAME") || "admin",
  bitcoinblu_wallet: System.get_env("BITCOINBLU_WALLET")

if admin_password = System.get_env("ADMIN_PASSWORD") do
  config :nerdminerrace, :admin_password, admin_password
end

if config_env() == :dev do
  # Reload browser tabs when matching files change.
  config :nerdminerrace, NerdminerraceWeb.Endpoint,
    live_reload: [
      web_console_logger: true,
      patterns: [
        ~r"priv/static/(?!uploads/).*\.(js|css|png|jpeg|jpg|gif|svg)$",
        ~r"lib/nerdminerrace_web/router\.ex$",
        ~r"lib/nerdminerrace_web/(controllers|live|components)/.*\.(ex|heex)$"
      ]
    ]
end

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      environment variable DATABASE_URL is missing.
      For example: ecto://USER:PASS@HOST/DATABASE
      """

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  config :nerdminerrace, Nerdminerrace.Repo,
    # ssl: true,
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "10"),
    # For machines with several cores, consider starting multiple pools of `pool_size`
    # pool_count: 4,
    socket_options: maybe_ipv6

  # The secret key base is used to sign/encrypt cookies and other secrets.
  # A default value is used in config/dev.exs and config/test.exs but you
  # want to use a different value for prod and you most likely don't want
  # to check this value into version control, so we use an environment
  # variable instead.
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  System.get_env("ADMIN_PASSWORD") ||
    raise """
    environment variable ADMIN_PASSWORD is missing.
    """

  host = System.get_env("PHX_HOST") || "pocketminerrace.bitcoin-blu.org"

  public_port =
    String.to_integer(System.get_env("PUBLIC_PORT") || "80")

  config :nerdminerrace, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  config :nerdminerrace, NerdminerraceWeb.Endpoint,
    url: [host: host, port: public_port, scheme: "http"],
    http: [ip: {0, 0, 0, 0, 0, 0, 0, 0}],
    check_origin: [
      "https://#{host}",
      "https://#{host}:#{public_port}",
      "http://#{host}",
      "http://#{host}:#{public_port}"
    ],
    secret_key_base: secret_key_base

  # ## SSL Support
  #
  # To get SSL working, you will need to add the `https` key
  # to your endpoint configuration:
  #
  #     config :nerdminerrace, NerdminerraceWeb.Endpoint,
  #       https: [
  #         ...,
  #         port: 443,
  #         cipher_suite: :strong,
  #         keyfile: System.get_env("SOME_APP_SSL_KEY_PATH"),
  #         certfile: System.get_env("SOME_APP_SSL_CERT_PATH")
  #       ]
  #
  # The `cipher_suite` is set to `:strong` to support only the
  # latest and more secure SSL ciphers. This means old browsers
  # and clients may not be supported. You can set it to
  # `:compatible` for wider support.
  #
  # `:keyfile` and `:certfile` expect an absolute path to the key
  # and cert in disk or a relative path inside priv, for example
  # "priv/ssl/server.key". For all supported SSL configuration
  # options, see https://plug.hexdocs.pm/Plug.SSL.html#configure/1
  #
  # We also recommend setting `force_ssl` in your config/prod.exs,
  # ensuring no data is ever sent via http, always redirecting to https:
  #
  #     config :nerdminerrace, NerdminerraceWeb.Endpoint,
  #       force_ssl: [hsts: true]
  #
  # Check `Plug.SSL` for all available options in `force_ssl`.
end
