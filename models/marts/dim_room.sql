-- Room dimension + a small "operations health" summary (maintenance / housekeeping),
-- so we can keep ONE fact table.

with booking_rooms as (
    select room_key, hotel_id, room_type
    from {{ ref('int_reservation_booking') }}
    qualify row_number() over (partition by room_key order by updated_at desc) = 1
),

ops_rooms as (
    select distinct room_key, hotel_id from {{ ref('int_hotel_operations') }}
),

all_rooms as (
    select room_key, hotel_id from booking_rooms
    union
    select room_key, hotel_id from ops_rooms
),

ops_summary as (
    select
        room_key,
        count_if(event_type = 'MAINTENANCE')                                      as maintenance_events,
        count_if(event_type = 'MAINTENANCE' and status in ('OPEN','IN_PROGRESS')) as open_maintenance_events,
        sum(iff(event_type = 'MAINTENANCE', coalesce(actual_cost, 0), 0))         as maintenance_actual_cost,
        sum(iff(event_type = 'MAINTENANCE' and actual_cost is not null, estimated_cost, 0)) as maintenance_estimated_cost,
        count_if(event_type = 'HOUSEKEEPING')                                     as housekeeping_tasks,
        count_if(event_type = 'HOUSEKEEPING' and status in ('PENDING','IN_PROGRESS')) as pending_housekeeping_tasks
    from {{ ref('int_hotel_operations') }}
    group by room_key
)

select
    r.room_key,
    r.hotel_id,
    coalesce(b.room_type, 'Unknown')            as room_type,
    coalesce(o.maintenance_events, 0)           as maintenance_events,
    coalesce(o.open_maintenance_events, 0)      as open_maintenance_events,
    coalesce(o.maintenance_actual_cost, 0)      as maintenance_actual_cost,
    coalesce(o.maintenance_estimated_cost, 0)   as maintenance_estimated_cost,
    coalesce(o.housekeeping_tasks, 0)           as housekeeping_tasks,
    coalesce(o.pending_housekeeping_tasks, 0)   as pending_housekeeping_tasks
from all_rooms r
left join booking_rooms b on r.room_key = b.room_key
left join ops_summary   o on r.room_key = o.room_key
