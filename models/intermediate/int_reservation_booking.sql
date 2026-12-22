-- INTERMEDIATE: only rows that staging labelled VALID, merged (insert new / update changed) on booking_id
{{ config(
    materialized         = 'incremental',
    incremental_strategy = 'merge',
    unique_key           = 'booking_id'
) }}

select * exclude (dq_status, reject_reason)
from {{ ref('stg_reservation_booking') }}
where dq_status = 'VALID'
{% if is_incremental() %}
  -- later runs: only rows loaded since the last merge
  and _load_ts >= (select max(_load_ts) from {{ this }})
{% endif %}
