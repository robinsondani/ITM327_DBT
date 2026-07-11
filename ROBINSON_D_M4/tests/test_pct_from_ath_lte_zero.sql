-- Singular test for the DA mart: stock_news_daily
-- Business rule: A stock's close price can never exceed its all-time high.
-- PCT_FROM_ATH must always be zero or negative (0 means AT the ATH, negative means below it).
-- A positive value means the mart computed an ATH that is lower than today's close —
-- which means the all_time_high calculation in dim_symbols is wrong, or the JOIN is broken.

SELECT
    symbol,
    trade_date,
    close,
    all_time_high,
    pct_from_ath
FROM {{ ref('stock_news_daily') }}
WHERE pct_from_ath IS NOT NULL
  AND pct_from_ath > 0
