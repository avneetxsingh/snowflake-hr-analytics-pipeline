# Implementation review

## Source and scope

The source of truth was the nine completed SQL files in the Snowflake Git workspace. The GitHub scaffold was empty, so the completed workspace files were exported before packaging. Local raw backups were retained outside the repository. The SQL was organized rather than replaced with a different pipeline design.

## Preserved behavior

- Employee database and Medallion schemas, existing table contracts, and metadata columns.
- CSV parser options and identity-based Azure integration.
- Cleaning rules, business-key deduplication ordering, and the null-safe SCD Type 1 MERGE.
- Standard stream on Silver and the multi-statement SCD Type 2 transaction, including rollback/re-raise handling.
- Three dependent tasks, two-minute root interval, and stream guard on Gold.
- Original November 25 point-in-time payroll query, now included with broader metrics.

## Small packaging fixes

| Change | Why |
|---|---|
| Fix split `PARTITI` / `ON BY` in the exported view | Restores valid `PARTITION BY` syntax; no business-rule change |
| Add file headers, ordered sections, prerequisites, and explicit database context | Makes scripts understandable outside the original worksheet session |
| Add a non-resizing `IF NOT EXISTS` demo warehouse definition | Documents compute prerequisites for a fresh demonstration |
| Parameterize tenant ID and Blob URL | Prevents publishing account-specific configuration |
| Use `IF NOT EXISTS` for integration/format/stage bootstrap | Avoids blindly recreating authorized identities; existing definitions must still be reviewed |
| Consolidate exploratory ingestion copies into one incremental COPY | Avoids implying both copies are separate mandatory deployment steps; upload batches separately |
| Keep task activation, one-off execution, and suspension as commented operations | A definition script no longer silently starts or stops scheduled compute |
| Remove unrelated task-schema inspection from the SCD 2 procedure file | Avoids a first-time setup failure before ORCHESTRATION exists |
| Add invariant tests, sample metrics, and local reference checks | Makes correctness measurable rather than inferred from a SELECT alone |

The packaged SQL definitions were reviewed and statically checked; live SELECT validation was run against the existing implementation. No packaged DDL, MERGE, COPY, procedure call, or task activation was executed during the portfolio review. See [validation](VALIDATION.md) for the exact distinction.

## Remaining risks

The strongest design constraint is processing every batch through Gold before the next Silver change window. Read [limitations](LIMITATIONS.md) before adapting this demo to late-arriving events or large-scale production workloads.
