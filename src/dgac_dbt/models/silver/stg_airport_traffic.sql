-- Silver layer: one row per airport and per month, typed, cleaned and deduplicated (lab 05)

with source as (
    select * from {{ source('bronze', 'apt') }}
),

typed as (
    select
        -- ANMOIS is written YYYYMM, exemple : 201901
        cast(left(ANMOIS, 4) as integer) as year,
        cast(right(ANMOIS, 2) as integer) as month,
        make_date(cast(left(ANMOIS, 4) as integer), cast(right(ANMOIS, 2) as integer), 1) as month_start,
        upper(trim(APT)) as airport_code,
        trim(APT_NOM) as airport_name,
        -- MT = mainland France (Métropole), OM = overseas (Outre-mer)
        upper(trim(APT_ZON)) as zone,
        cast(APT_PAX_dep as bigint) as passengers_departing,
        cast(APT_PAX_arr as bigint) as passengers_arriving,
        cast(APT_PAX_tr as bigint) as passengers_transit,
        -- The freight is written with a decimal comma (917,7), replaced by a dot before the cast
        cast(replace(APT_FRP_dep, ',', '.') as double) as freight_departing_t,
        cast(replace(APT_FRP_arr, ',', '.') as double) as freight_arriving_t,
        cast(APT_NMVT_mxt as integer) as movements_passenger,
        cast(APT_NMVT_cgo as integer) as movements_cargo
    from source
)

select
    year,
    month,
    month_start,
    airport_code,
    airport_name,
    zone,
    passengers_departing,
    passengers_arriving,
    passengers_transit,
    -- Same definition as the DGAC bulletin: local passengers + transit passengers counted once
    passengers_departing + passengers_arriving + passengers_transit as passengers_total,
    -- A negative weight is impossible: the value is replaced with NULL and flagged
    case when freight_departing_t < 0 then null else freight_departing_t end as freight_departing_t,
    case when freight_arriving_t < 0 then null else freight_arriving_t end as freight_arriving_t,
    freight_departing_t >= 0 and freight_arriving_t >= 0 as freight_is_valid,
    movements_passenger,
    movements_cargo
from typed
-- Keep a single row per airport and month if the bronze layer is loaded twice
qualify row_number() over (partition by airport_code, month_start order by airport_name) = 1
