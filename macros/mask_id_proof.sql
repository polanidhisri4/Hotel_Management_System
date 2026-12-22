{# Keeps the last 4 characters, replaces the rest with X.  Usage: {{ mask_id_proof('id_proof_number') }} #}
{% macro mask_id_proof(column_name) -%}
    case
        when trim({{ column_name }}) is null then null
        else repeat('X', greatest(length(trim({{ column_name }})) - 4, 0)) || right(trim({{ column_name }}), 4)
    end
{%- endmacro %}
