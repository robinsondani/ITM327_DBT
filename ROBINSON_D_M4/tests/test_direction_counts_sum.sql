-- Singular test for the DA mart: weather_market_conditions
-- Business rule: Every stock tracked on a given day must be classified into
-- exactly one direction bucket. STOCKS_UP + STOCKS_DOWN + STOCKS_FLAT
-- must equal STOCKS_TRACKED for every row.
-- A mismatch means the direction aggregation uses a different filter or
-- join condition than the one counting total stocks — a logic bug in the mart.

SELECT
    date_key,
    city,
    stocks_tracked,
    stocks_up,
    stocks_down,
    stocks_flat,
    (stocks_up + stocks_down + stocks_flat) AS direction_sum
FROM {{ ref('weather_market_conditions') }}
WHERE stocks_tracked IS NOT NULL
  AND (stocks_up + stocks_down + stocks_flat) <> stocks_tracked
