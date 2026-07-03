-- ============================================================
-- dim_date
-- Dimension table: one row per calendar date
-- Grain: DATE_KEY
-- Source: generated from the staging date ranges
-- ============================================================
-- The date spine is built from the earliest and latest dates
-- found in the staging models so the dimension covers the data
-- actually present in the warehouse.

WITH date_bounds AS (
    SELECT
        LEAST(
            COALESCE((SELECT MIN(quoted_date) FROM {{ ref('raw_stocks') }}), CURRENT_DATE()),
            COALESCE((SELECT MIN(weather_date) FROM {{ ref('raw_weather') }}), CURRENT_DATE()),
            COALESCE((SELECT MIN(CAST(article_date AS DATE)) FROM {{ ref('raw_news') }}), CURRENT_DATE())
        ) AS start_date,
        GREATEST(
            COALESCE((SELECT MAX(quoted_date) FROM {{ ref('raw_stocks') }}), CURRENT_DATE()),
            COALESCE((SELECT MAX(weather_date) FROM {{ ref('raw_weather') }}), CURRENT_DATE()),
            COALESCE((SELECT MAX(CAST(article_date AS DATE)) FROM {{ ref('raw_news') }}), CURRENT_DATE())
        ) AS end_date
),

date_spine AS (
    SELECT
        DATEADD(DAY, SEQ4(), start_date) AS DATE_KEY,
        start_date,
        end_date
    FROM date_bounds,
    TABLE(GENERATOR(ROWCOUNT => 5000))
)

SELECT
    DATE_KEY,

    -- Day attributes
    DAYNAME(DATE_KEY)                           AS DAY_OF_WEEK_NAME,
    DAYOFWEEKISO(DATE_KEY)                      AS DAY_OF_WEEK_NUM,
    DAY(DATE_KEY)                               AS DAY_OF_MONTH,

    -- Week / Month / Quarter / Year
    WEEKOFYEAR(DATE_KEY)                        AS WEEK_OF_YEAR,
    MONTH(DATE_KEY)                             AS MONTH_NUM,
    MONTHNAME(DATE_KEY)                         AS MONTH_NAME,
    QUARTER(DATE_KEY)                           AS QUARTER,
    YEAR(DATE_KEY)                              AS YEAR,

    -- Business flags
    DAYOFWEEKISO(DATE_KEY) IN (6, 7)            AS IS_WEEKEND,
    DAYOFWEEKISO(DATE_KEY) NOT IN (6, 7)        AS IS_WEEKDAY,
    DAYOFWEEKISO(DATE_KEY) NOT IN (6, 7)        AS IS_TRADING_DAY,

    -- Convenience flags
    DATE_KEY = LAST_DAY(DATE_KEY)               AS IS_MONTH_END,
    DATE_KEY = LAST_DAY(DATE_KEY, 'quarter')    AS IS_QUARTER_END,
    DATE_KEY = LAST_DAY(DATE_KEY, 'year')       AS IS_YEAR_END

FROM date_spine
