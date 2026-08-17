defmodule ValoricWorkflows.MixProject do
  use Mix.Project

  def project do
    [
      app: :valoric_workflows,
      version: "0.1.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.17",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: "Valoric B2B: durable workflow execution and event sourcing"
    ]
  end

  def application do
    [
      extra_applications: [:logger, :telemetry],
      mod: {ValoricWorkflows.Application, []}
    ]
  end

  defp deps do
    [
      {:valoric_core, in_umbrella: true},
      {:valoric_runtime, in_umbrella: true}
    ]
  end
end
