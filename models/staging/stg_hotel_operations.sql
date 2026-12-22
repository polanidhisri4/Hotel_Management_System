-- STAGING: flatten json -> validate -> label every row (VALID / DUPLICATE / INVALID)
-- MAINTENANCE and HOUSEKEEPING share one table; columns that do not apply stay NULL.

with source as (
    select * from {{ source('bronze', 'hotel_operations') }}
),

typed as (
    select
        raw_data:event_id::string                                   as event_id,
        upper(raw_data:event_type::string)                          as event_type,
        raw_data:hotel_id::string                                   as hotel_id,
        raw_data:room_id::string                                    as room_key,
        raw_data:details:task::string                               as task,
        raw_data:details:issue_type::string                         as issue_type,
        upper(raw_data:details:priority::string)                    as priority,
        upper(coalesce(raw_data:details:maintenance_status::string,
                       raw_data:details:task_status::string))       as status,
        raw_data:details:assigned_staff::string                     as assigned_staff,
        try_to_number(raw_data:details:estimated_cost::string, 12, 2) as estimated_cost,
        try_to_number(raw_data:details:actual_cost::string, 12, 2)    as actual_cost,
        try_to_timestamp(raw_data:details:completed_at::string)     as completed_at,
        try_to_timestamp(raw_data:created_at::string)               as created_at,
        try_to_timestamp(raw_data:updated_at::string)               as updated_at,
        _source_file, _file_row_number, _load_type, _load_ts
    from source
),

validated as (
    select
        *,
        case
            when event_id is null                                       then 'event_id missing'
            when updated_at is null                                     then 'updated_at invalid'
            when created_at is null                                     then 'created_at invalid'
            when not coalesce(event_type in ('MAINTENANCE','HOUSEKEEPING'), false)
                                                                        then 'unknown event_type'
            when hotel_id is null or room_key is null                   then 'hotel/room missing'
            when not coalesce(room_key rlike 'H[0-9]{3}-R[0-9]{3}', false) then 'room_id format invalid'
            when room_key not like hotel_id || '-%'                     then 'room does not belong to hotel'
            when not coalesce(priority in ('LOW','MEDIUM','HIGH','CRITICAL'), false)
                                                                        then 'priority invalid'
            when event_type = 'MAINTENANCE'
                 and not coalesce(status in ('OPEN','IN_PROGRESS','RESOLVED'), false)
                                                                        then 'maintenance status invalid'
            when event_type = 'HOUSEKEEPING'
                 and not coalesce(status in ('PENDING','IN_PROGRESS','DONE'), false)
                                                                        then 'housekeeping status invalid'
            when assigned_staff is null                                 then 'assigned_staff missing'
            when event_type = 'MAINTENANCE' and estimated_cost is null  then 'estimated_cost missing'
            when event_type = 'MAINTENANCE' and status = 'RESOLVED'
                 and (actual_cost is null or completed_at is null)      then 'resolved needs actual_cost and completed_at'
            when event_type = 'HOUSEKEEPING' and status = 'DONE' and completed_at is null
                                                                        then 'done task needs completed_at'
            when completed_at < created_at                              then 'completed before created'
            when estimated_cost < 0 or actual_cost < 0                  then 'cost negative'
        end as reject_reason
    from typed
)

select
    *,
    {{ dq_status('event_id') }} as dq_status
from validated
