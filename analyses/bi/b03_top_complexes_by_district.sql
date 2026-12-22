-- Q: Which 3 apartment complexes had the most trades in each district?
-- Skills: GROUP BY across three tables, ROW_NUMBER for top-N per group (no QUALIFY, portable).
-- Note: unmatched trades (Unknown building) are excluded; grouping by building_key
--   keeps complexes with the same name in different dongs separate.
with trades as (
    select f.district_key, f.building_key
    from {{ ref('fct_apartment_trades') }} as f
    join {{ ref('dim_trade_status') }} as s on f.trade_status_key = s.trade_status_key
    where not s.is_cancelled
      and f.building_key <> '-1'
),

counts as (
    select
        dd.district_name_en,
        b.building_key,
        b.building_name,
        b.dong_name,
        count(*) as trades
    from trades as t
    join {{ ref('dim_district') }} as dd on t.district_key = dd.district_key
    join {{ ref('dim_building') }} as b on t.building_key = b.building_key
    group by dd.district_name_en, b.building_key, b.building_name, b.dong_name
),

ranked as (
    select
        *,
        row_number() over (partition by district_name_en order by trades desc, building_name) as rank_in_district
    from counts
)

select district_name_en, rank_in_district, building_name, dong_name, trades
from ranked
where rank_in_district <= 3
order by district_name_en, rank_in_district