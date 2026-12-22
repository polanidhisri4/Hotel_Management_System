-- STAGING: clean types -> validate -> label every row (VALID / DUPLICATE / INVALID)
-- id_proof_number is MASKED here (only the last 4 characters are kept); the raw value never leaves bronze

with source as (
    select * from {{ source('bronze', 'reservation_booking') }}
),

typed as (
    select
        trim(booking_id)                              as booking_id,
        trim(customer_id)                             as customer_id,
        trim(customer_name)                           as customer_name,
        lower(trim(customer_email))                   as customer_email,
        trim(customer_phone)                          as customer_phone,
        upper(trim(id_proof_type))                    as id_proof_type,
        {{ mask_id_proof('id_proof_number') }}   as id_proof_number_masked,
        upper(trim(id_proof_verification_status))     as id_proof_verification_status,
        trim(hotel_id)                                as hotel_id,
        trim(hotel_name)                              as hotel_name,
        trim(city)                                    as city,
        trim(room_id)                                 as room_id,
        trim(hotel_id) || '-R' || trim(room_id)       as room_key,   -- same format as the ops json room_id
        trim(room_type)                               as room_type,
        try_to_date(check_in)                         as check_in,
        try_to_date(check_out)                        as check_out,
        trim(booking_status)                          as booking_status,
        trim(booking_channel)                         as booking_channel,
        try_to_number(room_rate, 10, 2)               as room_rate,
        try_to_number(guest_count)                    as guest_count,
        try_to_timestamp(actual_check_in_ts)          as actual_check_in_ts,
        try_to_timestamp(actual_check_out_ts)         as actual_check_out_ts,
        try_to_timestamp(updated_at)                  as updated_at,
        _source_file, _file_row_number, _load_type, _load_ts
    from source
),

validated as (
    select
        *,
        case
            when booking_id is null                                   then 'booking_id missing'
            when customer_id is null                                  then 'customer_id missing'
            when customer_name is null                                then 'customer_name missing'
            when room_key is null                                     then 'room_id missing'
            when updated_at is null                                   then 'updated_at invalid'
            when check_in is null                                     then 'check_in invalid'
            when check_out is null                                    then 'check_out missing or invalid'
            when check_out <= check_in                                then 'check_out not after check_in'
            when room_rate is null or room_rate <= 0                  then 'room_rate invalid'
            when guest_count is null or guest_count not between 1 and 6 then 'guest_count invalid'
            when not coalesce(customer_email like '%@%', false)       then 'email invalid'
            when not coalesce(customer_phone rlike '[0-9]{10}', false) then 'phone invalid (need 10 digits)'
            when not coalesce(
                    (hotel_id = 'H001' and hotel_name = 'Ocean Pearl'    and city = 'Mangalore')
                 or (hotel_id = 'H002' and hotel_name = 'City Crown'     and city = 'Bengaluru')
                 or (hotel_id = 'H003' and hotel_name = 'Lake View'      and city = 'Mysuru')
                 or (hotel_id = 'H004' and hotel_name = 'Palm Residency' and city = 'Goa')
                 or (hotel_id = 'H005' and hotel_name = 'Hilltop Suites' and city = 'Coorg'), false)
                                                                      then 'hotel id/name/city mismatch'
            when not coalesce(room_id rlike '[0-9]{3}', false)        then 'room_id invalid (need 3 digits)'
            when not coalesce(room_type in ('Standard','Deluxe','Suite','Executive'), false)
                                                                      then 'room_type invalid'
            when not coalesce(id_proof_type in ('AADHAAR','VOTER_ID','DRIVING_LICENSE','PASSPORT'), false)
                                                                      then 'id_proof_type invalid'
            when id_proof_number_masked is null                       then 'id_proof_number missing'
            when not coalesce(booking_status in
                 ('Confirmed','Checked In','Checked Out','Cancelled','No Show'), false) then 'booking_status invalid'
            when booking_status = 'Checked Out'
                 and (actual_check_in_ts is null or actual_check_out_ts is null
                      or actual_check_out_ts <= actual_check_in_ts)   then 'checked-out needs valid actual in/out times'
            when booking_status = 'Checked In' and actual_check_in_ts is null
                                                                      then 'checked-in needs actual check-in time'
            when booking_status in ('Cancelled','No Show','Confirmed')
                 and (actual_check_in_ts is not null or actual_check_out_ts is not null)
                                                                      then 'actual times not allowed for this status'
            when not coalesce(id_proof_verification_status in ('VERIFIED','PENDING'), false) then 'id_proof_status invalid'
            when not coalesce(booking_channel in
                 ('Website','Travel Agent','Walk-in','Mobile App'), false) then 'booking_channel invalid'
        end as reject_reason
    from typed
)

select
    *,
    {{ dq_status('booking_id') }} as dq_status
from validated
