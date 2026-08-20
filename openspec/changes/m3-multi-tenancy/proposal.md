# Proposal: M3 — Multi-Tenancy

> **Language: Elixir 1.17+ / OTP 27+.** Laws are language-independent.

## Why

M2 proved many agents can run under one tenant. M3 proves **tenant isolation** — the property that makes Valoric a multi-tenant SaaS product instead of a single-tenant tool. This is the difference between "software" and "infrastructure someone will pay for."

The BEAM gives us tenant isolation for free: each tenant gets its own supervisor subtree. Tenant A's agents run under Tenant A's supervisor. If Tenant A's supervisor crashes, Tenant B's agents are unaffected because they're in a different subtree. This is process-level isolation — stronger than namespace isolation in Kubernetes, achieved with zero additional tooling.

## What Changes

- **Tenant supervisor** — `Valoric.Tenants.TenantSupervisor` starts a dedicated supervisor per tenant.
- **Tenant registry** — `Valoric.Tenants.Registry` tracks active tenants and their supervisors.
- **Resource quotas** — per-tenant limits on agents, tokens, dollars, rate.
- **Billing attribution** — every LLM call records `tenant_id` for cost allocation.
- **REST API: tenant CRUD** — `POST /api/v1/tenants`, `GET /api/v1/tenants/:id`, `GET /api/v1/tenants/:id/costs`.

## Dependencies

- **M2 (many agents)** — the batch spawning, cost tracking, tool sandbox.

## Non-goals

- **Authentication** — tenants are identified by ULID, not by login. Auth is Phase 2.
- **Database persistence** — tenants are in-memory only. Persistence is M4+.
- **Tenant-level dashboards** — the dashboard shows all tenants. Per-tenant views are Phase 2.

## Success criteria

- `mix test` exits 0 with tests for: tenant isolation (one tenant's crash doesn't affect another), quota enforcement, billing attribution.
- `verify.sh` exits 0.
- Live demo: two tenants, one hits quota, its agents pause, the other tenant's agents continue.
