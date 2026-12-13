-- OpenSpec Stage: 5. Apply & Verify
-- Real-World Actors: Database Engineer (applies fix) + QA Engineer (signs off checks)

-- Task 2: Before-fix check (expect PAY-1002 with refund_count = 2).
SELECT payment_ref, COUNT(*) AS refund_count, SUM(amount_inr) AS refund_inr
FROM payment_entries
WHERE entry_type = 'REFUND'
GROUP BY payment_ref
HAVING COUNT(*) > 1;

-- Task 3: Remove extra retry REFUND rows, keeping the earliest entry_id.
DELETE FROM payment_entries p
USING (
    SELECT payment_ref, MIN(entry_id) AS keep_entry_id
    FROM payment_entries
    WHERE entry_type = 'REFUND'
    GROUP BY payment_ref
    HAVING COUNT(*) > 1
) dup
WHERE p.payment_ref = dup.payment_ref
  AND p.entry_type = 'REFUND'
  AND p.entry_id > dup.keep_entry_id;

-- Task 4: Block future repeat REFUND rows for the same payment_ref.
CREATE UNIQUE INDEX uq_payment_one_refund
    ON payment_entries (payment_ref)
    WHERE entry_type = 'REFUND';

-- Task 5: Index saved_at and filter 2026-12-12 using explicit IST (+05:30) bounds.
CREATE INDEX idx_payment_entries_saved_at
    ON payment_entries (saved_at);

SELECT entry_id, payment_ref, entry_type, amount_inr, saved_at
FROM payment_entries
WHERE saved_at >= '2026-12-12 00:00:00+05:30'
  AND saved_at <  '2026-12-13 00:00:00+05:30'
ORDER BY saved_at, entry_id;

-- Task 6A: After-fix duplicate check (expect 0 rows).
SELECT payment_ref, COUNT(*) AS refund_count
FROM payment_entries
WHERE entry_type = 'REFUND'
GROUP BY payment_ref
HAVING COUNT(*) > 1;

-- Task 6B: After-fix row counts and rupee totals
-- (expect DEBIT: 3 rows / 1600.00 INR; REFUND: 3 rows / 1600.00 INR).
SELECT entry_type, COUNT(*) AS row_count, SUM(amount_inr) AS total_inr
FROM payment_entries
GROUP BY entry_type
ORDER BY entry_type;
