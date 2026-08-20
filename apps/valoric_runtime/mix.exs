defmodule ValoricRuntime.MixProject do
  use Mix.Project

  def project do
    [
      app: :valoric_runtime,
      version: "0.1.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.17",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: "Valoric B2B: agent supervision, lifecycle, runtime guarantees",
      package: package()
    ]
  end

  def application do
    [
      extra_applications: [:logger, :telemetry],
      mod: {ValoricRuntime.Application, []}
    ]
  end

  defp deps do
    [
      {:valoric_core, in_umbrella: true},
      {:valoric_provider, in_umbrella: true},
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
