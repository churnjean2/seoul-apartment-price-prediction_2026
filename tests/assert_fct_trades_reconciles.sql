-- Row reconciliation: fact rows + excluded rows must equal source rows.
-- Guards against join fan-out (duplicated rows) or silent row loss.
with src as (
    select count(*) as src_n from {{ ref('int_apartment_trades_matched') }}
),
fct as (
    select count(*) as fct_n from {{ ref('fct_apartment_trades') }}
),
excluded as (
    select count(*) as excluded_n
    from {{ ref('int_apartment_trades_matched') }} as t
    left join {{ ref('dim_district') }} as d
        on t.bjd_code = d.district_key
    where d.district_key is null
)
select src_n, fct_n, excluded_n
from src cross join fct cross join excluded
where src_n != fct_n + excluded_n