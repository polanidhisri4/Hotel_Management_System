-- STAGING: clean types -> validate -> label every row (VALID / DUPLICATE / INVALID)

with source as (
    select * from {{ source('bronze', 'revenue_finance') }}
),

typed as (
    select
        trim(transaction_id)                  as transaction_id,
        trim(booking_id)                      as booking_id,
        upper(trim(transaction_type))         as transaction_type,
        trim(payment_method)                  as payment_method,
        try_to_number(amount, 12, 2)          as amount,
        upper(trim(payment_status))           as payment_status,
        try_to_date(transaction_date)         as transaction_date,
        try_to_timestamp(updated_at)          as updated_at,
        _source_file, _file_row_number, _load_type, _load_ts
    from source
),

validated as (
    select
        *,
        case
            when transaction_id is null                         then 'transaction_id missing'
            when booking_id is null                             then 'booking_id missing'
            when updated_at is null                             then 'updated_at invalid'
            when transaction_date is null                       then 'transaction_date invalid'
            when amount is null                                 then 'amount missing'
            when not coalesce(transaction_type in ('ROOM_PAYMENT','SERVICE_CHARGE','REFUND'), false)
                                                                then 'transaction_type invalid'
            when not coalesce(payment_method in
                 ('Cash','UPI','Credit Card','Debit Card','Net Banking'), false) then 'payment_method invalid'
            when not coalesce(payment_status in ('SUCCESS','FAILED','REFUNDED','PENDING'), false)
                                                                then 'payment_status invalid'
            when transaction_type = 'REFUND' and amount >= 0    then 'refund must be negative'
            when transaction_type <> 'REFUND' and amount <= 0   then 'amount must be positive'
        end as reject_reason
    from typed
)

select
    *,
    {{ dq_status('transaction_id') }} as dq_status
from validated
