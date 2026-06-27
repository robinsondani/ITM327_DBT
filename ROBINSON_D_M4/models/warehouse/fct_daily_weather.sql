-- ============================================================
-- fct_daily_weather
-- Fact table: one row per city per observation day
-- Grain: WEATHER_DATE + CITY
-- Source: {{ ref('raw_weather') }}
-- ============================================================
-- Largely a pass-through from staging into the warehouse layer.
-- Marts that need weather data must reference this table via ref(),
-- never reach back to raw_weather directly.

WITH weather AS (
    SELECT * FROM {{ ref('raw_weather') }}
)

SELECT
    -- Composite primary key
    weather_date,
    city,

    -- Weather measurements
    max_temp,
    min_temp,
    precip,
    max_wind,
    temp_range_c

FROM weather
