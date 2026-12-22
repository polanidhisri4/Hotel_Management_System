{# SCD Type 2 on customer attributes. A new version row is written only when one of check_cols changes.
   dbt adds: dbt_scd_id, dbt_valid_from, dbt_valid_to (NULL = current version). #}
{% snapshot snap_customer %}
{{ config(
    target_schema = 'snapshots',
    unique_key    = 'customer_id',
    strategy      = 'check',
    check_cols    = ['customer_name', 'customer_email', 'customer_phone',
                     'id_proof_type', 'id_proof_number_masked', 'id_proof_verification_status']
) }}

select
    customer_id, customer_name, customer_email, customer_phone,
    id_proof_type, id_proof_number_masked, id_proof_verification_status
from {{ ref('int_reservation_booking') }}
qualify row_number() over (partition by customer_id order by updated_at desc) = 1
{% endsnapshot %}
