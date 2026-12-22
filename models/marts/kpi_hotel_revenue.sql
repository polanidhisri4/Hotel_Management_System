-- KPI 1: Net revenue and ADR (average daily rate) per hotel per month
select
    f.hotel_id,
    h.hotel_name,
    h.city,
    date_trunc('month', f.check_in_date)                         as booking_month,
    count(*)                                                     as total_bookings,
    sum(iff(f.is_completed, f.nights, 0))                        as nights_sold,
    sum(f.room_revenue)                                          as room_revenue,
    sum(f.service_revenue)                                       as service_revenue,
    sum(f.refund_amount)                                         as refund_amount,
    sum(f.net_revenue)                                           as net_revenue,
    round(sum(iff(f.is_completed, f.room_revenue, 0))
          / nullif(sum(iff(f.is_completed, f.nights, 0)), 0), 2) as adr
from {{ ref('fact_booking') }} f
join {{ ref('dim_hotel') }} h on f.hotel_id = h.hotel_id
group by 1, 2, 3, 4
