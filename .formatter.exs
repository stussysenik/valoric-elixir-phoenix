[
  inputs: [
    "{mix,.formatter}.exs",
    "{config,apps/*/config,lib,apps/*/lib,test,apps/*/test}/**/*.{ex,exs}"
  ],
  import_deps: [:ecto, :phoenix, :broadway],
  plugins: [Phoenix.LiveView.HTMLFormatter],
  subdirectories: ["apps/*/priv/*"]
]
