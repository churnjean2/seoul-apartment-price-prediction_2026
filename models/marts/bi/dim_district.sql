{{ config(materialized='table') }}

-- One row per legal dong (bjd_code) from the curated lookup, with English district names.
select
    l.bjd_code                 as district_key,
    substr(l.bjd_code, 1, 5)   as sgg_code,
    l.district_name            as district_name_ko,
    l.dong_name                as dong_name_ko,
    s.district_name_en
from {{ ref('int_dong_code_lookup') }} as l
left join {{ ref('district_names_en') }} as s
    on substr(l.bjd_code, 1, 5) = cast(s.sgg_code as {{ dbt.type_string() }})