{{ config(materialized='table') }}

-- Junk dimension: one row per distinct combination of low-cardinality trade flags.
with combos as (
    select distinct
        is_cancelled,
        is_presale_right,
        is_direct_deal,
        match_status
    from {{ ref('int_apartment_trades_matched') }}
)

select
    {{ trade_status_key('is_cancelled', 'is_presale_right', 'is_direct_deal', 'match_status') }}
        as trade_status_key,
    is_cancelled,
    is_presale_right,
    is_direct_deal,
    match_status,
    match_status = 'matched' as is_matched
from combos