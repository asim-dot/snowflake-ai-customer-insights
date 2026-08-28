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

## Snowflake Foundation

The initial Snowflake environment includes:

- Dedicated warehouses for ingestion, transformation, AI, and application workloads
- Medallion-style database and schema structure
- Raw Olist data landing tables
- CSV file format and staging configuration
- Initial data ingestion using `COPY INTO`
- Streams and Tasks for incremental processing
- Resource Monitor for credit protection

## Development Approach

The project is being developed incrementally, with each major implementation step committed separately to GitHub.

This keeps the development history clear and demonstrates an engineering workflow rather than a single final-state submission.

## Project Status

🚧 In development
