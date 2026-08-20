# M5a — Clustering Specification

## ADDED Requirements

### Requirement: Cluster formation

Nodes with the same cluster name SHALL discover each other and connect automatically via libcluster.

#### Scenario: Two local nodes form a cluster
- **GIVEN** two BEAM nodes started with the same `VALORIC_CLUSTER_NAME` and a gossip strategy
- **WHEN** both nodes have `Valoric.Cluster` started
- **THEN** each node's `Valoric.Cluster.nodes/0` returns both nodes
- **AND** `Valoric.Cluster.status/0` returns `:joined` on both

#### Scenario: Single node is intentionally isolated
- **GIVEN** a node configured with `strategy: :isolated`
- **WHEN** `Valoric.Cluster` starts
- **THEN** `Valoric.Cluster.status/0` returns `:isolated`
- **AND** `Valoric.Cluster.nodes/0` returns only the local node

### Requirement: Cluster status is a closed union

`Valoric.Cluster.status/0` SHALL return one of exactly `:forming | :joined | :degraded | :isolated`. No other value is representable.

#### Scenario: Status transitions on peer loss
- **GIVEN** a cluster of two nodes with status `:joined`
- **WHEN** one node goes down
- **THEN** the surviving node's status becomes `:degraded`

### Requirement: Cluster-wide agent location via PG

An agent SHALL be locatable from any node in the cluster by its `agent_id`, regardless of which node it runs on.

#### Scenario: Agent started on node A is found from node B
- **GIVEN** a cluster of two nodes
- **WHEN** an agent is started on node A
- **THEN** `Valoric.Cluster.AgentRegistry.lookup(agent_id)` on node B returns the agent's pid
- **AND** the pid is alive on node A

#### Scenario: Lookup for a non-existent agent
- **GIVEN** a cluster with no agent for `"unknown-id"`
- **WHEN** `Valoric.Cluster.AgentRegistry.lookup("unknown-id")` is called
- **THEN** it returns `nil`

### Requirement: Agent registration is lifecycle-bound

An agent SHALL register itself to the PG group on `init` and unregister on `terminate`.

#### Scenario: Agent unregisters on graceful stop
- **GIVEN** a running agent registered in PG
- **WHEN` the agent is stopped normally
- **THEN** `Valoric.Cluster.AgentRegistry.lookup(agent_id)` returns `nil`

#### Scenario: Agent unregisters on crash
- **GIVEN** a running agent registered in PG
- **WHEN** the agent process crashes
- **THEN** `Valoric.Cluster.AgentRegistry.lookup(agent_id)` returns `nil` (PG removes the pid automatically)

### Requirement: Placement selects the least-loaded node

`Valoric.Cluster.Placement.LeastLoaded.select_node/1` SHALL return the node with the fewest running agents.

#### Scenario: New agent goes to the emptier node
- **GIVEN** node A has 3 agents and node B has 1 agent
- **WHEN** `Placement.LeastLoaded.select_node(nodes)` is called
- **THEN** it returns node B

#### Scenario: Tie breaks deterministically
- **GIVEN** all nodes have equal agent counts
- **WHEN** `Placement.LeastLoaded.select_node(nodes)` is called
- **THEN** it returns the same node for the same input ordering (no random tiebreak)

### Requirement: Placement is a behaviour

Placement strategies SHALL be modules implementing the `Valoric.Cluster.Placement` behaviour (`select_node/1`). Selecting a strategy is module dispatch, not string matching.

#### Scenario: Unknown strategy is unrepresentable
- **GIVEN** a placement module that does not implement `select_node/1`
- **WHEN** it is used as the placement strategy
- **THEN** it fails to compile or raises on dispatch — it cannot silently misroute

### Requirement: Failover restarts dead-node agents on survivors

When a node goes down, its agents SHALL be restarted on the surviving nodes from the M4 event store.

#### Scenario: Agent redistributes after node death
- **GIVEN** a cluster of two nodes; agent X with a checkpoint lives on node A
- **WHEN** node A goes down
- **THEN** within the failover window, agent X is restarted on node B
- **AND** agent X replays from its last checkpoint (zero work lost)
- **AND** `lookup(agent_x_id)` on node B returns the new pid

#### Scenario: No survivors → failover no-ops
- **GIVEN** the only node running agent X goes down (single-node cluster)
- **WHEN** the node dies
- **THEN** failover logs `:no_survivors` and does not crash

#### Scenario: Failover is idempotent
- **GIVEN** failover has already restarted agent X on node B
- **WHEN** a duplicate `nodedown` for node A is delivered
- **THEN** failover does not start a second copy of agent X

### Requirement: Tenant supervisor is recreated lazily on failover

When an agent fails over to a node that lacks its tenant subtree, the tenant supervisor SHALL be started on the target node from the agent's `tenant_id` before the agent starts.

#### Scenario: Tenant subtree rebuilt on target node
- **GIVEN** agent X belongs to tenant T, which has no supervisor on node B
- **WHEN** failover restarts agent X on node B
- **THEN** a tenant supervisor for T exists on node B before agent X's `init` runs

### Requirement: Metrics track per-node agent count

`Valoric.Cluster.Metrics` SHALL reflect the current node's running-agent count, incremented on agent start and decremented on terminate.

#### Scenario: Count tracks starts and stops
- **GIVEN** a node with 0 agents
- **WHEN** 2 agents start and 1 stops
- **THEN** `Valoric.Cluster.Metrics.agent_count()` returns 1
