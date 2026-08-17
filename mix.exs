defmodule Valoric.Umbrella.MixProject do
  use Mix.Project

  def project do
    [
      apps_path: "apps",
      version: "0.1.0",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      releases: releases(),
      preferred_cli_env: [
        "test.all": :test,
        "verify": :dev
      ]
    ]
  end

  defp deps do
    [
      # Credo for static analysis (optional, can be enabled later)
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      # Dialyxir for type checking (optional, can be enabled later)
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ]
  end

  defp aliases do
    [
      setup: ["deps.get", "cmd --cd apps/valoric_web assets.build"],
      "test.all": [
        "cmd --cd apps/valoric_core test",
        "cmd --cd apps/valoric_runtime test",
        "cmd --cd apps/valoric_provider test",
        "cmd --cd apps/valoric_web test",
        "cmd --cd apps/valoric_workflows test"
      ],
      verify: [
        "deps.get",
        "compile --warnings-as-errors",
        "format --check-formatted",
        "test.all"
      ]
    ]
  end

  defp releases do
    [
      valoric: [
        version: "0.1.0",
        applications: [
          valoric_core: :permanent,
          valoric_runtime: :permanent,
          valoric_provider: :permanent,
          valoric_workflows: :permanent,
          valoric_web: :permanent
        ],
        include_executables_for: [:unix],
        cookie: :"valoric_b2b_cluster"
      ]
    ]
  end
end
