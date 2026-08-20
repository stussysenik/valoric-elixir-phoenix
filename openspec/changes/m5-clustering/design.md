# Design: M5a — Clustering

## The two load-bearing decisions

### 1. Location: PG, not `:global`

Agent location must work across nodes. The options:

| Approach | Reject because |
|---|---|
| `:global` | Serializable global lock; partitioned nodes diverge silently; unregistration on crash is async → duplicate registrations. |
| Horde.Registry | Stack names libcluster, not Horde. Horde adds a distributed-consensus dep (Raft) we don't need — the M4 event store already holds ground truth. |
| **PG** (`:pg`) | Stdlib since OTP 23. eventual consistency, no leader, automatic re-sync on partition heal, keyed groups. Location is *derived*, not authoritative — the event store is the source of truth. |

Choice: **PG group keyed `{:agent, agent_id}`**. `lookup/1` = `:pg.get_closest_pid/2`. The event store is authoritative for "does this agent exist and what's its state"; PG is a cache for "where is it running right now."

### 2. State recovery: event store, not process replication

"Zero work lost" on node death must not depend on a replicated process registry. On `nodedown`, failover reads the dead node's agents from the M4 event store and restarts each on a survivor, replaying from its last checkpoint. This is why M4 is a hard dependency.

## Types (closed algebra)

```elixir
defmodule Valoric.Cluster do
  @type cluster_status :: :forming | :joined | :degraded | :isolated
  # forming = started, no peers yet
  # joined  = connected to ≥1 peer
  # degraded = was joined, lost quorum / all peers down
  # isolated = single-node, intentionally not clustering

  @type node_info :: %{
          node: node(),
          status: :up | :down,
          agent_count: non_neg_integer()
        }
end

defmodule Valoric.Cluster.Placement do
  @type strategy :: :least_loaded
  # behaviour: select_node(nodes) -> node()
end
```

`cluster_status` is a closed union — a cluster is never in an undefined state. `Placement.strategy` is a behaviour, not a string; a new strategy is a new module implementing `select_node/1`, not a config typo.

## Architecture

```
ValoricRuntime.Supervisor (:one_for_one)
├── Valoric.Cluster.Supervisor
│   ├── Valoric.Cluster.Metrics        (ETS: local agent count + node metadata)
│   ├── Valoric.Cluster.MemberShip     (libcluster + :net_kernel monitor)
│   └── Valoric.Cluster.Failover       (watches nodedown → event-store rebuild)
├── {Registry, Valoric.AgentRegistry}
├── {Registry, Valoric.Tenants.Registry}
├── {DynamicSupervisor, Valoric.DynamicSupervisor}
└── {Task.Supervisor, Valoric.Tools.Supervisor}
```

### Placement flow (new agent)

```
create_agent(def)
  → node = Placement.LeastLoaded.select_node(Cluster.nodes())
  → child_spec with agent that PG-registers on init
  → DynamicSupervisor.start_child({Valoric.DynamicSupervisor, node}, spec)
  → Cluster.Metrics.inc(node)
```

The `{name, node}` tuple is the built-in way to talk to a remote supervisor — no new dependency, no distributed `GenServer` proxy.

### Failover flow (node death)

```
:nodedown from MemberShip
  → Failover handles nodedown(dead_node)
  → ids = EventStore.agents_on_node(dead_node)   # M4
  → survivors = Cluster.nodes() |> reject(dead_node)
  → for each id:
      {def, checkpoint} = EventStore.agent_def(id)
      node = Placement.LeastLoaded.select_node(survivors)
      recreate tenant supervisor for def.tenant_id on node  (lazy)
      restart agent on node, replay from checkpoint
      Cluster.Metrics.inc(node)
```

### Lazy tenant recreation

Tenant supervisors are in-memory only (M3 does not persist tenant config). On failover, the target node may not have that tenant's supervisor. Failover starts it lazily from `def.tenant_id` before starting the agent. Recovering tenant *config* (quotas, name) across node death is a non-goal — the tenant subtree is rebuilt empty, the agent's own state comes from the event store.

## Failure modes

| Mode | Behavior |
|---|---|
| Network partition | PG re-syncs on heal. Failover does *not* fire on partition (only on confirmed `nodedown`) — avoids duplicate agents. |
| Failover crash | The remaining agents' `nodedown` is re-delivered; restart is idempotent because the event store checkpoint is immutable. |
| All nodes down | No survivors → failover no-ops, logs `:no_survivors`. Agents rebuild from event store when a node returns. |

## Out of scope (confirmed)

Hot upgrades, telemetry, SSO, deploy packaging, Horde, multi-region, live migration, tenant-config persistence — all per proposal non-goals.
