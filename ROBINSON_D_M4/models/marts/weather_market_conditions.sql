-- ============================================================
-- weather_market_conditions
-- DA Mart: daily weather at financial hub cities alongside
--          broad market performance
-- Grain: CITY + DATE
-- Sources: {{ ref('fct_daily_weather') }}, {{ ref('dim_weather_cities') }},
--          {{ ref('fct_daily_stocks') }}, {{ ref('dim_date') }}
-- Client: Data Analyst — exploring weather vs market correlations
-- ============================================================
--
-- This mart answers: "How did weather at financial hub cities
-- relate to broad market performance on the same day?"
--
-- COLUMNS TO BUILD:
--
--   From fct_daily_weather (driving table):
--     DATE, CITY, MAX_TEMP, MIN_TEMP, PRECIP, MAX_WIND
--
--   From dim_weather_cities (joined on CITY):
--     AVG_MAX_TEMP  — alias as CITY_NORMAL_MAX_TEMP
--
--   Calculated in this mart:
--     TEMP_DEVIATION_FROM_NORMAL  — how far today's temp is from
--                                   the city's historical average
--
--   From fct_daily_stocks (aggregated across all symbols for that DATE):
--     STOCKS_TRACKED   — count of distinct symbols trading that day
--     AVG_PCT_CHANGE   — average daily return across all symbols
--     AVG_DAILY_RANGE  — average intraday range across all symbols
--     TOTAL_MARKET_VOLUME — sum of all symbol volumes
--     STOCKS_UP        — count of symbols where DIRECTION = 'UP'
--     STOCKS_DOWN      — count of symbols where DIRECTION = 'DOWN'
--     STOCKS_FLAT      — count of symbols where DIRECTION = 'FLAT'
--
-- AGGREGATION HINT:
--   This mart joins weather (one row per city per day) to stocks
--   (many rows per day — one per symbol). You must aggregate the
--   stocks data by DATE before or during your JOIN to avoid fan-out.
--   Think carefully about your GROUP BY.
--
-- TEST HINT:
--   STOCKS_UP + STOCKS_DOWN + STOCKS_FLAT must equal STOCKS_TRACKED
--   for every row. A singular test in Sprint 6 will verify this.
--   If it fails, your direction count logic has a bug.
--
-- ============================================================

WITH stock_daily_summary AS (
    SELECT
        trade_date,
        COUNT(DISTINCT symbol) AS stocks_tracked,
        ROUND(AVG(pct_change), 4) AS avg_pct_change,
        ROUND(AVG(daily_range), 4) AS avg_daily_range,
        SUM(volume) AS total_market_volume,
        SUM(CASE WHEN direction = 'UP' THEN 1 ELSE 0 END) AS stocks_up,
        SUM(CASE WHEN direction = 'DOWN' THEN 1 ELSE 0 END) AS stocks_down,
        SUM(CASE WHEN direction = 'FLAT' THEN 1 ELSE 0 END) AS stocks_flat
    FROM {{ ref('fct_daily_stocks') }}
    GROUP BY trade_date
)

SELECT
    w.weather_date AS date_key,
    w.city,
    w.max_temp,
    w.min_temp,
    w.precip,
    w.max_wind,
    c.avg_max_temp AS city_normal_max_temp,
    ROUND(w.max_temp - c.avg_max_temp, 2) AS temp_deviation_from_normal,
    s.stocks_tracked,
    s.avg_pct_change,
    s.avg_daily_range,
    s.total_market_volume,
    s.stocks_up,
    s.stocks_down,
    s.stocks_flat
FROM {{ ref('fct_daily_weather') }} AS w
LEFT JOIN {{ ref('dim_weather_cities') }} AS c
    ON w.city = c.city
LEFT JOIN stock_daily_summary AS s
    ON w.weather_date = s.trade_date
