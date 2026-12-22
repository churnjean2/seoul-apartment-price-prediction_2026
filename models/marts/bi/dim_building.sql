{{ config(materialized='table') }}

-- Most frequent transaction-side building name per register (ties broken alphabetically).
with name_counts as (
    select register_id, building_name, count(*) as n
    from {{ ref('int_apartment_trades_matched') }}
    where register_id is not null
    group by register_id, building_name
),

linked as (
    select register_id, building_name
    from (
        select
            register_id,
            building_name,
            row_number() over (partition by register_id order by n desc, building_name) as rn
        from name_counts
    ) as ranked
    where rn = 1
),

buildings as (
    select
        r.register_id                         as building_key,
        k.building_name,
        r.district_name,
        r.dong_name,
        r.main_use,
        r.households,
        r.parking_spaces,
        r.passenger_elevators,
        case when r.households > 0
             then cast(r.parking_spaces as {{ dbt.type_float() }}) / r.households
        end                                   as parking_per_household,
        extract(year from r.approval_date)    as approval_year,
        r.energy_grade,
        r.green_building_grade,
        r.floor_area_ratio,
        r.building_coverage_ratio,
        r.x_coord,
        r.y_coord
    from {{ ref('int_building_register_coded') }} as r
    inner join linked as k
        on r.register_id = k.register_id
)

select * from buildings

union all

select
    '-1'                                   as building_key,
    'Unknown'                              as building_name,
    'Unknown'                              as district_name,
    'Unknown'                              as dong_name,
    'Unknown'                              as main_use,
    cast(null as {{ dbt.type_int() }})     as households,
    cast(null as {{ dbt.type_int() }})     as parking_spaces,
    cast(null as {{ dbt.type_int() }})     as passenger_elevators,
    cast(null as {{ dbt.type_float() }})   as parking_per_household,
    cast(null as {{ dbt.type_int() }})     as approval_year,
    'Unknown'                              as energy_grade,
    'Unknown'                              as green_building_grade,
    cast(null as {{ dbt.type_float() }})   as floor_area_ratio,
    cast(null as {{ dbt.type_float() }})   as building_coverage_ratio,
    cast(null as {{ dbt.type_float() }})   as x_coord,
    cast(null as {{ dbt.type_float() }})   as y_coord