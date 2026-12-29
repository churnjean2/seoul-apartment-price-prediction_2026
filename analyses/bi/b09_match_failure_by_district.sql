-- Q: Where do trades fail to match a building register, and why?
-- Skills: dimension-driven LEFT JOIN + COALESCE, ROW_NUMBER for the top reason,
--         NOT EXISTS (anti-join) for dongs with no trades, window over aggregates.
-- All trades included (cancelled too), to match the pipeline's 84.6% match rate.
with trades as (
    select dd.district_name_en, s.is_matched, s.match_status
    from {{ ref('fct_apartment_trades') }} as f
    join {{ ref('dim_trade_status') }} as s on f.trade_status_key = s.trade_status_key
    join {{ ref('dim_district') }} as dd on f.district_key = dd.district_key
),

gu as (
    select
        district_name_en,
        count(*) as all_trades,
        sum(case when not is_matched then 1 else 0 end) as unmatched
    from trades
    group by district_name_en
),

reasons as (
    select
        district_name_en,
        match_status,
        row_number() over (partition by district_name_en order by count(*) desc, match_status) as rn
    from trades
    where not is_matched
    group by district_name_en, match_status
),

-- Anti-join: dongs in the dimension that have no apartment trades at all.
empty_dongs as (
    select d.district_name_en, count(*) as dongs_without_trades
    from {{ ref('dim_district') }} as d
    where not exists (
        select 1
        from {{ ref('fct_apartment_trades') }} as f
        where f.district_key = d.district_key
    )
    group by d.district_name_en
),

districts as (
    select distinct district_name_en from {{ ref('dim_district') }}
)

select
    x.district_name_en,
    coalesce(g.all_trades, 0) as all_trades,
    round(100.0 * g.unmatched / nullif(g.all_trades, 0), 2) as unmatched_pct,
    round(100.0 * sum(g.unmatched) over () / sum(g.all_trades) over (), 2) as seoul_unmatched_pct,
    r.match_status as top_failure_reason,
    coalesce(e.dongs_without_trades, 0) as dongs_without_trades
from districts as x
left join gu as g on x.district_name_en = g.district_name_en
left join reasons as r on x.district_name_en = r.district_name_en and r.rn = 1
left join empty_dongs as e on x.district_name_en = e.district_name_en
order by unmatched_pct desc