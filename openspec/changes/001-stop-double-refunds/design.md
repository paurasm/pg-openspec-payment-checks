# Design: Database Guardrails and IST Range Query

- **OpenSpec Stage:** 3. Design
- **Real-World Actor (Owner):** Database Lead
- **Reviewed By:** Senior App Engineer / Data Architect
- **Solo Practice Hat:** Playing my real-world Database Lead role
- **When:** After `specs/payment-checks/spec.md` is agreed and before editing fix SQL
- **Where:** `payment_entries` table and daily report query

## 1. Stop Repeat Refunds at the Table Level
- **Choice:** Clean existing duplicate `REFUND` rows first, then add a partial unique index on `(payment_ref) WHERE entry_type = 'REFUND'`.
- **Why:** Even if a payment retry sends the same refund twice, PostgreSQL rejects the second row automatically while still allowing one `DEBIT` and one `REFUND` for the same `payment_ref`.
- **Other engines (quick note):** MySQL and Oracle do not support `WHERE` inside `CREATE UNIQUE INDEX` the same way; there you use a generated/virtual column or function-based unique index.

## 2. Keep Early-Morning IST Payments on the Right Day (and Fast)
- **Choice:** Add a B-tree index on `saved_at`, and filter daily reports with explicit `+05:30` bounds:
  `saved_at >= '2026-12-12 00:00:00+05:30' AND saved_at < '2026-12-13 00:00:00+05:30'`.
- **Why:**
  1. A `2026-12-12 02:00:00+05:30` row is stored as `2026-12-11 20:30:00 UTC`; writing `+05:30` prevents a UTC server from shifting it into `2026-12-11`.
  2. Leaving `saved_at` unwrapped (no `DATE(saved_at)`) lets PostgreSQL use the index instead of scanning every row.
