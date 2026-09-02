# ADR 007: GitHub Actions CI for dbt, shared schema (no CI-isolated environment)

## Status
Accepted

## Context
The project has so far been run manually via Snowsight's native
Workspaces ("dbt Projects on Snowflake"). Phase 7 adds automated CI so
that a breaking model change or failing test is caught on push, not
only when someone remembers to click Run in Snowsight.

## Decision
A GitHub Actions workflow (`.github/workflows/dbt_ci.yml`) installs
`dbt-snowflake` and runs `dbt build` (models + tests) on every push to
`main` that touches `ecomm_insights/`. Credentials are stored as GitHub
Actions repository secrets (`SNOWFLAKE_ACCOUNT`, `SNOWFLAKE_USER`,
`SNOWFLAKE_PASSWORD`) rather than committed anywhere.

CI runs against the **same** `ECOMM_STAGING`/`ECOMM_ANALYTICS` databases
used for manual development - there is no separate CI/staging Snowflake
environment.

## Reasoning
- Password-based auth via GitHub Secrets is used here for simplicity on
  a single-developer trial-account project. A production setup would
  use key-pair authentication instead (`private_key_path` /
  `private_key_passphrase` in the profile) so no password sits in
  secrets storage at all - noted as the production upgrade path, not
  implemented here to keep trial-account setup friction low.
- CI reusing the same schemas as manual runs is a deliberate scope
  trade-off, not an oversight: a fully isolated CI environment would
  need its own trial account or a second set of databases/warehouses,
  which is disproportionate setup for a portfolio project with a single
  contributor. In a real team setting, this would be the first thing
  to change - CI should never run against the same objects a developer
  might be interactively working in.

## Trade-offs accepted
- A CI run and a manual Snowsight run could theoretically race against
  each other if both happen at once (unlikely in a single-developer
  project, but a real risk at team scale).
- No blue/green or dev/prod schema separation - CI's `dbt build`
  recreates the same tables/views a manual run would, meaning CI
  failures are visible in the "production" schema rather than an
  isolated one.

## Alternatives considered
- **dbt Cloud's built-in CI.** Rejected - GitHub Actions keeps
  everything in one place (Git repo) without an additional platform
  dependency, and demonstrates a more broadly transferable CI/CD skill
  (GitHub Actions patterns apply beyond dbt specifically).
- **A second Snowflake trial account purely for CI.** Rejected as
  disproportionate setup cost for a portfolio project; documented here
  as the correct production answer rather than silently skipped.