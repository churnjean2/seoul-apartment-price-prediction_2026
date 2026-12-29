-- Q: How does price per m2 vary by building age band and energy efficiency grade?
-- Skills: CASE to bucket a number, joining the fact to a dimension, HAVING to drop small groups.
-- Unmatched trades (Unknown building) are excluded: they have no energy grade.
-- Years are pooled, so newer bands may partly reflect recent price levels.
with trades as (
    select
        case
            when f.building_age_at_trade is null then 'Unknown (e.g. presale)'
            when f.building_age_at_trade < 5  then '0-4 years'
            when f.building_age_at_trade < 10 then '5-9 years'
            when f.building_age_at_trade < 20 then '10-19 years'
            when f.building_age_at_trade < 30 then '20-29 years'
            else '30+ years'
        end as age_band,
        case
            when f.building_age_at_trade is null then 6
            when f.building_age_at_trade < 5  then 1
            when f.building_age_at_trade < 10 then 2
            when f.building_age_at_trade < 20 then 3
            when f.building_age_at_trade < 30 then 4
            else 5
        end as age_band_order,
        coalesce(b.energy_grade, 'None') as energy_grade,
        f.price_per_m2_krw
    from {{ ref('fct_apartment_trades') }} as f
    join {{ ref('dim_trade_status') }} as s on f.trade_status_key = s.trade_status_key
    join {{ ref('dim_building') }} as b on f.building_key = b.building_key
    where not s.is_cancelled
      and f.building_key <> '-1'
)

select
    age_band,
    energy_grade,
    count(*) as trades,
    round({{ median('price_per_m2_krw') }}) as median_price_per_m2_krw
from trades
group by age_band, age_band_order, energy_grade
having count(*) >= 30
order by age_band_order, energy_grade