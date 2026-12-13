-- Fake retail payment table for practice only (no real bank or customer data).
CREATE TABLE payment_entries (
    entry_id        BIGSERIAL PRIMARY KEY,
    payment_ref     TEXT NOT NULL,
    entry_type      TEXT NOT NULL CHECK (entry_type IN ('DEBIT', 'REFUND')),
    amount_inr      NUMERIC(12, 2) NOT NULL CHECK (amount_inr > 0),
    saved_at        TIMESTAMPTZ NOT NULL,
    report_day      DATE NOT NULL
);

-- Normal payment and its refund on the same day.
INSERT INTO payment_entries (payment_ref, entry_type, amount_inr, saved_at, report_day)
VALUES
    ('PAY-1001', 'DEBIT',  500.00, '2026-12-12 14:10:00+05:30', '2026-12-12'),
    ('PAY-1001', 'REFUND', 500.00, '2026-12-12 14:12:00+05:30', '2026-12-12'),

    -- Bug 1: Same refund saved twice after a retry.
    ('PAY-1002', 'DEBIT',  800.00, '2026-12-12 18:20:00+05:30', '2026-12-12'),
    ('PAY-1002', 'REFUND', 800.00, '2026-12-12 18:21:00+05:30', '2026-12-12'),
    ('PAY-1002', 'REFUND', 800.00, '2026-12-12 18:21:05+05:30', '2026-12-12'),

    -- Bug 2: Debit before midnight IST, refund just after midnight IST.
    ('PAY-1003', 'DEBIT',  300.00, '2026-12-12 23:59:55+05:30', '2026-12-12'),
    ('PAY-1003', 'REFUND', 300.00, '2026-12-13 00:00:05+05:30', '2026-12-13');
