-- ============================================================
-- dim_weather_cities
-- Dimension table: one row per financial hub city
-- Grain: CITY
-- Source: {{ ref('raw_weather') }}
-- ============================================================
-- Collapses full weather history into one descriptive row per
-- city. Marts join against this to compare current conditions
-- to historical norms for that city.

WITH weather AS (
    SELECT * FROM {{ ref('raw_weather') }}
)

SELECT
    -- Primary key
    city,

    -- Date range this city appears in the weather data
    MIN(weather_date)                           AS first_observation_date,
    MAX(weather_date)                           AS last_observation_date,
    COUNT(DISTINCT weather_date)                AS total_observation_days,

    -- Typical conditions (historical averages — the "normal" baseline)
    ROUND(AVG(max_temp), 2)                     AS avg_max_temp,
    ROUND(AVG(min_temp), 2)                     AS avg_min_temp,
    ROUND(AVG(precip), 2)                       AS avg_daily_precip,
    ROUND(AVG(max_wind), 2)                     AS avg_max_wind,

    -- Extreme conditions
    MAX(max_temp)                               AS hottest_day_temp,
    MIN(min_temp)                               AS coldest_day_temp,
    MAX(precip)                                 AS wettest_day_precip

FROM weather
GROUP BY city
