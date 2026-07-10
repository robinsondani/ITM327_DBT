-- ============================================================
-- stock_news_daily
-- DA Mart: daily stock performance enriched with news coverage
-- Grain: SYMBOL + TRADE_DATE
-- Sources: {{ ref('fct_daily_stocks') }}, {{ ref('dim_news') }},
--          {{ ref('dim_symbols') }}, {{ ref('dim_date') }}
-- Client: Data Analyst — queried in SQL and BI tools
-- ============================================================
--
-- This mart answers: "What happened in the market yesterday,
-- was it news-driven, and where does each stock sit relative
-- to its historical performance?"
--
-- COLUMNS TO BUILD:
--
--   From fct_daily_stocks:
--     SYMBOL, TRADE_DATE
--     OPEN, HIGH, LOW, CLOSE, VOLUME
--     DAILY_RANGE, DAILY_CHANGE, PCT_CHANGE, DIRECTION
--
--   From dim_news (aggregated to SYMBOL + DATE grain in a CTE):
--     NEWS_ARTICLE_COUNT  — total articles for this symbol today
--     HEADLINES           — all headlines concatenated as a string
--
--   From dim_symbols (joined on SYMBOL):
--     ALL_TIME_HIGH, ALL_TIME_LOW, AVG_CLOSE_PRICE
--
--   Calculated in this mart:
--     PCT_FROM_ATH  — how far today's close is from the all-time high
--                     always zero or negative — a singular test in
--                     Sprint 6 will verify this
--
-- GRAIN HINT:
--   dim_news is at article grain — one row per article.
--   You must aggregate it to SYMBOL + DATE grain in a CTE
--   before joining to fct_daily_stocks.
--   See models/marts/README.md for the CTE pattern.
--
-- JOIN HINT:
--   Use LEFT JOINs so stocks with no news that day and symbols
--   with no dimension record are not dropped from your results.
--
-- ============================================================

WITH news_by_day AS (
    SELECT
        symbol,
        date_key,
        COUNT(*) AS news_article_count,
        LISTAGG(headline, ' | ') WITHIN GROUP (ORDER BY published_at) AS headlines
    FROM {{ ref('dim_news') }}
    GROUP BY symbol, date_key
)

SELECT
    f.symbol,
    f.trade_date,
    f.open,
    f.high,
    f.low,
    f.close,
    f.volume,
    f.daily_range,
    f.daily_change,
    f.pct_change,
    f.direction,
    n.news_article_count,
    n.headlines,
    s.all_time_high,
    s.all_time_low,
    s.avg_close_price,
    ROUND(
        CASE
            WHEN s.all_time_high IS NULL OR s.all_time_high = 0 THEN NULL
            ELSE ((f.close - s.all_time_high) / s.all_time_high) * 100
        END,
        4
    ) AS pct_from_ath
FROM {{ ref('fct_daily_stocks') }} AS f
LEFT JOIN news_by_day AS n
    ON f.symbol = n.symbol
   AND f.trade_date = n.date_key
LEFT JOIN {{ ref('dim_symbols') }} AS s
    ON f.symbol = s.symbol
