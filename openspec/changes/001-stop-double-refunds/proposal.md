# Proposal: Stop Double Refunds and UTC Date Shifts

- **OpenSpec Stage:** 1. Propose
- **Real-World Actor (Owner):** Product Manager / Operations Lead
- **Reviewed By:** Database Lead & Engineering Manager
- **Solo Practice Hat:** Wearing the Operations Lead hat in this repo
- **When:** First, right after a daily total mismatch is spotted and before writing fix SQL
- **Where:** `payment_entries` table (`sql/01_sample_tables.sql`)

## Why
1. A retry saved the same `REFUND` twice for `PAY-1002`, inflating daily refund totals.
2. `PAY-1003` was saved at `2026-12-12 02:00:00+05:30` (`2026-12-11 20:30:00 UTC`); filtering without `+05:30` on a UTC database server shifts it into `2026-12-11`, and wrapping `saved_at` in `DATE(...)` skips indexes.

## What Changes
- Block more than one `REFUND` row for the same `payment_ref`.
- Filter daily totals using an index-friendly IST time range (`>=` start and `<` next midnight) instead of wrapping `saved_at` in `DATE(...)`.
- Add simple count and rupee-total checks to prove no valid rows were lost.

## Out of Scope
- Partial refunds (multiple smaller refunds for one payment) are left for a future change.
