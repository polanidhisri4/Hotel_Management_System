-- RECONCILIATION after INTERMEDIATE:  staging VALID rows = rows merged into intermediate
with checks as (
    select 'reservation' as module,
           (select count(*) from {{ ref('stg_reservation_booking') }} where dq_status = 'VALID') as stg_valid_rows,
           (select count(*) from {{ ref('int_reservation_booking') }})                           as int_rows
    union all
    select 'revenue',
           (select count(*) from {{ ref('stg_revenue_finance') }} where dq_status = 'VALID'),
           (select count(*) from {{ ref('int_revenue_finance') }})
    union all
    select 'operations',
           (select count(*) from {{ ref('stg_hotel_operations') }} where dq_status = 'VALID'),
           (select count(*) from {{ ref('int_hotel_operations') }})
)
select module, stg_valid_rows, int_rows,
       int_rows - stg_valid_rows                          as diff,
       iff(stg_valid_rows = int_rows, 'PASS', 'FAIL')     as status
from checks
