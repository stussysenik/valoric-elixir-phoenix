# Tasks: M2 — Many Agents, One Tenant

- [ ] 1. **Tool sandbox.** Create `Valoric.Tools.Sandbox` — a `Task.Supervisor` that runs tool calls in isolated processes with timeout enforcement. Test: tool completes, tool times out, tool crashes.
- [ ] 2. **Cost tracking.** Add `Valoric.Runtime.record_spend/3` to accumulate cost per agent. Integrate with the agent GenServer. Test: spend accumulates, budget ceiling triggers pause.
- [ ] 3. **Batch spawning.** Implement `Valoric.Runtime.start_batch/1` for starting multiple agents. Test: batch start 10, batch start with invalid def.
- [ ] 4. **Agent list filtering.** Enhance `Valoric.Runtime.list_agents/1` with state filter. Test: filter by :idle, filter by :running.
- [ ] 5. **Cerebras HTTP integration.** Wire the Cerebras adapter to make real HTTP calls via Req. Test: live call with key, missing key returns error.
- [ ] 6. **Dashboard fleet view.** Update `ValoricWeb.PageLive` to subscribe to agent events and display real-time fleet status. Test: agent appears on state change.
- [ ] 7. **Provider failover.** Verify the gateway falls through from Cerebras → Anthropic → OpenAI → Stub. Test: all providers down returns stub response.
