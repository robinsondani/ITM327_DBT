-- ============================================================
-- dim_news
-- Dimension table: one row per news article
-- Grain: NEWS_ID (unique article identifier)
-- Source: {{ ref('raw_news') }}
-- ============================================================
-- Preserves one clean row per article. Aggregation up to
-- SYMBOL + DATE grain happens in the mart layer.
-- Connects to dim_date via DATE_KEY and to dim_symbols via SYMBOL.

WITH news AS (
    SELECT * FROM {{ ref('raw_news') }}
)

SELECT
    -- Primary key
    news_id,

    -- Foreign keys
    UPPER(TRIM(related))                        AS symbol,     -- must match dim_symbols.symbol exactly
    CAST(article_date AS DATE)                  AS date_key,   -- joins to dim_date.date_key

    -- Descriptive attributes
    CAST(article_date AS TIMESTAMP_NTZ)         AS published_at,
    headline,
    category,
    source_name                                 AS source,
    summary,
    url

FROM news
