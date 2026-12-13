# Tasks: 001-stop-double-refunds

- **OpenSpec Stage:** 4. Tasks
- **Real-World Actor (Owner):** Database Lead (AI can draft the checklist; Database Lead verifies order and safety)
- **Reviewed By:** QA Engineer
- **Solo Practice Hat:** Wearing the Database Lead hat before writing fix SQL
- **When:** Right after `design.md` is agreed and right before creating `sql/02_fix_and_checks.sql`
- **Where:** `sql/01_sample_tables.sql`, `proposal.md`, and `sql/02_fix_and_checks.sql`

## Why Order Matters
You cannot add a unique rule while duplicate rows are still sitting in the table—PostgreSQL will reject the index. Each step below runs in order so bad data is measured first, cleaned safely second, locked against future repeats third, and checked again at the end.

## Checklist

### 1. Keep every file telling the same story
- **Task:** Update `PAY-1003` in `sql/01_sample_tables.sql` and `proposal.md` to `2026-12-12 02:00:00+05:30` (`2026-12-11 20:30:00 UTC`).
- **Why:** Makes the sample data, proposal, spec, and design all show the exact same early-morning India time bug.
- **Done when:** Every file uses `PAY-1003` at `2026-12-12 02:00:00+05:30`.

### 2. Record the "before" problem counts
- **Task:** Run a read-only query grouping `REFUND` rows by `payment_ref` where count is greater than `1`.
- **Why:** Gives you proof of what was broken before deleting anything.
- **Done when:** `PAY-1002` shows up with `2` refund rows (`800.00` each).

### 3. Remove the extra retry refund safely
- **Task:** Delete duplicate `REFUND` rows while keeping the row with the smallest `entry_id` (the first refund saved).
- **Why:** Removes only the retry copy and keeps the real first refund intact.
- **Done when:** `PAY-1002` has `1` `DEBIT` row and `1` `REFUND` row.

### 4. Block repeat refunds at the database level
- **Task:** Create a partial unique index on `(payment_ref) WHERE entry_type = 'REFUND'`.
- **Why:** Stops future payment retries from saving a second refund for the same `payment_ref`, while still allowing one `DEBIT` and one `REFUND`.
- **Done when:** Trying to insert a second `REFUND` for `PAY-1002` fails with a unique violation error.

### 5. Speed up daily reports and keep IST dates accurate
- **Task:** Create a normal B-tree index on `saved_at`, then query `2026-12-12` using `saved_at >= '2026-12-12 00:00:00+05:30' AND saved_at < '2026-12-13 00:00:00+05:30'`.
- **Why:** Keeps `02:00:00+05:30` payments on `2026-12-12` even on a `UTC` server, and avoids wrapping `saved_at` in `DATE(...)` so PostgreSQL can use the index.
- **Done when:** `PAY-1003` appears in the `2026-12-12` IST report instead of shifting to `2026-12-11`.

### 6. Run the "after" count and rupee-total check
- **Task:** Re-run duplicate checks plus total row counts and rupee sums by `entry_type`.
- **Why:** Proves only the single duplicate retry refund (`800.00`) was removed and no valid rows changed.
- **Done when:** Duplicate refund count is `0` and all remaining rows match expected totals.
