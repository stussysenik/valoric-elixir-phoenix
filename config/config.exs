# General application configuration
import Config

# Umbrella logger
logger_config = [
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id, :agent_id, :tenant_id]
]

config :logger, :console, logger_config

# Logger level from env
config :logger,
  level: String.to_existing_atom(System.get_env("LOG_LEVEL", "info"))

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# ValoricWeb Endpoint (shared config so all umbrella apps can find it)
config :valoric_web, ValoricWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: String.to_integer(System.get_env("PORT", "4000"))],
  secret_key_base:
    "dev_secret_key_base_valoric_b2b_at_least_64_bytes_long_for_dev_mode_only_0000000000",
  server: true,
  live_view: [signing_salt: "dev_live_view_salt_valoric_b2b_000000"]

# ValoricWeb Repo (SQLite)
config :valoric_web, ValoricWeb.Repo,
  database: System.get_env("DATABASE_PATH", "valoric_dev.db"),
  pool_size: 5,
  show_sensitive_data_on_connection_error: true
