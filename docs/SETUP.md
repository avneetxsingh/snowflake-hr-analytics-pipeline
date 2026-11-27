# Setup notes

All nine SQL files in `sql/` are intentionally empty for manual implementation.

Keep your populated `.env` private. Commit only `.env.example`; `.env` and `.rendered/` are excluded by `.gitignore`. Snowflake SQL does not automatically load `.env` files.

The local `render_sql.py` helper is available for future SQL templates using `{{AZURE_TENANT_ID}}` and `{{AZURE_STORAGE_URL}}`. With empty SQL files it produces empty output files. It does not execute SQL.

The earlier setup SQL remains available in Git history before this restructure.
