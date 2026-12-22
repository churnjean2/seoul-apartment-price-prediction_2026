{{ config(materialized='table') }}

-- Fact table: one row per apartment trade (cancelled trades included, flagged via trade status).
-- Trades whose bjd_code is not in the curated lookup are excluded (1 known bad source code).
with trades as (
    select * from {{ ref('int_apartment_trades_matched') }}
),

districts as (
    select district_key from {{ ref('dim_district') }}
)

select
    t.trade_id,
    t.contract_date,
    t.bjd_code                                   as district_key,
    coalesce(t.register_id, '-1')                as building_key,
    {{ trade_status_key('t.is_cancelled', 't.is_presale_right', 't.is_direct_deal', 't.match_status') }}
                                                 as trade_status_key,
    t.price_10k_krw * 10000                      as price_krw,
    t.floor_area_m2,
    t.floor,
    case when t.floor_area_m2 > 0
         then (t.price_10k_krw * 10000) / t.floor_area_m2
    end                                          as price_per_m2_krw,
    case when t.built_year > 0
         then extract(year from t.contract_date) - t.built_year
    end                                          as building_age_at_trade
from trades as t
inner join districts as d
    on t.bjd_code = d.district_key