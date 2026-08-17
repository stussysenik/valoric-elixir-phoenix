import Config

# Runtime configuration — loaded at startup, before the app compiles.
# Use for env vars, secrets, and production-specific config.

if config_env() == :prod do
  # Secret key base from env
  secret_key_base = System.get_env("SECRET_KEY_BASE")

  if is_nil(secret_key_base) or byte_size(secret_key_base) < 64 do
    raise """
    environment variable SECRET_KEY_BASE is missing or too short.
    Run: mix gen.secret
    """
  end

  config :valoric_web, ValoricWeb.Endpoint,
    secret_key_base: secret_key_base,
    http: [
      ip: {0, 0, 0, 0},
      port: String.to_integer(System.get_env("PORT", "4000"))
    ],
    server: true

  # Production database
  database_path = System.get_env("DATABASE_PATH", "valoric_prod.db")

  config :valoric_web, ValoricWeb.Repo,
    database: database_path,
    pool_size: String.to_integer(System.get_env("POOL_SIZE", "10"))
end
