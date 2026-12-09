-- Gold layer: answer to the research question, 2025 traffic of each airport compared with 2019.

with yearly as (
    select * from {{ ref('airport_yearly') }}
),

pivoted as (
    select
        -- Each airport code has a single name and zone in the whole dataset
        airport_code,
        airport_name,
        zone,
        cast(sum(case when year = 2019 then passengers_total end) as bigint) as passengers_2019,
        cast(sum(case when year = 2025 then passengers_total end) as bigint) as passengers_2025,
        cast(sum(case when year = 2019 then months_reported end) as bigint) as months_2019,
        cast(sum(case when year = 2025 then months_reported end) as bigint) as months_2025
    from yearly
    where year in (2019, 2025)
    group by airport_code, airport_name, zone
)

select
    airport_code,
    airport_name,
    zone,
    coalesce(passengers_2019, 0) as passengers_2019,
    coalesce(passengers_2025, 0) as passengers_2025,
    coalesce(passengers_2025, 0) - coalesce(passengers_2019, 0) as passengers_change,
    round(100 * (passengers_2025 / passengers_2019 - 1), 1) as change_pct,
    -- The comparison is only fair when the airport reported 12 months in both years
    coalesce(months_2019 = 12 and months_2025 = 12, false) as complete_both_years,
    -- Major airports: at least 1 million passengers in 2019
    coalesce(passengers_2019 >= 1000000, false) as is_major_airport,
    case
        when passengers_2019 is null then 'opened after 2019'
        when passengers_2025 is null then 'no traffic in 2025'
        when passengers_2025 >= passengers_2019 then 'winner'
        else 'loser'
    end as status
from pivoted
