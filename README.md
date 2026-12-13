# pg-openspec-payment-checks

A small PostgreSQL practice repository exploring how the **OpenSpec** workflow (`proposal` -> delta `specs` -> `design` -> `tasks` -> `apply` -> `sync` / `archive`) handles **brownfield database changes**—modifying an existing table and report query safely without letting AI tools guess business rules.

## What This Repository Is About
Most spec-driven examples assume a brand-new application. Database work is usually brownfield: tables already hold rows, payment retries happen, and a small filter mistake skews daily totals. This repository walks through one self-contained change from start to finish using plain Markdown and PostgreSQL SQL, with synthetic rows only (no real bank or customer data).

## Problem Statement
An existing retail payment ledger table (`payment_entries`) had two everyday issues:
1. **Duplicate retry refund:** `PAY-1002` recorded two identical `REFUND` rows (`800.00` INR each) after a retry, inflating daily refund totals.
2. **UTC day shift and slow date filtering:** `PAY-1003` was saved at `2026-12-12 02:00:00+05:30` (`2026-12-11 20:30:00 UTC`). Filtering without explicit `+05:30` bounds on a UTC database server shifts early-morning IST entries into the previous day, and wrapping `saved_at` in `DATE(...)` prevents normal B-tree index usage.

## Why This Repository Was Created and What It Aims to Achieve
- Understand each step of OpenSpec in order and see where each file belongs in a brownfield database change.
- Separate business rules (`proposal.md` and `specs/`) from SQL design (`design.md`), ordered execution (`tasks.md`), and verification queries (`sql/02_fix_and_checks.sql`).
- Walk through every team actor role in sequence so AI-assisted drafting stays constrained by written rules.
- Prove a cleanup and index change safely: measure bad rows first, remove only the retry duplicate, lock the table against future repeats, and confirm final counts and rupee totals match expectations.

## Repository Structure
```text
pg-openspec-payment-checks/
├── README.md
├── sql/
│   ├── 01_sample_tables.sql
│   └── 02_fix_and_checks.sql
└── openspec/
    └── changes/
        └── 001-stop-double-refunds/
            ├── proposal.md
            ├── design.md
            ├── tasks.md
            └── specs/
                └── payment-checks/
                    └── spec.md
```

## How the Change Was Executed Step by Step (What, Why, When, Where, and Who)

| Stage (Status) | Where (File Path) | Typical Team Owner | Reviewer | When It Happens | What & Why |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Baseline | `sql/01_sample_tables.sql` | Database Engineer | — | Before starting the OpenSpec change | Creates the synthetic `payment_entries` table with 7 rows reproducing `PAY-1002` (repeat refund) and `PAY-1003` (`02:00:00+05:30` UTC shift). |
| 1. Propose (mandatory) | `openspec/changes/001-stop-double-refunds/proposal.md` | Product Manager / Operations Lead | Database Lead & Engineering Manager | First, as soon as the daily total mismatch is spotted | States why the change is needed, what changes, and what stays out of scope (partial refunds) before any SQL is touched. |
| 2. Specify (mandatory for behavior changes) | `openspec/changes/001-stop-double-refunds/specs/payment-checks/spec.md` | Business Analyst | Operations, Database & QA Leads | After `proposal.md` is agreed and before `design.md` | Locks down `ADDED` requirements and `WHEN` / `THEN` scenarios (one full `REFUND` per `payment_ref`; explicit `+05:30` IST day bounds) so neither humans nor AI guess rules. |
| 3. Design (optional / conditional) | `openspec/changes/001-stop-double-refunds/design.md` | Database Lead | Senior App Engineer / Data Architect | After rules are clear and before writing fix SQL | Chooses a partial unique index on `(payment_ref) WHERE entry_type = 'REFUND'`, notes MySQL and Oracle differences, and pairs a B-tree index on `saved_at` with `>=` and `<` `+05:30` bounds. |
| 4. Tasks (mandatory before apply) | `openspec/changes/001-stop-double-refunds/tasks.md` | Database Lead | QA Engineer | Right before creating `sql/02_fix_and_checks.sql` | Orders cleanup before unique index creation (PostgreSQL rejects unique indexes while duplicate rows exist) and defines clear pass criteria for each task. |
| 5. Apply & Verify (mandatory apply; optional expanded verify) | `sql/02_fix_and_checks.sql` | Database Engineer + QA Engineer | Peer Reviewer | After `proposal`, `spec`, `design`, and `tasks` are in place | Measures duplicate refunds (`PAY-1002` count = `2`), removes only the retry row while keeping `MIN(entry_id)`, creates both indexes, runs the `2026-12-12` IST range query, and verifies final totals. |

I walked through each stage and role above myself in sequence—using AI assistance to draft and refine the Markdown specs and SQL while owning the problem framing, rule checks, design trade-offs, and final verification steps.

## Where SQL Execution Happens
OpenSpec itself manages only the Markdown specification and change history inside Git; it does not connect to a database or execute SQL. During the **Apply** and **Verify** stages, `sql/01_sample_tables.sql` and `sql/02_fix_and_checks.sql` are run separately against a test/dev PostgreSQL database using a SQL client (such as DBeaver, pgAdmin, or `psql`), or in larger team setups through a migration tool (such as Flyway or Liquibase) triggered after Pull Request approval.

## Expected Before-and-After Results
- **Before fix:** `PAY-1002` appears with `2` `REFUND` rows (`800.00` INR each); filtering `saved_at` without `+05:30` on a UTC server shifts `PAY-1003` (`2026-12-12 02:00:00+05:30` / `2026-12-11 20:30:00 UTC`) into `2026-12-11`.
- **After fix:** Duplicate `REFUND` count is `0`; `PAY-1003` stays inside the `2026-12-12` IST window (`>= '2026-12-12 00:00:00+05:30'` and `< '2026-12-13 00:00:00+05:30'`); final table totals are `3 DEBIT` rows (`1600.00` INR) and `3 REFUND` rows (`1600.00` INR).

## Optional CLI Files and Closing OpenSpec Steps
- **Optional metadata files (not added in this manual browser walkthrough):** `.openspec.yaml` inside a change folder (auto-generated by the OpenSpec CLI) and `openspec/config.yaml` for project-wide rules.
- **Sync (optional):** Copy accepted rules from `openspec/changes/001-stop-double-refunds/specs/payment-checks/spec.md` into the durable capability spec at `openspec/specs/payment-checks/spec.md`.
- **Archive (mandatory to close a change):** Move `openspec/changes/001-stop-double-refunds/` into `openspec/changes/archive/2026-12-13-001-stop-double-refunds/` once checks pass so active changes stay clean.
