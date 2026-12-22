-- Q: What is the year-over-year change in median price per m2 for each district?
-- Skills: multi-step CTEs, LAG window function, NULLIF to avoid divide-by-zero.
-- Note: a year containing a partial month is flagged; YoY is marked comparable
--   only when both the current and previous year are complete.
with trades as (
    select dd.district_name_en, dt.calendar_year, dt.month_start, f.price_per_m2_krw
    from {{ ref('fct_apartment_trades') }} as f
    join {{ ref('dim_trade_status') }} as s on f.trade_status_key = s.trade_status_key
    join {{ ref('dim_district') }} as dd on f.district_key = dd.district_key
    join {{ ref('dim_date') }} as dt on f.contract_date = dt.date_day
    where not s.is_cancelled
),

bounds as (
    select
        min(contract_date) as first_date,
        {{ month_start(date_minus_days('max(contract_date)', 30)) }} as lag_cutoff_month
    from {{ ref('fct_apartment_trades') }}
),

yearly as (
    select
        t.district_name_en,
        t.calendar_year,
        count(*) as trades,
        {{ median('t.price_per_m2_krw') }} as median_price_per_m2_krw,
        max(case when t.month_start < b.first_date or t.month_start >= b.lag_cutoff_month
                 then 1 else 0 end) = 1 as is_partial_year
    from trades as t
    cross join bounds as b
    group by t.district_name_en, t.calendar_year
),

with_prev as (
    select
        *,
        lag(median_price_per_m2_krw) over (partition by district_name_en order by calendar_year) as prev_median,
        lag(is_partial_year) over (partition by district_name_en order by calendar_year) as prev_is_partial_year
    from yearly
)

select
    district_name_en,
    calendar_year,
    trades,
    round(median_price_per_m2_krw) as median_price_per_m2_krw,
    round(prev_median) as prev_year_median,
    round(100 * (median_price_per_m2_krw - prev_median) / nullif(prev_median, 0), 1) as yoy_change_pct,
    is_partial_year,
    (not is_partial_year and not coalesce(prev_is_partial_year, true)) as is_yoy_comparable
from with_prev
order by district_name_en, calendar_year