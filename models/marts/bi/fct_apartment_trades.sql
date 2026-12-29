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
    end                                          as building_age_at_trade,
    -- Age bands defined once here; used by b08 and the Power BI report
    case
        when t.built_year is null or t.built_year <= 0 then 'Unknown (e.g. presale)'
        when extract(year from t.contract_date) - t.built_year < 5  then '0-4 years'
        when extract(year from t.contract_date) - t.built_year < 10 then '5-9 years'
        when extract(year from t.contract_date) - t.built_year < 20 then '10-19 years'
        when extract(year from t.contract_date) - t.built_year < 30 then '20-29 years'
        else '30+ years'
    end                                          as age_band,
    case
        when t.built_year is null or t.built_year <= 0 then 6
        when extract(year from t.contract_date) - t.built_year < 5  then 1
        when extract(year from t.contract_date) - t.built_year < 10 then 2
        when extract(year from t.contract_date) - t.built_year < 20 then 3
        when extract(year from t.contract_date) - t.built_year < 30 then 4
        else 5
    end                                          as age_band_order
from trades as t

inner join districts as d
    on t.bjd_code = d.district_key