-- Gold layer: passengers of all French airports per month since 1990 (long-term trend and Covid drop).

with monthly as (
    select
        month_start,
        year,
        month,
        count(*) as airports,
        -- Sums are cast to bigint: Parquet has no 128-bit integer type
        cast(sum(passengers_total) as bigint) as passengers_total,
        cast(sum(case when zone = 'MT' then passengers_total end) as bigint) as passengers_mainland,
        cast(sum(case when zone = 'OM' then passengers_total end) as bigint) as passengers_overseas
    from {{ ref('stg_airport_traffic') }}
    group by month_start, year, month
),

reference_2019 as (
    select month, passengers_total as passengers_2019
    from monthly
    where year = 2019
)

select
    m.month_start,
    m.year,
    m.month,
    m.airports,
    m.passengers_total,
    m.passengers_mainland,
    m.passengers_overseas,
    -- Change compared with the same month of the previous year (self join on year - 1)
    round(100 * (m.passengers_total / p.passengers_total - 1), 1) as change_vs_previous_year_pct,
    -- Recovery rate compared with the same month of 2019, the last year before Covid
    round(100 * m.passengers_total / r.passengers_2019, 1) as recovery_vs_2019_pct
from monthly m
join reference_2019 r on r.month = m.month
left join monthly p on p.year = m.year - 1 and p.month = m.month