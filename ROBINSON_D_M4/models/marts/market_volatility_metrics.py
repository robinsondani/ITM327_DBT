# ============================================================
# market_volatility_metrics
# DS Mart: per-symbol statistical features for risk modeling
# Grain: SYMBOL (one row per stock ticker)
# Source: dbt.ref('fct_daily_stocks')
# Client: Data Scientist — ML feature store input
# ============================================================
#
# This mart answers: "Which stocks are most volatile, which
# direction do they trend, and what does news sentiment tell
# us about how the market perceives them?"
#
# Unlike SQL marts, this model uses Snowpark DataFrames.
# It receives a dbt session and must return a Snowpark DataFrame.
# dbt materializes the returned DataFrame as a table.
#
# COLUMNS TO BUILD:
#
#   Key:
#     SYMBOL
#
#   Trading activity:
#     TRADING_DAYS          — count of days in your dataset
#     FIRST_TRADE_DATE      — earliest date for this symbol
#     LAST_TRADE_DATE       — latest date for this symbol
#
#   Price range:
#     PERIOD_HIGH           — highest HIGH across all history
#     PERIOD_LOW            — lowest LOW across all history
#     AVG_CLOSE             — average closing price
#
#   Volume:
#     AVG_DAILY_VOLUME      — average daily volume
#     TOTAL_VOLUME          — total volume across all history
#
#   Statistical features (what makes this a DS mart):
#     AVG_DAILY_RANGE       — average intraday range (HIGH - LOW)
#     RETURN_VOLATILITY     — standard deviation of daily return %
#                             higher = more unpredictable stock
#     AVG_DAILY_RETURN_PCT  — average daily return %
#
#   Direction counts:
#     UP_DAYS               — days where DAILY_CHANGE > 0
#     DOWN_DAYS             — days where DAILY_CHANGE < 0
#
#   Sentiment (Cortex AI):
#     SENTIMENT_SCORE       — average news sentiment for this symbol
#                             computed by SNOWFLAKE.CORTEX.SENTIMENT()
#                             on aggregated headlines from dim_news
#                             range: -1 (negative) to 1 (positive)
#
# SNOWPARK HINT:
#   Reference warehouse models using dbt.ref() — same concept as
#   ref() in SQL but for Python:
#
#     stocks_df = dbt.ref('fct_daily_stocks')
#
#   Use .groupBy('SYMBOL').agg(...) to compute per-symbol stats.
#   Import aggregation functions from snowflake.snowpark.functions.
#
# CORTEX HINT:
#   SNOWFLAKE.CORTEX.SENTIMENT() is a SQL function. You can call
#   it from Python using session.sql() — Python and SQL work
#   together inside Snowflake. Aggregate dim_news headlines to
#   SYMBOL grain first, then apply the sentiment function.
#
# ============================================================

from snowflake.snowpark.functions import (
    avg,
    coalesce,
    col,
    count,
    lit,
    max as max_,
    min as min_,
    stddev,
    sum as sum_,
    when,
)


def model(dbt, session):
    stocks_df = dbt.ref("fct_daily_stocks")
    news_df = dbt.ref("dim_news")

    news_df = (
        news_df.select(
            col("SYMBOL").alias("SYMBOL"),
            col("DATE_KEY").alias("TRADE_DATE"),
            col("HEADLINE"),
            col("PUBLISHED_AT"),
        )
    )
    news_df.create_or_replace_temp_view("news_stage_view")

    news_by_symbol_df = session.sql(
        """
        SELECT
            SYMBOL,
            LISTAGG(HEADLINE, ' | ') WITHIN GROUP (ORDER BY PUBLISHED_AT) AS HEADLINES
        FROM news_stage_view
        GROUP BY SYMBOL
        """
    )
    news_by_symbol_df.create_or_replace_temp_view("news_sentiment_view")

    sentiment_df = session.sql(
        """
        SELECT
            SYMBOL,
            SNOWFLAKE.CORTEX.SENTIMENT(HEADLINES) AS SENTIMENT_SCORE
        FROM news_sentiment_view
        """
    )

    result = (
        stocks_df
        .groupBy("SYMBOL")
        .agg(
            count("TRADE_DATE").alias("TRADING_DAYS"),
            min_("TRADE_DATE").alias("FIRST_TRADE_DATE"),
            max_("TRADE_DATE").alias("LAST_TRADE_DATE"),
            max_("HIGH").alias("PERIOD_HIGH"),
            min_("LOW").alias("PERIOD_LOW"),
            avg("CLOSE").alias("AVG_CLOSE"),
            avg("VOLUME").alias("AVG_DAILY_VOLUME"),
            sum_("VOLUME").alias("TOTAL_VOLUME"),
            avg("DAILY_RANGE").alias("AVG_DAILY_RANGE"),
            coalesce(stddev("PCT_CHANGE"), lit(0.0)).alias("RETURN_VOLATILITY"),
            avg("PCT_CHANGE").alias("AVG_DAILY_RETURN_PCT"),
            sum_(when(col("DAILY_CHANGE") > 0, 1).otherwise(0)).alias("UP_DAYS"),
            sum_(when(col("DAILY_CHANGE") < 0, 1).otherwise(0)).alias("DOWN_DAYS"),
        )
        .join(sentiment_df, "SYMBOL", "left")
        .withColumn("SENTIMENT_SCORE", coalesce(col("SENTIMENT_SCORE"), lit(0.0)))
    )

    return result
