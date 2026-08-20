defmodule ValoricWeb.MixProject do
  use Mix.Project

  def project do
    [
      app: :valoric_web,
      version: "0.1.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.17",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: "Valoric B2B: Phoenix LiveView dashboard and API"
    ]
  end

  def application do
    [
      mod: {ValoricWeb.Application, []},
      extra_applications: [:logger, :runtime_tools, :telemetry, :os_mon]
    ]
  end

  defp deps do
    [
      {:valoric_core, in_umbrella: true},
      {:valoric_runtime, in_umbrella: true},
      {:valoric_provider, in_umbrella: true},
      # Phoenix framework
      {:phoenix, "~> 1.7"},
      {:phoenix_live_view, "~> 0.20"},
      {:phoenix_html, "~> 4.0"},
      {:phoenix_pubsub, "~> 2.1"},
      # Gettext for i18n
      {:gettext, "~> 0.24"},
      # SQLite via Ecto (levelsio philosophy — single file, zero config)
      {:ecto_sqlite3, "~> 0.16"},
      # JSON
      {:jason, "~> 1.4"},
      # Web server (Cowboy — default for Phoenix 1.7)
      {:plug_cowboy, "~> 2.7"},
      # Telemetry
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.1"},
      # LiveView dashboard
      {:phoenix_live_dashboard, "~> 0.8", only: [:dev, :test]},
      # SQLite persistence via Nebulex
      {:nebulex, "~> 2.6"}
    ]
  end
end
