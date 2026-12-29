-- Q: What is the contract cancellation rate by district and year, against the Seoul average?
-- Skills: conditional aggregation (SUM of CASE WHEN), NULLIF, window function over an aggregate.
-- Cancelled trades are INCLUDED here. Recent periods may look low because
-- cancellations are reported after the original contract.
with trades as (
    select dd.district_name_en, dt.calendar_year, s.is_cancelled
    from {{ ref('fct_apartment_trades') }} as f
    join {{ ref('dim_trade_status') }} as s on f.trade_status_key = s.trade_status_key
    join {{ ref('dim_district') }} as dd on f.district_key = dd.district_key
    join {{ ref('dim_date') }} as dt on f.contract_date = dt.date_day
)

select
    district_name_en,
    calendar_year,
    count(*) as all_trades,
    sum(case when is_cancelled then 1 else 0 end) as cancelled,
    round(100.0 * sum(case when is_cancelled then 1 else 0 end) / nullif(count(*), 0), 2) as cancel_rate_pct,
    round(100.0 * sum(sum(case when is_cancelled then 1 else 0 end)) over (partition by calendar_year)
          / sum(count(*)) over (partition by calendar_year), 2) as seoul_cancel_rate_pct
from trades
group by district_name_en, calendar_year
order by calendar_year, cancel_rate_pct desc