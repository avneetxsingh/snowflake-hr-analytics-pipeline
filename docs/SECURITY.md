# Security review

## Publication controls

- Only the three fictional employee datasets are included. No real HR, medical, banking, or identity records belong in this public repository.
- The storage integration SQL uses `{{AZURE_TENANT_ID}}` and `{{AZURE_STORAGE_URL}}` placeholders. The committed `.env.example` contains no usable credentials.
- `.env`, other populated `.env` variants, rendered SQL, local caches, and private keys are ignored. Local raw exports and backups stay outside the repository.
- No SAS token, storage account key, client secret, password, or GitHub token is required in these SQL files. Azure access uses the Snowflake-generated identity and container RBAC.
- Screenshot evidence is cropped to query results so account menus, tenant configuration, portal URLs, and consent links are excluded.
- GitHub Actions only runs local fixture tests, with read-only repository access and no cloud secrets.

## Deployment controls

Keep the Blob container private. Restrict `STORAGE_ALLOWED_LOCATIONS` and grant `Storage Blob Data Reader` at container scope where possible. Use a dedicated Snowflake owner/runtime role, limit `EXECUTE AS OWNER` procedure ownership, and monitor stream retention and task failures.

The renderer is a small allowlisted template replacer: it validates a tenant UUID and standard Azure Blob container/path URL. It does not execute `.env` as code, authenticate to Azure, connect to Snowflake, or run SQL. It only accepts the deployment values currently used by this project; extend it deliberately for other Azure cloud domains.

## Before publishing changes

Review the staged diff and Git history for credentials, account-specific values, SAS query strings, and private result sets. Search text and inspect screenshots separately. A text scan does not establish that screenshots are safe. Do not publish `DESC STORAGE INTEGRATION` outputs or Azure consent URLs.

If a real credential is ever published, rotate/revoke it at the provider. Deleting the file from the current branch is not enough to remove it from history or copies.

This is a project-scoped publication review, not a penetration test or organization-wide security audit.
