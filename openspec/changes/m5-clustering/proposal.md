# Proposal: M5a — Clustering (Distributed Agents Across Nodes)

> **Language: Elixir 1.17+ / OTP 27+.** Laws are language-independent.

## Why

M1–M4 prove a *single-node* runtime: supervision, multi-tenancy, tool sandboxing, durable workflows. The thesis demo — the one that sells — requires killing a node and watching its agents redistribute and resume with zero work lost (SPEC_VALORIC_B2B.md §5: *"Kill the node running 500 agents. Watch them restart on the node next door in 3 seconds, resume from their last checkpoint, and continue."*).

That demo is impossible today. `ValoricRuntime.Application` starts a purely local tree: two local Registries, a local `DynamicSupervisor`, a local `Task.Supervisor`. `libcluster` is not even in the lockfile. An agent is bound to its birth node; when the node dies, the agent dies with it. That contradicts the core thesis — agent failure must be a recovered event, not an incident.

Clustering is also the foundation the rest of M5 builds on: hot upgrades (M5b) move code between live nodes, OpenTelemetry (M5c) aggregates traces cluster-wide, and self-hosted deploy (M5e) targets a cluster. Doing it first is the highest-leverage move.

## What Changes

- **Cluster formation** — `Valoric.Cluster` starts a libcluster supervisor with a config-driven strategy (gossip for dev/local, DNS for prod). Nodes discover each other and connect automatically.
- **Cluster membership API** — `Valoric.Cluster.nodes/0`, `members/0`, `status/0`, `agent_count/0`. A closed `cluster_status` type (`:forming | :joined | :degraded | :isolated`) makes illegal states unrepresentable.
- **Cluster-wide agent location** — a `PG` process group keyed `{:agent, agent_id}` replaces agent-location lookups that currently assume one node. `lookup/1` returns the pid from any node; `whereis/1` is gone (no single home).
- **Placement** — `Valoric.Cluster.Placement` behaviour with a `LeastLoaded` implementation. New tenant subtrees and agents are started on the node with the fewest agents via the `{name, node}` remote `start_child` tuple — no new dependency.
- **Local metrics** — `Valoric.Cluster.Metrics` (ETS) tracks each node's own agent count; placement queries all nodes via RPC (O(nodes), nodes are tens, not thousands).
- **Failover** — `Valoric.Cluster.Failover` watches membership; on `nodedown` it reads the dead node's agents from the M4 event store and restarts each on a least-loaded survivor, replaying from its last checkpoint.
- **Application wiring** — `ValoricRuntime.Application` adds the cluster subtree; agents register to PG on `init` and unregister on `terminate`; metrics increment/decrement around the agent lifecycle.

## Dependencies

- **M4 — Durable Workflows** — the event store is the source of truth for agent existence, definition, and last checkpoint. Failover reads it to rebuild agents on survivors. Without M4, "zero work lost" is a lie.
- **M3 — Multi-tenancy** — every agent carries `tenant_id`; failover recreates the per-tenant supervisor subtree lazily on the target node from that id.
- **M1 — Umbrella + supervision** — the `DynamicSupervisor` / `Registry` tree this change extends.

## Non-goals

- **Hot code upgrades** — M5b. Clustering makes them possible; it does not implement them.
- **OpenTelemetry** — M5c. Traces stay single-node in this change.
- **SSO / SAML** — M5d.
- **Self-hosted deployment (Docker / K8s helm)** — M5e. This change ships the cluster; packaging it is separate.
- **Horde** — the stack names `libcluster`, not Horde. `libcluster` + `PG` + the M4 event store is lighter and avoids a distributed-consensus dep. State recovery comes from the event store, not from a replicated registry.
- **Multi-region / WAN** — single-region LAN cluster. Latency-aware cross-region placement is future work.
- **Automatic rebalancing of running agents** — only *placement of new* agents and *failover of dead-node* agents. Live migration is out of scope.
- **Persisting tenant metadata** — tenant supervisors are recreated lazily from the agent's `tenant_id`; recovering tenant *config* (quotas, name) across node death is not in scope.

## Success criteria

- Two+ local nodes auto-form a cluster; `Valoric.Cluster.nodes/0` returns all members.
- An agent started on node A is reachable from node B via `Valoric.Cluster.AgentRegistry.lookup/1`.
- Kill node A → its agents restart on node B within a bounded window, replay from their last checkpoint, and resume. Zero work lost.
- New agents distribute to the least-loaded node (verified by counts, not by eye).
- `mix test` green with cluster scenarios (membership, placement, failover-from-event-store).
- `verify.sh` exits 0.
