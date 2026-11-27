"""Render the two SQL templates from a local .env file; never execute SQL."""

from pathlib import Path
import re
from uuid import UUID

ROOT = Path(__file__).resolve().parent
FILES = (
    "01_database_and_storage_integration.sql",
    "02_file_format_stage_and_validation.sql",
)


def main():
    config = {}
    for line in (ROOT / ".env").read_text(encoding="utf-8-sig").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        key, separator, value = line.partition("=")
        if not separator:
            raise ValueError("Invalid .env line: expected KEY=VALUE")
        config[key.strip()] = value.strip().strip("\"'")

    tenant = str(UUID(config["AZURE_TENANT_ID"]))
    storage_url = config["AZURE_STORAGE_URL"]
    if not re.fullmatch(
        r"azure://[a-z0-9]{3,24}\.blob\.core\.windows\.net/[a-z0-9-]+/(?:[A-Za-z0-9_./-]*/)?",
        storage_url,
    ):
        raise ValueError("AZURE_STORAGE_URL must be an Azure Blob container/path URL ending in /")

    replacements = {"AZURE_TENANT_ID": tenant, "AZURE_STORAGE_URL": storage_url}
    rendered = {}
    for filename in FILES:
        sql = (ROOT / filename).read_text(encoding="utf-8")
        for key, value in replacements.items():
            sql = sql.replace("{{" + key + "}}", value)
        if re.search(r"\{\{.*?\}\}", sql):
            raise ValueError("Unresolved SQL template placeholder")
        rendered[filename] = sql

    output = ROOT / ".rendered"
    output.mkdir(exist_ok=True)
    for filename, sql in rendered.items():
        (output / filename).write_text(sql, encoding="utf-8")
    print("Rendered two SQL files in .rendered/. No SQL was executed.")


if __name__ == "__main__":
    main()
