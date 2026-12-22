-- RECONCILIATION after STAGING:  source rows = VALID + DUPLICATE + INVALID  (exact, per module)
-- Also checks that every valid row has its own key (dedupe worked).
with reservation as (
    select 'reservation' as module,
           (select count(*) from {{ source('bronze', 'reservation_booking') }}) as source_rows,
           count_if(dq_status = 'VALID')       as valid_rows,
           count_if(dq_status = 'DUPLICATE')   as duplicate_rows,
           count_if(dq_status = 'INVALID')     as invalid_rows,
           count(distinct iff(dq_status = 'VALID', booking_id, null)) as distinct_valid_keys
    from {{ ref('stg_reservation_booking') }}
),
revenue as (
    select 'revenue',
           (select count(*) from {{ source('bronze', 'revenue_finance') }}),
           count_if(dq_status = 'VALID'), count_if(dq_status = 'DUPLICATE'), count_if(dq_status = 'INVALID'),
           count(distinct iff(dq_status = 'VALID', transaction_id, null))
    from {{ ref('stg_revenue_finance') }}
),
operations as (
    select 'operations',
           (select count(*) from {{ source('bronze', 'hotel_operations') }}),
           count_if(dq_status = 'VALID'), count_if(dq_status = 'DUPLICATE'), count_if(dq_status = 'INVALID'),
           count(distinct iff(dq_status = 'VALID', event_id, null))
    from {{ ref('stg_hotel_operations') }}
),
all_modules as (
    select * from reservation union all select * from revenue union all select * from operations
)
select
    module, source_rows, valid_rows, duplicate_rows, invalid_rows,
    source_rows - (valid_rows + duplicate_rows + invalid_rows) as diff,
    distinct_valid_keys,
    iff(source_rows = valid_rows + duplicate_rows + invalid_rows
        and valid_rows = distinct_valid_keys, 'PASS', 'FAIL')  as status
from all_modules
