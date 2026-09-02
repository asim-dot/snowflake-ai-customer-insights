# ADR 006: Warehouse runtime (not container runtime) for the Streamlit app

## Status
Accepted

## Context
Snowflake recently changed new Streamlit-in-Snowflake apps to default to
**container runtime**, which requires a compute pool. Creating the app
through the Git-linked Workspace's "Add new -> Streamlit App" flow only
offered a compute pool selector with no visible toggle back to the
simpler warehouse runtime, and no compute pool existed on this trial
account.

## Decision
Created the app via **Snowsight's Projects -> Streamlit -> + Streamlit App**
path instead of the Workspace's "Add new" flow. This path defaults to
warehouse runtime, requiring only an existing warehouse (`APP_WH`,
already provisioned in Phase 1) - no compute pool, no additional setup.

## Reasoning
- Container runtime exists for apps that need custom Python packages
  outside Snowflake's Anaconda channel, more compute, or longer-running
  processes. This app's needs (querying marts, calling a stored
  procedure, rendering charts) are well within what warehouse runtime
  supports.
- Provisioning a compute pool adds cost and complexity with no benefit
  for this app's actual requirements - the same "right-sized" reasoning
  applied to warehouse sizing in Phase 1 applies here too.

## Trade-offs accepted
- The app's source lives as a Snowflake-managed Streamlit object created
  through the UI, not deployed via the Git-linked Workspace CI-style flow
  used for the dbt project. The source code (`ecomm_insights/streamlit_app/app.py`)
  is still version-controlled in this repo; keeping the deployed app and
  the repo copy in sync going forward is a manual step rather than
  automatic, unlike the dbt project's Git-native deployment.
- If container runtime's capabilities are needed later (e.g. custom
  packages via `requirements.txt` outside Anaconda), the app would need
  to be recreated with `RUNTIME_NAME = 'SYSTEM$ST_CONTAINER_RUNTIME_PY3_11'`
  and a compute pool.

## Alternatives considered
- **Provision a compute pool and use container runtime.** Rejected -
  unnecessary cost/complexity for an app with no requirements that
  need it.
- **Force warehouse runtime via `CREATE STREAMLIT ... RUNTIME_NAME =
  'SYSTEM$WAREHOUSE_RUNTIME'` SQL**, staging the file manually. This
  was attempted first but added stage-management overhead; the
  Projects -> Streamlit UI path achieved the same result more directly.