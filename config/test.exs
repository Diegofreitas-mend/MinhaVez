import Config

# Banco de testes. O usuário e a senha ficam em config/banco_local.exs.
config :monitoria, Monitoria.Repo,
  username: "root",
  password: "",
  hostname: "localhost",
  port: 3306,
  database: "monitoria_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :monitoria, MonitoriaWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "/nk0oSFqqid+WE42Ja/W8DQZ+MCdXyMdGw8qiIj3Nfai5TDzSY6329io8rvDNWwK",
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
