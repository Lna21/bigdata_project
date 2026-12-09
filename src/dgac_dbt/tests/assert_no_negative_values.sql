-- Passengers, freight and movements cannot be negative after the cleaning of the silver layer.
-- The test fails if this query returns rows.
select *
from {{ ref('stg_airport_traffic') }}
where passengers_departing < 0
   or passengers_arriving < 0
   or passengers_transit < 0
   or freight_departing_t < 0
   or freight_arriving_t < 0
   or movements_passenger < 0
   or movements_cargo < 0
