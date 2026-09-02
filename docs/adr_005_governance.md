# ADR 005: Governance via RBAC, masking, and row access - and why post-hooks matter

## Status
Accepted

## Context
Phase 5 adds least-privilege RBAC roles, a dynamic masking policy on
`customer_unique_id`, and a row access policy simulating regional
analyst access on `customer_summary`. All prior work ran under
SYSADMIN/ACCOUNTADMIN for setup convenience - this phase introduces
the roles a real team would actually use day to day.

A real operational problem surfaced while building this: `customer_summary`
is a dbt model materialized as `table`, which means every `dbt run`
executes `CREATE OR REPLACE TABLE` under the hood. That silently drops
any masking policy or row access policy attached to the table, since
those are attached to the physical table object, not preserved across
a full recreate.

## Decision
Two things:
1. Roles, masking policy, and row access policy are created via plain
   SQL (`sql/08`, `sql/09`, `sql/10`) rather than inside the dbt
   project, since RBAC and Snowflake governance objects aren't
   naturally dbt models.
2. A **dbt post-hook** is added to the `customer_summary` model config
   so the masking policy and row access policy are reapplied
   automatically after every `dbt run`, instead of relying on someone
   remembering to rerun the governance SQL manually.

```yaml
# in dbt_project.yml, under models: ecomm_insights: marts:
customer_summary:
  +post-hook:
    - "ALTER TABLE {{ this }} MODIFY COLUMN customer_unique_id SET MASKING POLICY mask_customer_unique_id"
    - "ALTER TABLE {{ this }} ADD ROW ACCESS POLICY regional_access ON (customer_state)"
```

## Reasoning
- Discovering that dbt's `CREATE OR REPLACE TABLE` silently strips
  governance policies is exactly the kind of gap that's easy to miss
  in a demo and painful in production - a masking policy that "worked
  when I set it up" but silently stops applying after the next
  scheduled dbt run is a real, subtle risk. Catching and documenting
  it here is more valuable than hiding it behind a policy that only
  worked once.
- A mapping table (`role_region_map`) for the row access policy rather
  than hardcoding region logic into the policy itself means adding a
  new regional role is an `INSERT`, not a policy rewrite - a more
  maintainable pattern for a real team with multiple regions.

## Trade-offs accepted
- The post-hook re-runs `ALTER TABLE ... SET MASKING POLICY` on every
  single `dbt run`, even when nothing changed - a minor redundant
  operation, acceptable given how cheap the ALTER statement itself is
  compared to the cost of a silently-unprotected column.
- `ANALYST_READONLY` is scoped to a single hardcoded region (SP) in
  this demo rather than one role per region, since this is a
  single-account portfolio project rather than a real multi-analyst
  team - documented as a simplification, not a real design recommendation.

## Alternatives considered
- **Apply policies via a dbt `on-run-end` hook at the project level**
  instead of per-model. Rejected for this project - a per-model
  post-hook keeps the governance logic colocated with the specific
  model it protects, easier to reason about when reading `customer_summary`'s
  config in isolation.
- **Materialize customer_summary as a view instead of a table**, which
  would avoid the CREATE OR REPLACE problem entirely. Rejected - views
  don't support masking/row access policies applied at the view level
  the same way, and a table materialization was already chosen for
  query performance reasons the app (Phase 6) benefits from.