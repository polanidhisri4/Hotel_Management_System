-- ONE fact table. Grain = one row per booking.
-- Payments are summed up to the booking, so revenue and bookings share the same grain.

with bookings as (
    select * from {{ ref('int_reservation_booking') }}
),

payments as (
    select
        booking_id,
        sum(iff(transaction_type = 'ROOM_PAYMENT'   and payment_status = 'SUCCESS',  amount, 0)) as room_revenue,
        sum(iff(transaction_type = 'SERVICE_CHARGE' and payment_status = 'SUCCESS',  amount, 0)) as service_revenue,
        sum(iff(transaction_type = 'REFUND'         and payment_status = 'REFUNDED', -amount, 0)) as refund_amount
    from {{ ref('int_revenue_finance') }}
    group by booking_id
)

select
    b.booking_id,
    b.customer_id,
    b.hotel_id,
    b.room_key,
    b.check_in                                         as check_in_date,
    b.check_out                                        as check_out_date,
    b.booking_status,
    b.booking_channel,
    b.room_rate,
    b.guest_count,
    datediff('day', b.check_in, b.check_out)           as nights,
    b.room_rate * datediff('day', b.check_in, b.check_out) as expected_room_revenue,
    coalesce(p.room_revenue, 0)                        as room_revenue,
    coalesce(p.service_revenue, 0)                     as service_revenue,
    coalesce(p.refund_amount, 0)                       as refund_amount,
    coalesce(p.room_revenue, 0) + coalesce(p.service_revenue, 0) - coalesce(p.refund_amount, 0) as net_revenue,
    (b.booking_status = 'Checked Out')                 as is_completed,
    (b.booking_status = 'Cancelled')                   as is_cancelled,
    (b.booking_status = 'No Show')                     as is_no_show
from bookings b
left join payments p on b.booking_id = p.booking_id
