# M3 — Multi-Tenancy Specification

## ADDED Requirements

### Requirement: Tenant supervisor isolation

Each tenant SHALL have its own supervisor subtree. Agents from Tenant A cannot affect agents from Tenant B.

#### Scenario: Two tenants run agents independently
- **GIVEN** Tenant A with 3 agents and Tenant B with 2 agents
- **WHEN** I list agents for Tenant A
- **THEN** I see only Tenant A's 3 agents

#### Scenario: Tenant A crashes, Tenant B unaffected
- **GIVEN** Tenant A and Tenant B both running agents
- **WHEN** Tenant A's supervisor crashes
- **THEN** Tenant B's agents continue running
- **AND** Tenant A's agents are restarted by the dynamic supervisor

### Requirement: Resource quotas per tenant

Each tenant SHALL have configurable resource quotas. When a tenant exceeds its quota, new agent starts are rejected and existing agents are paused.

#### Scenario: Agent count quota
- **GIVEN** Tenant A with `max_agents: 5`
- **WHEN** I try to start a 6th agent
- **THEN** the start is rejected with `{:error, :quota_exceeded}`

#### Scenario: Budget quota
- **GIVEN** Tenant A with `max_dollars_per_day: 10.0`
- **WHEN** the tenant's agents collectively spend $10.0
- **THEN** all agents are paused
- **AND** the tenant cannot start new agents until the budget resets

### Requirement: Billing attribution

Every LLM call SHALL record the `tenant_id` for cost attribution. The REST API SHALL provide a cost breakdown per tenant.

#### Scenario: Cost attribution
- **GIVEN** Tenant A running agents
- **WHEN** an agent makes an LLM call costing $0.02
- **THEN** the cost is attributed to Tenant A

#### Scenario: Tenant cost endpoint
- **GIVEN** Tenant A with accumulated costs
- **WHEN** I call `GET /api/v1/tenants/:id/costs`
- **THEN** I see the total spend for that tenant

### Requirement: Tenant CRUD via REST

The REST API SHALL support creating and reading tenants.

#### Scenario: Create tenant
- **GIVEN** a POST to `/api/v1/tenants` with `{"name": "acme-corp"}`
- **WHEN** the handler runs
- **THEN** it returns `201` with a tenant ULID and the name

#### Scenario: Read tenant
- **GIVEN** an existing tenant
- **WHEN** I call `GET /api/v1/tenants/:id`
- **THEN** I see the tenant's status and quota usage
