# J5 Remediation 04 — Controlled Integration Report

**Date:** 2026-12-22  
**Status:** CANDIDATE CREATED — OWNER REVIEW REQUIRED — C1 RETEST PENDING  
**Repository:** `ahbmehr/exchangecenter`  
**Branch:** `j5/remediation-04-candidate`  
**Base commit:** `96721748eda67b5f2024a1c27353ca13f374f581`  
**Candidate commit:** `25a34605c0053352da1d9510946c7ceaecf87378`

## 1. Scope and change boundary

This stage created a separate candidate file only:

`center-exchange-platform/final_j5_forward_candidate_r03.sql`

No existing file was overwritten. The default `main` branch was not changed. The original handoff ZIP remains present in the candidate branch with the same Git blob SHA `b6ea9a36ad2d7b70daac467a0c968ef00d902d8e`.

No database operation was issued by this integration step. No TEST/DEV/ISO data operation was initiated by this step. No migration, original forward SQL, rollback SQL, proposed SQL, existing DOC, or official test file was modified.

## 2. Source identity and byte verification

| Input | Bytes | SHA-256 | Verification |
|---|---:|---|---|
| Original `/tmp/sql/final_j5_forward.sql` | 22,449 | `228d965dae0160a065bfbeef40649ad699c63d9c33be485f3715de1fd52ca5d0` | MATCH |
| Approved proposed JSONB SQL | 24,358 | `82b0a0f1873b3d0a89b7a03fa6680866cb1fa0f48397385952bb9f5060eed60d` | MATCH |
| Created candidate, fetched back from GitHub | 24,358 | `82b0a0f1873b3d0a89b7a03fa6680866cb1fa0f48397385952bb9f5060eed60d` | MATCH |

The SHA-256 of both source inputs was recomputed from the decompressed handoff archive. The candidate was then fetched back from the target branch and its UTF-8 bytes were independently re-hashed. Its digest exactly matches the approved proposed file.

GitHub candidate blob SHA: `22e4f292a4a7a40585a86d26f84443b7e35b0466`.

## 3. Exact diff result

A line-level comparison of the verified original and approved proposed SQL found exactly **three insertion-only hunks**:

| Hunk | Original insertion point | Added lines | Removed lines | Scope |
|---|---:|---:|---:|---|
| 1 | line 31 | 4 | 0 | JSONB snapshot variable declarations |
| 2 | line 135 | 15 | 0 | Pre-lock assignment snapshot |
| 3 | line 181 | 14 | 0 | Post-lock snapshot and exact JSONB comparison |
| **Total** | | **33** | **0** | |

No original line was deleted or altered in the comparison. The candidate is byte-for-byte identical to the approved proposed file, which itself is the original plus these three insertion-only guard regions.

The JSONB snapshot keys are `id`, `roleId`, `assignedBy`, and `createdAt`, filtered by `adminId = v_pin`, ordered by assignment ID, and compared using `IS DISTINCT FROM`.

## 4. Regression evidence reviewed from the supplied bundle

The following are results recorded in the supplied R04 handoff logs. They were reviewed as evidence; they were **not rerun by this integration environment**.

| Check | Recorded result | Evidence |
|---|---|---|
| J5 guard suite, pre-Vitest | 27 checks, 0 failures | `evidence_r04/j5_guard_tests_r04_raw.txt` |
| valid16 attempt 1 | 22 checks, 11 failures | `evidence_r04/valid16_r04_attempt1_failed_raw.txt` |
| valid16 attempt 2, after ISO rebuild | 22 checks, 0 failures | `evidence_r04/valid16_r04_raw.txt` |
| Full Vitest suite | 14 files passed; 342 tests passed; RC=0 | `evidence_r04/vitest_r04_raw.txt` |
| J5 guard suite, post-Vitest | 27 checks, 0 failures | `evidence_r04/j5_guard_tests_r04_post_raw.txt` |
| C2 concurrency and audit | ALL PASS | `evidence_r04/acceptance_c2_r04_raw.txt` |
| Deadlock counter | 0 before / 0 after, as logged | Guard and concurrency logs |
| TEST/DEV access | SELECT-only checks in the supplied harness; logged counts unchanged | valid16 and C2 logs |

The supplied reports state that scenario writes were confined to `center_exchange_test_iso_20261222` and were rolled back or explicitly cleaned. TEST and DEV were used for read-only checks. The supplied logs do not establish that a persistent J-5 operation was committed to any database.

## 5. Acceptance conditions and unresolved items

### C1 — read-only identity/schema probe: NOT CLOSED

The raw C1 output includes:

`ERROR: column pa.userid does not exist`

The probe refers to the camel-case Prisma column as unquoted `pa.userId`; PostgreSQL folds the unquoted identifier to lowercase. The required identifier is `pa."userId"`.

A separate appended read-only result in `workspace/acceptance_c1_readonly_probe.txt` records a successful manual lookup after correcting the identifier, including an ACTIVE PlatformAdmin/User and the Super Admin assignment. However, the original probe output still contains the error, and its process exit code of zero is not sufficient proof that every diagnostic query succeeded. A clean rerun of the corrected C1 probe remains required before C1 can be marked PASS.

### C3 — READ COMMITTED: VERIFIED FOR THE RECORDED ISO CONNECTION

`evidence_r04/db_env_evidence.txt` records `SHOW transaction_isolation` inside a transaction on `center_exchange_test_iso_20261222` as `read committed`, and records the connection default as `read committed`.

The SQL candidate does not itself issue `SET TRANSACTION ISOLATION LEVEL READ COMMITTED`; it relies on the execution connection's default. Therefore, any later execution must verify `SHOW transaction_isolation` on that exact connection before starting the transaction. Do not infer this setting from a different connection or environment.

### C4 — future schema changes

The JSONB snapshot covers the current assignment attributes included in the approved guard. Any future schema addition or semantic change to `AdminRoleAssignment` requires re-review of the JSONB snapshot keys and comparison before the SQL is reused.

### C6 — empty string versus NULL

The current JSONB comparison distinguishes empty string from NULL and therefore fails closed. The supplied evidence does not establish that the application treats these two values as equivalent. Application-level semantics remain to be confirmed; no normalization was introduced.

## 6. Environment limitation of this integration step

The GitHub repository was accessible and the candidate was created and fetched back successfully. The current execution container does not have `psql`, a PostgreSQL server/client endpoint, or the supplied project's `node_modules`; its shell also could not resolve external network hosts. Consequently, this step could not independently rerun the database-backed C1/C2/guard/valid16/Vitest battery. All test counts above are attributed to the supplied raw evidence, not represented as newly executed tests.

## 7. Final disposition

- Candidate file created on a separate branch and SHA-256 verified.
- Exact diff: three approved insertion-only hunks; zero removed original lines.
- Original source, rollback, proposed source, DOC, official tests, migrations, and `main` remain untouched.
- The supplied R04 evidence records passing results for guard, valid16 attempt 2, Vitest, and C2.
- C1 remains open pending one clean rerun of the corrected read-only probe.
- C4/C6 remain documented conditions.
- **No replacement of the original SQL, merge to `main`, production execution, or owner-level approval is performed by this report. Stop here for owner review.**
