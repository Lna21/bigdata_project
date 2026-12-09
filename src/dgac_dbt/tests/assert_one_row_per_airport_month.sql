-- Primary key of the silver layer: one row per airport and month.
-- The test fails if this query returns rows.
select
    airport_code,
    month_start,
    count(*) as occurrences
from {{ ref('stg_airport_traffic') }}
group by airport_code, month_start
having count(*) > 1
