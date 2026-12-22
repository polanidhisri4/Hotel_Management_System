{# SCD Type 2 on hotel attributes (name / city changes) #}
{% snapshot snap_hotel %}
{{ config(
    target_schema = 'snapshots',
    unique_key    = 'hotel_id',
    strategy      = 'check',
    check_cols    = ['hotel_name', 'city']
) }}

select hotel_id, hotel_name, city, updated_at
from {{ ref('int_reservation_booking') }}
qualify row_number() over (partition by hotel_id order by updated_at desc) = 1
{% endsnapshot %}
