# Design: Hackathon Demo

## Technical Design

### Architecture

```
ValoricDemo.Supervisor (:one_for_one)
├── ValoricDemo.Repo (Ecto + SQLite)
├── ValoricDemo.PubSub (Phoenix PubSub)
├── ValoricDemoWeb.Endpoint (Phoenix Endpoint)
└── ValoricDemo.AgentSupervisor (DynamicSupervisor)
    ├── ValoricDemo.Agent<support-triage> (GenServer, :transient)
    ├── ValoricDemo.Agent<code-reviewer> (GenServer, :transient)
    └── ValoricDemo.Agent<data-analyst> (GenServer, :transient)
```

### Key Design Decisions

1. **SQLite over Postgres**: Zero setup, no Docker, no `mix ecto.create`. The database is created automatically on first run.

2. **Single app over umbrella**: Fewer files, faster compilation, simpler mental model. The umbrella is the right choice for production, but for a hackathon demo, a single app is faster to build and easier to understand.

3. **DynamicSupervisor for agents**: Each agent is a supervised process. If an agent crashes, the supervisor restarts it automatically. The `:transient` restart strategy means agents are only restarted if they terminate abnormally (not on normal shutdown).

4. **PID-based agent lookup**: Instead of using a Registry (which adds complexity), agents are looked up via `DynamicSupervisor.which_children/1`. This is simpler and works reliably.

5. **Stub provider**: The demo uses a stub provider that returns canned responses. This means no API keys are needed, and the demo works offline.

6. **Tachyons + Alpine.js via CDN**: Zero build step, zero npm install. The CSS and JS are loaded from a CDN.

7. **LiveView for real-time UI**: The dashboard updates in real-time via Phoenix PubSub. No polling, no JavaScript frameworks.

### Data Flow

1. User opens dashboard → LiveView mounts → subscribes to PubSub → loads agents
2. User clicks "Deploy" → form submitted → `AgentSupervisor.start_agent/1` → agent process started → PubSub broadcast → dashboard updates
3. User types prompt → form submitted → `Agent.process_prompt/2` → stub provider returns response → spend tracked → PubSub broadcast → dashboard updates
4. User clicks "Boom" → `Agent.crash/1` → agent process crashes → supervisor restarts → PubSub broadcast → dashboard updates

### Limitations (Known, Acceptable for Demo)

- No multi-tenancy (Milestone 3)
- No real LLM provider (stub only)
- No Valoric Lisp compiler (moat — save for v2)
- No clustering (Milestone 5)
- No persistence of agent state across restarts (agents are in-memory)

### Security Considerations

- The demo uses a hardcoded `secret_key_base` for development. In production, this should be set via environment variable.
- No authentication or authorization. In production, this should be added.
- The "Boom" button is for demo purposes only and should be removed in production.

### Performance Characteristics

- Agent startup: <10ms
- Agent restart after crash: <100ms
- Dashboard update latency: <5ms (via PubSub)
- Memory per agent: ~2KB (GenServer state)
- Max agents per node: ~100,000 (BEAM process limit)

### Future Work

- Add real LLM providers (Anthropic, OpenAI, Gemini)
- Add multi-tenancy with per-tenant supervisors
- Add Valoric Lisp → Elixir compiler
- Add clustering with libcluster
- Add durable workflows with event sourcing
- Add authentication and authorization
