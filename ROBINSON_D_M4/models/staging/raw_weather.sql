-- Staging model for weather data
-- All source columns are lowercase and must be quoted in Snowflake
-- Casts date VARCHAR to DATE, converts load_ts NUMBER to TIMESTAMP
-- Deduplicates on date + city composite key

WITH source AS (
    SELECT * FROM {{ source('snowbearair', 'WEATHER_DAG_ROBINSON_D') }}
),

cleaned AS (
    SELECT
        -- Date casting from VARCHAR (reserved word + lowercase, must be quoted)
        TRY_TO_DATE(TRIM("date"))                                   AS weather_date,

        -- String standardization
        INITCAP(TRIM("city"))                                       AS city,

        -- Numeric fields (all lowercase, must be quoted)
        "max_temp"                                                  AS max_temp,
        "min_temp"                                                  AS min_temp,
        "precip"                                                    AS precip,
        "max_wind"                                                  AS max_wind,
        "temp_range_c"                                              AS temp_range_c,

        -- Cast load_ts from NUMBER to TIMESTAMP
        TO_TIMESTAMP("load_ts")                                     AS load_ts,

        -- Deduplication on composite key: date + city
        ROW_NUMBER() OVER (
            PARTITION BY TRIM("date"), TRIM("city")
            ORDER BY "load_ts" DESC
        ) AS row_num

    FROM source
    WHERE "date" IS NOT NULL
      AND "city" IS NOT NULL
)

SELECT
    weather_date,
    city,
    max_temp,
    min_temp,
    precip,
    max_wind,
    temp_range_c,
    load_ts
FROM cleaned
QUALIFY row_num = 1
