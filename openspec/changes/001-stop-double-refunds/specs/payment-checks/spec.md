# Spec Delta: Payment Checks

- **OpenSpec Stage:** 2. Specify (Delta Rules)
- **Real-World Actor (Owner):** Business Analyst (BA)
- **Reviewed By:** Operations Lead, Database Lead & QA Lead
- **Solo Practice Hat:** Wearing the Business Analyst hat in this repo
- **When:** After `proposal.md` is approved and before `design.md` starts
- **Where:** `openspec/changes/001-stop-double-refunds/specs/payment-checks/spec.md`

## ADDED Requirements

### Requirement: One full refund per payment
The database SHALL allow at most one `REFUND` entry for a given `payment_ref`.

#### Scenario: Retry sends the same refund twice
- **WHEN** a second `REFUND` row is inserted for `PAY-1002`
- **THEN** PostgreSQL rejects the duplicate row instead of saving it twice

### Requirement: Explicit IST day boundary (avoid UTC shift and full-table scan)
Daily reports SHALL filter `saved_at` with explicit `+05:30` range bounds (`>=` day start and `<` next day start) instead of `DATE(saved_at)`.

#### Scenario: Early-morning IST payment on a UTC database server
- **WHEN** a payment is saved at `2026-12-12 02:00:00+05:30` (`2026-12-11 20:30:00 UTC`) and the report runs for `2026-12-12` IST
- **THEN** the payment is counted in `2026-12-12` (not shifted into `2026-12-11`) and PostgreSQL can use an index on `saved_at`
