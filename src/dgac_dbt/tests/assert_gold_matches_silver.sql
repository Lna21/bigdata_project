-- Validation of the gold layer against the silver layer (same idea as the Trino lab validation):
-- the total of passengers must be identical in every table. The test fails if a row is returned.
with totals as (
    select 'silver' as layer, sum(passengers_total) as passengers from {{ ref('stg_airport_traffic') }}
    union all
    select 'airport_yearly', sum(passengers_total) from {{ ref('airport_yearly') }}
    union all
    select 'national_monthly', sum(passengers_total) from {{ ref('national_monthly') }}
)

select *
from totals
where passengers <> (select passengers from totals where layer = 'silver')
