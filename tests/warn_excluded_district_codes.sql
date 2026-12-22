-- Data quality monitor: trades excluded because their bjd_code is not in the lookup.
-- 1 known bad source row (2623010100, blank district, 미아동). Warn if more appear.
{{ config(severity='warn', warn_if='>1') }}

select t.trade_id, t.bjd_code, t.district_name, t.dong_name
from {{ ref('int_apartment_trades_matched') }} as t
left join {{ ref('dim_district') }} as d
    on t.bjd_code = d.district_key
where d.district_key is null