# Tasks: M3 — Multi-Tenancy

- [ ] 1. **Tenant supervisor.** Create `Valoric.Tenants.TenantSupervisor` — a per-tenant supervisor subtree. Test: two tenants' agents are isolated.
- [ ] 2. **Tenant registry.** Create `Valoric.Tenants.Registry` — tracks active tenants. Test: register tenant, lookup by ID.
- [ ] 3. **Resource quotas.** Create `Valoric.Tenants.Quota` — per-tenant limits enforcement. Test: quota exceeded rejects new agents.
- [ ] 4. **Billing attribution.** Add `tenant_id` to cost records. Test: costs are attributed correctly.
- [ ] 5. **REST API.** Full tenant CRUD endpoints. Test: create, read, list costs.
- [ ] 6. **Crash isolation test.** Kill one tenant's supervisor, verify the other is unaffected.
