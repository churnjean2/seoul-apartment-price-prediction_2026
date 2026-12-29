-- Q: Between consecutive sales of the same unit type in the same complex, how much does price per m2 move?
-- Skills: LAG with a named WINDOW, PARTITION BY two columns, month arithmetic without date functions.
-- The data has no unit (ho) number, so this compares neighbouring comparable sales, not resales
--   of the same flat (median gap 0-1 month). Unit type = building + floor area rounded to 1 m2.
with trades as (
    select
        f.trade_id,
        f.building_key,
        f.district_key,
        f.contract_date,
        f.price_per_m2_krw,
        round(f.floor_area_m2) as area_m2_rounded,
        dt.calendar_year * 12 + dt.month_num as month_index
    from {{ ref('fct_apartment_trades') }} as f
    join {{ ref('dim_trade_status') }} as s on f.trade_status_key = s.trade_status_key
    join {{ ref('dim_date') }} as dt on f.contract_date = dt.date_day
    where not s.is_cancelled
      and f.building_key <> '-1'
),

pairs as (
    select
        *,
        lag(price_per_m2_krw) over w as prev_price_per_m2_krw,
        lag(month_index) over w as prev_month_index
    from trades
    window w as (partition by building_key, area_m2_rounded order by contract_date, trade_id)
),

changes as (
    select
        district_key,
        100.0 * (price_per_m2_krw - prev_price_per_m2_krw) / prev_price_per_m2_krw as change_pct,
        month_index - prev_month_index as months_between
    from pairs
    where prev_price_per_m2_krw is not null
)

select
    dd.district_name_en,
    count(*) as repeat_pairs,
    round({{ median('c.change_pct') }}, 1) as median_change_pct,
    round(100.0 * sum(case when c.change_pct > 0 then 1 else 0 end) / count(*), 1) as share_rising_pct,
    {{ median('c.months_between') }} as median_months_between
from changes as c
join {{ ref('dim_district') }} as dd on c.district_key = dd.district_key
group by dd.district_name_en
order by median_change_pct desc