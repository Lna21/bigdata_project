-- Gold layer: traffic of each airport per year, with its national rank (lab 04, window functions).

select
    year,
    airport_code,
    airport_name,
    zone,
    -- Number of months with a row: less than 12 means the airport opened, closed or was not reported
    count(*) as months_reported,
    -- Sums are cast to bigint: Parquet has no 128-bit integer type
    cast(sum(passengers_total) as bigint) as passengers_total,
    cast(sum(movements_passenger) as bigint) as movements_passenger,
    round(sum(coalesce(freight_departing_t, 0) + coalesce(freight_arriving_t, 0)), 1) as freight_t,
    rank() over (partition by year order by sum(passengers_total) desc) as passengers_rank
from {{ ref('stg_airport_traffic') }}
group by year, airport_code, airport_name, zone