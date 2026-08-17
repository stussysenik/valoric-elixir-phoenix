# General application configuration
import Config

# Umbrella logger
config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id, :agent_id, :tenant_id]

# Logger level from env
config :logger,
  level: String.to_existing_atom(System.get_env("LOG_LEVEL", "info"))

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason
