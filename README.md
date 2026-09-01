# AI-Enriched Customer Insights Platform (Snowflake)

An end-to-end data engineering portfolio project on Snowflake: automated
ingestion, dbt transformations, Dynamic Tables, and (in progress) Cortex
AI enrichment + semantic search over customer feedback — built entirely
on Snowflake's free trial, using native "dbt Projects on Snowflake"
(no local dbt install required).

## Problem statement

E-commerce platforms generate two kinds of data that rarely get connected:
structured transactional data (orders, payments, products) and unstructured
customer feedback (reviews). This project builds a pipeline that ingests
both, transforms the structured side with dbt, and (from Phase 4 onward)
enriches the unstructured side with Snowflake Cortex AI — sentiment,
classification, and semantic search — without leaving the warehouse or
standing up a separate ML pipeline.

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
(Kaggle) — ~99k orders, customers, products, payments, and reviews.
See `data/README.md` for which specific files this project uses.

## Architecture

```
Kaggle CSVs
  -> Snowflake internal stage (@raw_stage)
  -> RAW landing tables (COPY INTO)
  -> Stream + Task (incremental change tracking on orders)
  -> dbt models: staging -> intermediate -> marts (medallion layers)
  -> Dynamic Table (monthly_revenue) for near-real-time refresh
  -> [Phase 4, in progress] Cortex AI enrichment on review text
  -> [Phase 6, planned] Streamlit-in-Snowflake app
```

*(Architecture diagram image to be added — see `docs/`)*

## Progress

- [x] **Phase 1 — Foundation & raw ingestion**: warehouses, databases,
      cost guardrail (account-level resource monitor), raw landing
      tables, Snowpipe-alternative bulk load, Stream + Task for
      incremental order processing (orders loaded in 3 batches to
      genuinely exercise the Stream, not just claim it works).
- [x] **Phase 2 — dbt transformation layer**: 12 models across
      staging/intermediate/marts, 25 passing tests + 1 documented
      warning (see Known data-quality findings below), run natively
      via Snowsight Workspaces ("dbt Projects on Snowflake" — no
      local dbt install).
- [x] **Phase 3 — Near-real-time layer**: `monthly_revenue` mart
      converted to a Snowflake Dynamic Table (1-hour target lag).
      See `docs/adr_003_dynamic_tables.md` for the materialization
      strategy and trade-offs across all three marts.
- [ ] **Phase 4 — Cortex AI enrichment**: sentiment, classification,
      summarization, and Cortex Search semantic search over review
      text (including in-warehouse translation from Portuguese via
      `TRANSLATE`).
- [ ] **Phase 5 — Governance & security**: RBAC roles, dynamic data
      masking, row access policies.
- [ ] **Phase 6 — Streamlit-in-Snowflake app**.
- [ ] **Phase 7 — CI/CD, polish, demo video**.

## Key design decisions

- **Bulk `COPY INTO` instead of Snowpipe** for the initial historical
  load — Snowpipe auto-ingest needs an external stage with cloud
  event notifications, which is unnecessary overhead for a one-time
  historical CSV dump rather than a continuous file feed.
- **Orders loaded in 3 date-based batches** rather than all at once,
  specifically so the Stream + Task built in Phase 1 would have real
  incremental data to process, not just code that theoretically
  supports incrementality.
- **Custom `generate_schema_name` macro** to prevent dbt's default
  behavior of prefixing custom schemas with the profile's target
  schema (which would otherwise produce `STAGING_marts` instead of
  the intended clean `MARTS`).
- **Mixed materialization strategy across marts** — one Dynamic Table,
  two plain dbt tables — chosen deliberately per model rather than
  defaulting everything to the newest feature. Full reasoning in
  `docs/adr_003_dynamic_tables.md`.

## Known data-quality findings

- **789 duplicate `review_id`s** discovered in the raw Olist reviews
  dataset via a dbt uniqueness test. Downgraded from error to warning
  severity rather than silently deduplicating — deduplication logic
  is a deliberate downstream design decision, not something to hide
  inside a passing test suite.

## Tech stack

Snowflake (warehouses, Dynamic Tables, Streams & Tasks, Cortex AI,
Streamlit-in-Snowflake), dbt (via native Snowsight Workspaces —
dbt-snowflake 1.9), Git/GitHub.

## Project structure

```
.
|-- ecomm_insights/          # dbt project
|   |-- dbt_project.yml
|   |-- profiles.yml         # no credentials - see note below
|   |-- macros/
|   `-- models/
|       |-- staging/
|       |-- intermediate/
|       `-- marts/
|-- sql/                     # raw setup, ingestion, Streams/Tasks
|-- docs/                    # ADRs and architecture notes
`-- data/                    # dataset source info (no CSVs committed)
```

## How to run

1. Create a Snowflake trial account.
2. Run the SQL files in `sql/` in numeric order (`00` through `05`).
3. Download the dataset (see `data/README.md`), upload the required
   CSVs to the `@raw_stage` internal stage via Snowsight, then run
   the load scripts in `sql/`.
4. In Snowsight, open Workspaces, create a workspace from this Git
   repository, then open `ecomm_insights/dbt_project.yml` and run
   `dbt run` / `dbt test` from the command panel — no local dbt
   install needed.

## Author

Built by Mohammed Asim
