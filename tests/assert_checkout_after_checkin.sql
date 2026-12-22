-- TEST 2: no booking in the fact may have check-out on/before check-in, or a non-positive rate
select booking_id, check_in_date, check_out_date, room_rate
from {{ ref('fact_booking') }}
where check_out_date <= check_in_date
   or room_rate <= 0
