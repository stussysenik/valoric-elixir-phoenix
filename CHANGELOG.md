# Valoric B2B — Agentic Infrastructure

> The always-on runtime for autonomous AI agents.

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Features
- Core domain with agent algebra (`Valoric.Agent.Def`, `Valoric.Agent.Budget`, `Valoric.Agent.Memory`, `Valoric.Agent.Tool`, `Valoric.Agent.Workflow`)
- Provider chain and canonical request/response types
- Runtime supervision tree (`Valoric.DynamicSupervisor`, `Valoric.Agents.Agent`)
- Public runtime API (`Valoric.Runtime` — start/stop/pause/resume/health)
- LLM provider gateway with Broadway pipeline and automatic failover
- Stub provider for zero-config testing
- Phoenix LiveView dashboard with real-time agent fleet view
- REST API for tenant and agent management
- SQLite via Ecto (levelsio philosophy — single file, zero config)
- OpenSpec-driven development workflow
- Semantic release with conventional commits

## [0.1.0] - 2024-01-01

### Features
- Initial release: agent runtime, provider gateway, Phoenix dashboard

[Unreleased]: https://github.com/valoric-b2b/valoric/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/valoric-b2b/valoric/releases/tag/v0.1.0
