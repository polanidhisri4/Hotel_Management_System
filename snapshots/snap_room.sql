{# SCD Type 2 on ROOM TYPE (e.g. Standard -> Deluxe after an upgrade / renovation).
   Only room_type is tracked: a new version row is written only when it changes. #}
{% snapshot snap_room %}
{{ config(
    target_schema = 'snapshots',
    unique_key    = 'room_key',
    strategy      = 'check',
    check_cols    = ['room_type']
) }}

select room_key, hotel_id, room_type
from {{ ref('int_reservation_booking') }}
qualify row_number() over (partition by room_key order by updated_at desc) = 1
{% endsnapshot %}
