-- Why were rows rejected? (the counts add up to invalid_rows in stg_reconciliation)
select 'reservation' as module, reject_reason, count(*) as rejected_rows
from {{ ref('stg_reservation_booking') }} where dq_status = 'INVALID' group by reject_reason
union all
select 'revenue', reject_reason, count(*)
from {{ ref('stg_revenue_finance') }} where dq_status = 'INVALID' group by reject_reason
union all
select 'operations', reject_reason, count(*)
from {{ ref('stg_hotel_operations') }} where dq_status = 'INVALID' group by reject_reason
