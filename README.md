# AI-Enriched Customer Insights Platform (Snowflake)

An end-to-end data engineering portfolio project on Snowflake: automated
ingestion, dbt transformations, Dynamic Tables, and AI-driven review
enrichment (sentiment, classification, search) — built entirely on
Snowflake's free trial, using native "dbt Projects on Snowflake"
(no local dbt install required).

## Problem statement

E-commerce platforms generate two kinds of data that rarely get connected:
structured transactional data (orders, payments, products) and unstructured
customer feedback (reviews). This project builds a pipeline that ingests
both, transforms the structured side with dbt, and enriches the
unstructured side with AI-driven sentiment/classification/search —
without leaving the warehouse or standing up a separate ML pipeline.

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
(Kaggle) — ~99k orders, customers, products, payments, and reviews.
See `data/README.md` for which specific files this project uses.

## Architecture

![Architecture diagram](docs/architecture.png)

```
Kaggle CSVs
  -> Snowflake internal stage (@raw_stage)
  -> RAW landing tables (COPY INTO)
  -> Stream + Task (incremental change tracking on orders)
  -> dbt models: staging -> intermediate -> marts (medallion layers)
  -> Dynamic Table (monthly_revenue) for near-real-time refresh
  -> Snowpark Python AI enrichment (sentiment, classification) on review text
  -> TF-IDF search procedure over reviews (Cortex Search substitute)
  -> RBAC, dynamic masking, row access policy
  -> Streamlit-in-Snowflake app: 4 tabs, live search
  -> GitHub Actions CI: dbt build + test on every push
```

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
- [x] **Phase 4 — AI enrichment**: sentiment scoring and rule-based
      category classification on Portuguese review text via a
      **dbt Python (Snowpark) model** - not Cortex AI, which is
      restricted on this trial account without a payment method.
      Semantic search implemented as a **TF-IDF + cosine similarity**
      Python stored procedure, documented as a deliberate substitute
      for Cortex Search. Full reasoning in
      `docs/adr_004_cortex_unavailable_snowpark_pivot.md`.
- [x] **Phase 5 — Governance & security**: 3 least-privilege RBAC roles
      (DE_ADMIN, ANALYST_READONLY, AI_SERVICE_ROLE), dynamic data masking
      on `customer_unique_id`, and a regional row access policy on
      `customer_summary` - with a dbt post-hook to persist both policies
      across every `dbt run` (which would otherwise silently drop them
      via `CREATE OR REPLACE TABLE`). Full reasoning in
      `docs/adr_005_governance.md`.
- [x] **Phase 6 — Streamlit-in-Snowflake app**: 4-tab app (Revenue
      Overview, Product Performance, Customer Sentiment, Review Search)
      querying the marts/ai_enriched schemas live, including a working
      search box wired to the TF-IDF procedure. Created via warehouse
      runtime rather than the newer container runtime default - see
      `docs/adr_006_streamlit_warehouse_runtime.md`.
- [x] **Phase 7 — CI/CD & polish**: GitHub Actions workflow runs
      `dbt build` (models + tests) against Snowflake on every push to
      `main` - see `.github/workflows/dbt_ci.yml` and
      `docs/adr_007_ci_cd.md` for the CI approach and trade-offs.
      Architecture diagram above. Demo video: [add link once recorded].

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
- **Snowpark Python instead of Cortex AI for enrichment** — Cortex AI
  Functions (SENTIMENT, COMPLETE, Cortex Search) are restricted on
  trial accounts without a payment method. Rather than adding a card
  or dropping the AI layer, the enrichment was rebuilt with Snowpark
  Python: a curated Portuguese sentiment lexicon for scoring, rule-based
  keyword classification, and a TF-IDF + cosine similarity search
  procedure in place of Cortex Search. Full reasoning, including the
  honest limitations of this substitution (lexical vs. true semantic
  matching), in `docs/adr_004_cortex_unavailable_snowpark_pivot.md`.
