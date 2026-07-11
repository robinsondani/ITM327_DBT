-- Singular test for the warehouse fact table:
-- DIRECTION must agree with DAILY_CHANGE.
-- A stock marked UP must have a positive change, DOWN must be negative,
-- and FLAT must have zero change.

SELECT
    symbol,
    trade_date,
    daily_change,
    direction
FROM {{ ref('fct_daily_stocks') }}
WHERE
    (direction = 'UP' AND daily_change <= 0)
    OR (direction = 'DOWN' AND daily_change >= 0)
    OR (direction = 'FLAT' AND daily_change <> 0)
