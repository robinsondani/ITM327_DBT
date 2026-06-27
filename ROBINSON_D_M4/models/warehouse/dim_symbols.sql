-- ============================================================
-- dim_symbols
-- Dimension table: one row per unique stock symbol
-- Grain: SYMBOL
-- Source: {{ ref('raw_stocks') }}
-- ============================================================
-- Collapses full trading history into one descriptive row per
-- ticker. Used by mart layer to enrich stock performance data
-- with symbol-level context (price history, all-time highs, etc.)

WITH stocks AS (
    SELECT * FROM {{ ref('raw_stocks') }}
)

SELECT
    -- Primary key
    symbol,

    -- Date range this symbol appears in the dataset
    MIN(quoted_date)                            AS first_seen_date,
    MAX(quoted_date)                            AS last_seen_date,
    COUNT(DISTINCT quoted_date)                 AS total_trading_days,

    -- Price statistics across the full history
    MAX(high_price)                             AS all_time_high,
    MIN(low_price)                              AS all_time_low,
    ROUND(AVG(price), 4)                        AS avg_close_price,

    -- Volume
    ROUND(AVG(volume), 0)                       AS avg_daily_volume

FROM stocks
GROUP BY symbol
