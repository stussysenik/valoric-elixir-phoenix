# Tasks: M5a — Clustering

- [ ] 1. **libcluster dep + config.** Add `libcluster` to the umbrella; configure strategy via Application env (`:gossip` default, `:isolated` option, DNS for prod). Gate: `mix deps.get` + `Valoric.Cluster` starts the libcluster supervisor; `status/0` returns `:isolated` under the isolated strategy.

- [ ] 2. **Cluster membership + closed status.** Implement `Valoric.Cluster` (`nodes/0`, `members/0`, `status/0`) with the `:forming | :joined | :degraded | :isolated` type, driven by libcluster events + `:net_kernel` node monitor. Gate: `ValoricClusterTest.MembershipTest` — two local nodes form, status is `:joined`; one leaves → `:degraded`.

- [ ] 3. **PG agent registry.** Implement `Valoric.Cluster.AgentRegistry` (`register/1`, `unregister/1`, `lookup/1`) over `:pg` group keyed `{:agent, agent_id}`. Agents register on `init`, unregister on `terminate`. Gate: `ValoricClusterTest.RegistryTest` — agent on node A found from node B; lookup of unknown returns `nil`; crash unregisters.

- [ ] 4. **Placement behaviour + LeastLoaded.** Implement the `Valoric.Cluster.Placement` behaviour and `Placement.LeastLoaded` (`select_node/1`) using per-node metrics via RPC. Deterministic tiebreak. Gate: `ValoricClusterTest.PlacementTest` — selects emptier node; deterministic on tie.

- [ ] 5. **Per-node metrics.** Implement `Valoric.Cluster.Metrics` (ETS) with `inc/1`, `dec/1`, `agent_count/0`, `node_info/0`. Hook into agent start/terminate lifecycle. Gate: `ValoricClusterTest.MetricsTest` — count tracks starts and stops.

- [ ] 6. **Failover from event store.** Implement `Valoric.Cluster.Failover`: on confirmed `nodedown`, read the dead node's agents from the M4 `EventStore`, recreate tenant supervisor lazily, restart each on a least-loaded survivor replaying from its last checkpoint. Idempotent; `:no_survivors` is a safe no-op. Gate: `ValoricClusterTest.FailoverTest` — agent redistributes + replays; no-survivors logs; duplicate nodedown is idempotent.

- [ ] 7. **Application wiring + verify.sh.** Add the cluster subtree to `ValoricRuntime.Application`; extend `verify.sh` with a cluster stanza (multi-node smoke). Gate: `mix test` exits 0; `verify.sh` exits 0 and prints "ALL GATES PASSED".
