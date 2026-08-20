[
  inputs: [
    "{mix,.formatter}.exs",
    "{config,lib,test}/**/*.{ex,exs}",
    "apps/*/{config,lib,test}/**/*.{ex,exs}"
  ],
  import_deps: [:ecto, :phoenix, :broadway],
  plugins: [Phoenix.LiveView.HTMLFormatter],
  subdirectories: ["apps/*/priv/*"]
]
