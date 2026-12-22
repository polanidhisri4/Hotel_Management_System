{# Labels EVERY source row, so  source rows = VALID + DUPLICATE + INVALID  (nothing is dropped in staging).
   INVALID   = failed a validation rule (reject_reason is filled)
   VALID     = passed validation AND is the latest version of its key
   DUPLICATE = passed validation but an exact copy / older version of a key (a newer valid row exists)
   Usage (last select of a staging model): {{ dq_status('booking_id') }} as dq_status #}
{% macro dq_status(key_column) -%}
    case
        when reject_reason is not null then 'INVALID'
        when row_number() over (
                 partition by {{ key_column }}, (reject_reason is null)
                 order by updated_at desc, _load_ts desc, _file_row_number desc
             ) = 1 then 'VALID'
        else 'DUPLICATE'
    end
{%- endmacro %}
