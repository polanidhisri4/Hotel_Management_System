select
    dateadd(day, seq4(), '2025-01-01'::date)                          as date_day,
    year(date_day)                                                    as year,
    quarter(date_day)                                                 as quarter,
    month(date_day)                                                   as month_number,
    monthname(date_day)                                               as month_name,
    dayname(date_day)                                                 as day_name
from table(generator(rowcount => 1096))
