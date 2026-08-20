import Config

# Development configuration
config :logger, :console, format: "[$level] $message\n"
config :logger, level: :debug

# Development endpoint
config :valoric_web, ValoricWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: String.to_integer(System.get_env("PORT", "4000"))],
  secret_key_base:
    "dev_secret_key_base_valoric_b2b_at_least_64_bytes_long_for_dev_mode_only_0000000000",
  server: true,
  live_view: [signing_salt: "dev_live_view_salt_valoric_b2b_000000"]

# SQLite database (single file, levelsio philosophy)
config :valoric_web, ValoricWeb.Repo,
  database: System.get_env("DATABASE_PATH", "valoric_dev.db"),
  pool_size: 5,
  show_sensitive_data_on_connection_error: true
