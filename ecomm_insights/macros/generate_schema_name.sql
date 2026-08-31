{#
  Overrides dbt's default generate_schema_name behavior.
  By default, dbt concatenates the profile's target schema with any
  custom schema set in dbt_project.yml (e.g. STAGING_marts). This
  macro makes a custom schema fully replace the default instead,
  giving clean schema names like MARTS instead of STAGING_marts.
#}

{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- set default_schema = target.schema -%}
    {%- if custom_schema_name is none -%}
        {{ default_schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}