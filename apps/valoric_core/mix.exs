defmodule ValoricCore.MixProject do
  use Mix.Project

  def project do
    [
      app: :valoric_core,
      version: "0.1.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.17",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      elixirc_paths: elixirc_paths(Mix.env()),
      description: "Valoric B2B: core types, agent algebra, public interfaces",
      package: package()
    ]
  end

  def application do
    [
      extra_applications: [:logger, :telemetry],
      mod: {ValoricCore.Application, []}
    ]
  end

  defp deps do
    [
      # ULID generation — sortable, unique IDs for agents and tenants
      {:ulid, "~> 0.1"},
      # JSON encoding (canonical form for events)
      {:jason, "~> 1.4"}
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp package do
    [
      licenses: ["BUSL-1.1"],
      links: %{"GitHub" => "https://github.com/valoric-b2b/valoric"}
    ]
  end
end
