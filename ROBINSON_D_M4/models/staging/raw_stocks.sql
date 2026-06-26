-- Staging model for stock price data
-- Casts VARCHAR numeric fields to proper NUMBER types
-- Standardizes date fields and trims whitespace

WITH source AS (
    SELECT * FROM {{ source('snowbearair', 'STOCK_API_ROBINSON_D_M3') }}
),

cleaned AS (
    SELECT
        -- String standardization
        UPPER(TRIM(SYMBOL))                                         AS symbol,

        -- Numeric casting from VARCHAR
        TRY_TO_NUMBER(TRIM(OPEN), 18, 4)                           AS open_price,
        TRY_TO_NUMBER(TRIM(HIGH), 18, 4)                           AS high_price,
        TRY_TO_NUMBER(TRIM(LOW), 18, 4)                            AS low_price,
        TRY_TO_NUMBER(TRIM(PRICE), 18, 4)                          AS price,
        TRY_TO_NUMBER(TRIM(VOLUME), 18, 0)                         AS volume,
        TRY_TO_NUMBER(TRIM(PREVIOUS_CLOSE), 18, 4)                 AS previous_close,
        TRY_TO_NUMBER(TRIM(CHANGE), 18, 4)                         AS change_amount,
        TRY_TO_NUMBER(REPLACE(TRIM(CHANGE_PERCENT), '%', ''), 18, 4) AS change_percent,

        -- Date casting from VARCHAR
        TRY_TO_DATE(TRIM(LATEST_TRADING_DAY))                      AS latest_trading_day,
        TRY_TO_DATE(TRIM(QUOTED_DATE))                             AS quoted_date,

        -- Keep load timestamp as-is
        LOAD_DATE                                                   AS load_date,

        -- Deduplication key
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(SYMBOL), TRIM(QUOTED_DATE)
            ORDER BY LOAD_DATE DESC
        ) AS row_num

    FROM source
    WHERE SYMBOL IS NOT NULL
)

SELECT
    symbol,
    open_price,
    high_price,
    low_price,
    price,
    volume,
    previous_close,
    change_amount,
    change_percent,
    latest_trading_day,
    quoted_date,
    load_date
FROM cleaned
QUALIFY row_num = 1
