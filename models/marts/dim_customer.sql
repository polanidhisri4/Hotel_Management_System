-- only the MASKED id proof number reaches Power BI (privacy)
select
    customer_id, customer_name, customer_email, customer_phone,
    id_proof_type, id_proof_number_masked, id_proof_verification_status
from {{ ref('int_reservation_booking') }}
qualify row_number() over (partition by customer_id order by updated_at desc) = 1
