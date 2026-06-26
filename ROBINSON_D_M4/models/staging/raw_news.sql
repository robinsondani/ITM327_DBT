-- Staging model for news article data
-- Standardizes strings, handles nulls, deduplicates on single primary key (ID)

WITH source AS (
    SELECT * FROM {{ source('snowbearair', 'NEWS_DAG_ROBINSON_D') }}
),

cleaned AS (
    SELECT
        -- Primary key
        ID                                                          AS news_id,

        -- String standardization
        UPPER(TRIM(CATEGORY))                                       AS category,
        TRIM(HEADLINE)                                              AS headline,
        TRIM(SUMMARY)                                               AS summary,
        TRIM(SOURCE_NAME)                                           AS source_name,
        TRIM(URL_NAME)                                              AS url,
        TRIM(IMAGE_NAME)                                            AS image_name,
        UPPER(TRIM(RELATED))                                        AS related,

        -- Date already TIMESTAMP_NTZ, keep as-is
        DATE_VALUE                                                  AS article_date,

        -- Null handling: replace empty strings with NULL
        NULLIF(TRIM(SUMMARY), '')                                   AS summary_clean,

        -- Deduplication on single primary key
        ROW_NUMBER() OVER (
            PARTITION BY ID
            ORDER BY DATE_VALUE DESC
        ) AS row_num

    FROM source
    WHERE ID IS NOT NULL
)

SELECT
    news_id,
    category,
    headline,
    summary_clean                                                   AS summary,
    source_name,
    url,
    image_name,
    related,
    article_date
FROM cleaned
QUALIFY row_num = 1
