defmodule ValoricProvider.MixProject do
  use Mix.Project

  def project do
    [
      app: :valoric_provider,
      version: "0.1.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.17",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: "Valoric B2B: LLM provider gateway with failover and cost tracking",
      package: package()
    ]
  end

  def application do
    [
      extra_applications: [:logger, :telemetry, :inets],
      mod: {ValoricProvider.Application, []}
    ]
  end

  defp deps do
    [
      {:valoric_core, in_umbrella: true},
      # HTTP client for provider APIs
      {:req, "~> 0.5"},
      # Broadway for the request pipeline
      {:broadway, "~> 1.0"},
      # Telemetry
      {:telemetry, "~> 1.2"}
    ]
  end

  defp package do
    [
      licenses: ["BUSL-1.1"],
      links: %{"GitHub" => "https://github.com/valoric-b2b/valoric"}
    ]
  end
end
