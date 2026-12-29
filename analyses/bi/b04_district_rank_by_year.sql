-- Q: How did each district's rank by average price per m2 change year to year?
-- Skills: DENSE_RANK, LAG over a ranked result, multi-step CTEs.
-- Read from 2024: 2023 only has late-reported trades (source files are report years 2024-2026).
with trades as (
    select dd.district_name_en, dt.calendar_year, f.price_per_m2_krw
    from {{ ref('fct_apartment_trades') }} as f
    join {{ ref('dim_trade_status') }} as s on f.trade_status_key = s.trade_status_key
    join {{ ref('dim_district') }} as dd on f.district_key = dd.district_key
    join {{ ref('dim_date') }} as dt on f.contract_date = dt.date_day
    where not s.is_cancelled
),

yearly as (
    select
        district_name_en,
        calendar_year,
        count(*) as trades,
        avg(price_per_m2_krw) as avg_price_per_m2_krw
    from trades
    group by district_name_en, calendar_year
),

ranked as (
    select
        *,
        dense_rank() over (partition by calendar_year order by avg_price_per_m2_krw desc) as price_rank
    from yearly
)

select
    district_name_en,
    calendar_year,
    trades,
    round(avg_price_per_m2_krw) as avg_price_per_m2_krw,
    price_rank,
    price_rank - lag(price_rank) over (partition by district_name_en order by calendar_year) as rank_change
from ranked
order by calendar_year, price_rank