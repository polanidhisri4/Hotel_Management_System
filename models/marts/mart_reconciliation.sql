-- RECONCILIATION after MARTS: intermediate -> fact / dims. One row per check.
-- WARN (not FAIL) = information only, e.g. payments for bookings that do not exist.
with checks as (
    select 'fact_booking rows = int bookings' as check_name,
           (select count(*) from {{ ref('int_reservation_booking') }}) as expected,
           (select count(*) from {{ ref('fact_booking') }})            as actual,
           'FAIL' as severity
    union all
    select 'dim_customer rows = distinct customers in int bookings',
           (select count(distinct customer_id) from {{ ref('int_reservation_booking') }}),
           (select count(*) from {{ ref('dim_customer') }}), 'FAIL'
    union all
    select 'dim_hotel rows = distinct hotels in int bookings',
           (select count(distinct hotel_id) from {{ ref('int_reservation_booking') }}),
           (select count(*) from {{ ref('dim_hotel') }}), 'FAIL'
    union all
    select 'dim_room rows = distinct rooms in int bookings + int operations',
           (select count(*) from (select room_key from {{ ref('int_reservation_booking') }}
                                  union
                                  select room_key from {{ ref('int_hotel_operations') }})),
           (select count(*) from {{ ref('dim_room') }}), 'FAIL'
    union all
    select 'fact_booking net_revenue = successful payments - refunds in int',
           (select coalesce(sum(case
                    when transaction_type in ('ROOM_PAYMENT','SERVICE_CHARGE') and payment_status = 'SUCCESS' then amount
                    when transaction_type = 'REFUND' and payment_status = 'REFUNDED' then amount
                    else 0 end), 0)
            from {{ ref('int_revenue_finance') }}
            where booking_id in (select booking_id from {{ ref('fact_booking') }})),
           (select coalesce(sum(net_revenue), 0) from {{ ref('fact_booking') }}), 'FAIL'
    union all
    select 'int payments whose booking is not in the fact (orphans)',
           0,
           (select count(*) from {{ ref('int_revenue_finance') }}
            where booking_id not in (select booking_id from {{ ref('fact_booking') }})), 'WARN'
)
select check_name, expected, actual, actual - expected as diff,
       iff(actual = expected, 'PASS', severity) as status
from checks
