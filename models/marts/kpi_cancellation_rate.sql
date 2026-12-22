-- KPI 2: Cancellation + no-show rate per hotel and booking channel
select
    f.hotel_id,
    h.hotel_name,
    f.booking_channel,
    count(*)                                                       as total_bookings,
    count_if(f.is_cancelled)                                       as cancelled_bookings,
    count_if(f.is_no_show)                                         as no_show_bookings,
    {{ pct('count_if(f.is_cancelled or f.is_no_show)', 'count(*)') }} as cancellation_rate_pct
from {{ ref('fact_booking') }} f
join {{ ref('dim_hotel') }} h on f.hotel_id = h.hotel_id
group by 1, 2, 3
