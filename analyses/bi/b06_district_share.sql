-- Q: What share of Seoul's trade volume does each district account for, by year?
-- Skills: SUM() OVER (PARTITION BY) to get a group total on every row, RANK.
with yearly as (
    select dd.district_name_en, dt.calendar_year, count(*) as trades
    from {{ ref('fct_apartment_trades') }} as f
    join {{ ref('dim_trade_status') }} as s on f.trade_status_key = s.trade_status_key
    join {{ ref('dim_district') }} as dd on f.district_key = dd.district_key
    join {{ ref('dim_date') }} as dt on f.contract_date = dt.date_day
    where not s.is_cancelled
    group by dd.district_name_en, dt.calendar_year
)

select
    district_name_en,
    calendar_year,
    trades,
    sum(trades) over (partition by calendar_year) as seoul_trades,
    round(100.0 * trades / sum(trades) over (partition by calendar_year), 2) as share_pct,
    rank() over (partition by calendar_year order by trades desc) as share_rank
from yearly
order by calendar_year, share_rank