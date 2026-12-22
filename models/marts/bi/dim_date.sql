{{ config(materialized='table') }}

-- Calendar dimension. Full years so Power BI time intelligence (YoY) works cleanly.
-- Range covers contract dates 2023-01-29 .. 2026-11-05.
with spine as (
    {{ date_spine_days('2023-01-01', '2026-12-31') }}
)

select
    date_day,
    {{ month_start('date_day') }} as month_start,
    extract(year from date_day)    as calendar_year,
    extract(quarter from date_day) as calendar_quarter,
    extract(month from date_day)   as month_num,
    case extract(month from date_day)
        when 1 then 'Jan' when 2 then 'Feb' when 3 then 'Mar' when 4 then 'Apr'
        when 5 then 'May' when 6 then 'Jun' when 7 then 'Jul' when 8 then 'Aug'
        when 9 then 'Sep' when 10 then 'Oct' when 11 then 'Nov' when 12 then 'Dec'
    end as month_name,
    concat(
        cast(extract(year from date_day) as {{ dbt.type_string() }}), '-',
        lpad(cast(extract(month from date_day) as {{ dbt.type_string() }}), 2, '0')
    ) as year_month,
    {{ iso_day_of_week('date_day') }} as day_of_week,
    {{ iso_day_of_week('date_day') }} in (6, 7) as is_weekend
from spine