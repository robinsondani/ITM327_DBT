-- ============================================================
-- fct_daily_stocks
-- Fact table: one row per stock symbol per trading day
-- Grain: SYMBOL + QUOTED_DATE (aliased as TRADE_DATE)
-- Source: {{ ref('raw_stocks') }}
-- ============================================================
-- Central price fact table. One row in staging = one row here.
-- Derived metrics are calculated here so marts never repeat logic.

WITH stocks AS (
    SELECT * FROM {{ ref('raw_stocks') }}
)

SELECT
    -- Composite primary key
    symbol,
    quoted_date                                 AS trade_date,

    -- Raw price metrics
    open_price                                  AS open,
    high_price                                  AS high,
    low_price                                   AS low,
    price                                       AS close,
    volume,

    -- Derived price metrics
    high_price - low_price                      AS daily_range,

    price - open_price                          AS daily_change,

    ROUND(
        CASE
            WHEN open_price = 0 OR open_price IS NULL THEN NULL
            ELSE (price - open_price) / open_price * 100
        END, 4
    )                                           AS pct_change,

    CASE
        WHEN price > open_price THEN 'UP'
        WHEN price < open_price THEN 'DOWN'
        ELSE 'FLAT'
    END                                         AS direction

FROM stocks
