-- INTERMEDIATE: only rows that staging labelled VALID, merged (insert new / update changed) on event_id
{{ config(
    materialized         = 'incremental',
    incremental_strategy = 'merge',
    unique_key           = 'event_id'
) }}

select * exclude (dq_status, reject_reason)
from {{ ref('stg_hotel_operations') }}
where dq_status = 'VALID'
{% if is_incremental() %}
  -- later runs: only rows loaded since the last merge
  and _load_ts >= (select max(_load_ts) from {{ this }})
{% endif %}
