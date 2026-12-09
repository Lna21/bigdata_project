{{ config(severity='warn') }}

-- Data quality issue kept as a warning (lab 05, severity configuration):
-- rows whose raw freight value was negative (-0.1 t) and was replaced with NULL in silver.
select airport_code, airport_name, month_start, freight_departing_t, freight_arriving_t
from {{ ref('stg_airport_traffic') }}
where not freight_is_valid
