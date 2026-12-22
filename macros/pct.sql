{# Percentage with divide-by-zero protection.  Usage: {{ pct('count_if(x)', 'count(*)') }} #}
{% macro pct(numerator, denominator) -%}
    round(100 * ({{ numerator }}) / nullif(({{ denominator }}), 0), 2)
{%- endmacro %}
