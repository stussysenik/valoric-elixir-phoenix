import Config

# Test configuration
config :logger, level: :warning

# Test endpoint
config :valoric_web, ValoricWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base:
    "test_secret_key_base_valoric_b2b_at_least_64_bytes_long_for_test_mode_0000000000",
  server: false

# In-memory SQLite for tests
config :valoric_web, ValoricWeb.Repo,
  database: ":memory:",
  pool_size: 1,
  pool: Ecto.Adapters.SQL.Sandbox
