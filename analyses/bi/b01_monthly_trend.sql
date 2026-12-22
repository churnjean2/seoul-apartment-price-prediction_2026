-- Q: How have monthly trade volume and median price per m2 changed?
-- Skills: fact-to-date-dimension join, GROUP BY, median, CTEs.
-- Note: partial months are kept and flagged, not removed:
--   first month (data starts mid-month) and months on/after (last date - 30 days),
--   because trades must be reported within 30 days of contract.
with trades as (
    select dt.month_start, dt.year_month, f.price_per_m2_krw
    from {{ ref('fct_apartment_trades') }} as f
    join {{ ref('dim_trade_status') }} as s on f.trade_status_key = s.trade_status_key
    join {{ ref('dim_date') }} as dt on f.contract_date = dt.date_day
    where not s.is_cancelled
),

bounds as (
    select
        min(contract_date) as first_date,
        {{ month_start(date_minus_days('max(contract_date)', 30)) }} as lag_cutoff_month
    from {{ ref('fct_apartment_trades') }}
),

monthly as (
    select
        month_start,
        year_month,
        count(*) as trades,
        {{ median('price_per_m2_krw') }} as median_price_per_m2_krw
    from trades
    group by month_start, year_month
)

select
    m.year_month,
    m.trades,
    round(m.median_price_per_m2_krw) as median_price_per_m2_krw,
    (m.month_start < b.first_date or m.month_start >= b.lag_cutoff_month) as is_partial_month
from monthly as m
cross join bounds as b
order by m.month_start