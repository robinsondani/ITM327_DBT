Warehouse models materialization and tests

Summary:
- Built all models into MODELED schema with `dbt run --target prod`.
- Ran `dbt test --target prod`; all schema tests passed.

Evidence (dbt run):
"""
Finished running 9 table models, 3 view models in 0 hours 0 minutes and 30.17 seconds (30.17s).

Completed successfully

Done. PASS=12 WARN=0 ERROR=0 SKIP=0 NO-OP=0 TOTAL=12
"""

Evidence (dbt test):
"""
Finished running 58 data tests in 0 hours 0 minutes and 25.47 seconds (25.47s).

Completed successfully

Done. PASS=58 WARN=0 ERROR=0 SKIP=0 NO-OP=0 TOTAL=58
"""

Notes:
- The `models/warehouse/warehouse_tests.yml` file already includes `not_null` on key/foreign-key columns, `unique` on single-column PKs, `dbt_utils.unique_combination_of_columns` on composite keys, and `accepted_values` for `direction`.
- Open a PR from branch `warehouse-pr` to merge these docs and evidence if desired.
