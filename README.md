## Cost Governance

The project uses a Snowflake Resource Monitor to prevent uncontrolled
warehouse consumption during development.

- Trial allocation: 400 credits
- Resource Monitor quota: 320 credits
- Guardrail: 80% of trial allocation
- Warning notification: 288 credits (90% of guardrail)
- Warehouse suspension: 320 credits
- Monitor frequency: NEVER — no automatic quota reset

This ensures development workloads cannot unintentionally consume the
entire Snowflake trial allocation.
