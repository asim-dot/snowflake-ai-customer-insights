# ADR 003: Dynamic Table for monthly_revenue, plain dbt tables for other marts

## Status
Accepted

## Context
Three marts exist: `customer_summary`, `product_performance`, `monthly_revenue`.
All three could be built as plain dbt tables (rebuilt fully on every `dbt run`),
Dynamic Tables (Snowflake-managed incremental refresh on a target lag), or
manually-built Streams + Tasks (as done in Phase 1 for raw `orders` ingestion).

## Decision
`monthly_revenue` is materialized as a **Dynamic Table** with
`target_lag = '1 hour'`. `customer_summary` and `product_performance`
remain plain dbt tables, rebuilt on each `dbt run`.

## Reasoning

**Why Dynamic Table for monthly_revenue:**
- It's a time-series rollup that benefits from staying fresh continuously
  as new orders land, without someone needing to remember to run dbt.
- Snowflake manages the underlying Stream/Task-equivalent machinery
  automatically - this is a lower-maintenance, higher-leverage version
  of the manual Stream+Task pattern built in Phase 1 for raw ingestion.
- The aggregation (group by month) is a relatively light incremental
  computation, so a 1-hour target lag is achievable without excessive
  warehouse cost.

**Why plain dbt tables for the other two marts:**
- `customer_summary` and `product_performance` are queried primarily by
  the Streamlit app (Phase 6) on-demand, not on a continuous freshness
  requirement - rebuilding them on a schedule via `dbt run` (or a Task
  wrapping `dbt run`, see Phase 1's process_new_orders Task) is simpler
  to reason about and cheaper than paying for continuous incremental
  maintenance on tables that don't need minute-level freshness.
- Keeping some models as plain tables also demonstrates deliberate
  materialization choice rather than defaulting every model to the
  newest feature - using Dynamic Tables everywhere would be over-
  engineering for models that don't need it.

## Trade-offs accepted
- Dynamic Table refresh consumes warehouse credits on its own schedule,
  independent of when `dbt run` is manually triggered - monitored via
  the account-level resource monitor already in place.
- If `monthly_revenue`'s logic needs to change, the Dynamic Table must
  be recreated (or altered) rather than simply relying on the next
  `dbt run` to pick up changes trivially - a minor operational cost
  accepted for the freshness benefit.

## Alternatives considered
- **Manual Stream + Task on int_order_facts**, mirroring the Phase 1
  pattern exactly. Rejected for this mart specifically because it
  would duplicate logic Snowflake already automates via Dynamic
  Tables - useful to know how to build manually (Phase 1 proves that
  understanding), but not worth hand-rolling twice in one project.
- **Dynamic Table for all three marts.** Rejected - see reasoning above
  on deliberate materialization choice per model's actual freshness need.