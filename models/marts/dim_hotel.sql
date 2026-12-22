select hotel_id, hotel_name, city
from {{ ref('int_reservation_booking') }}
qualify row_number() over (partition by hotel_id order by updated_at desc) = 1
