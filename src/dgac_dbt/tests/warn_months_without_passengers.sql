{{ config(severity='warn') }}

-- Data quality issue kept as a warning: months with freight but without any passenger
-- (cargo-only airports such as Châlons-Vatry). They are kept, they add 0 to the totals.
select airport_code, airport_name, month_start, freight_departing_t, freight_arriving_t
from {{ ref('stg_airport_traffic') }}
where passengers_total = 0