- **Governance policies reapplied via dbt post-hook** — `dbt run`'s
  `CREATE OR REPLACE TABLE` silently drops masking/row access policies
  attached to a table; a post-hook on `customer_summary` reapplies both
  automatically after every run. See `docs/adr_005_governance.md`.
- **Warehouse runtime (not container) for the Streamlit app** — avoids
  provisioning a compute pool for an app with no requirements that
  need it. See `docs/adr_006_streamlit_warehouse_runtime.md`.
- **CI shares the same Snowflake schemas as manual development**
  (no isolated CI environment) — a deliberate scope trade-off for a
  single-developer trial-account project, documented (not hidden) in
  `docs/adr_007_ci_cd.md` along with the production alternative.

## Known data-quality findings

- **789 duplicate `review_id`s** discovered in the raw Olist reviews
  dataset via a dbt uniqueness test. Downgraded from error to warning
  severity rather than silently deduplicating — deduplication logic
  is a deliberate downstream design decision, not something to hide
  inside a passing test suite.

## Known limitations

- The TF-IDF search procedure matches on lexical/keyword similarity,
  not learned semantic meaning — a query like "atraso" won't surface
  a review that only says "chegou depois do prazo" with no shared
  keywords, unlike true embedding-based search (Cortex Search).
- The TF-IDF matrix is rebuilt on every search call rather than
  cached/precomputed - fine at this dataset's scale (~99k reviews),
  but a real limitation at larger scale.
- Sentiment/classification use a small hand-curated Portuguese lexicon,
  not a trained model - less nuanced than an LLM (e.g. sarcasm and
  mixed sentiment within one review are handled poorly).
- CI runs against the same schemas used for manual development rather
  than an isolated environment - see `docs/adr_007_ci_cd.md`.

## Tech stack

Snowflake (warehouses, Dynamic Tables, Streams & Tasks, Snowpark Python,
Streamlit-in-Snowflake, RBAC/masking/row access policies), dbt (via
native Snowsight Workspaces — dbt-snowflake 1.9, including dbt Python
models), scikit-learn/pandas (via Snowflake's Anaconda channel),
GitHub Actions, Git/GitHub.

## Project structure

```
.
|-- .github/workflows/       # CI: dbt build + test on push
|-- ecomm_insights/          # dbt project
|   |-- dbt_project.yml
|   |-- profiles.yml         # no credentials - see note below
|   |-- macros/
|   |-- streamlit_app/       # app.py - the Streamlit-in-Snowflake app
|   `-- models/
|       |-- staging/
|       |-- intermediate/
|       |-- marts/
|       `-- ai_enriched/     # Snowpark Python sentiment/classification model
|-- sql/                     # raw setup, ingestion, Streams/Tasks, search procedure, RBAC/governance
|-- docs/                    # ADRs and architecture diagram
`-- data/                    # dataset source info (no CSVs committed)
```

## How to run

1. Create a Snowflake trial account.
2. Run the SQL files in `sql/` in numeric order (`00` through `11`).
3. Download the dataset (see `data/README.md`), upload the required
   CSVs to the `@raw_stage` internal stage via Snowsight, then run
   the load scripts in `sql/`.
4. In Snowsight, open Workspaces, create a workspace from this Git
   repository, then open `ecomm_insights/dbt_project.yml` and run
   `dbt run` / `dbt test` from the command panel — no local dbt
   install needed.
5. Try the search procedure:
   `CALL ECOMM_ANALYTICS.AI_ENRICHED.search_reviews('atraso na entrega', 10);`
6. Open the Streamlit app via Snowsight's Projects → Streamlit menu.
7. For CI: add `SNOWFLAKE_ACCOUNT`, `SNOWFLAKE_USER`, `SNOWFLAKE_PASSWORD`
   as GitHub Actions repository secrets - every push to `main` under
   `ecomm_insights/` then runs `dbt build` automatically.

## Author

Mohammed Asim
