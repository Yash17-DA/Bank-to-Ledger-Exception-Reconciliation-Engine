USE Bank_Ledger_Reconciliation;
GO

CREATE OR ALTER VIEW dbo.vw_bank_ledger_reconciliation AS
WITH bank_prep AS (
    SELECT
        transaction_id,
        clean_reference,
        raw_reference,
        CAST(txn_date AS DATE) AS txn_date,
        CAST(amount AS DECIMAL(18,2)) AS amount,
        transaction_type,
        bank_account,
        description,
        ISNULL(is_duplicate_flag, 0) AS is_duplicate_flag
    FROM dbo.clean_bank
    WHERE clean_reference IS NOT NULL
),
ledger_prep AS (
    SELECT
        transaction_id,
        clean_reference,
        raw_reference,
        CAST(txn_date AS DATE) AS txn_date,
        CAST(amount AS DECIMAL(18,2)) AS amount,
        transaction_type,
        bank_account,
        description,
        ISNULL(is_duplicate_flag, 0) AS is_duplicate_flag
    FROM dbo.clean_ledger
    WHERE clean_reference IS NOT NULL
),
joined_data AS (
    SELECT
        COALESCE(b.clean_reference, l.clean_reference)        AS reconciliation_ref,
        COALESCE(b.bank_account, l.bank_account)              AS bank_account,
        COALESCE(b.transaction_type, l.transaction_type)      AS transaction_type,

        b.transaction_id                                      AS bank_txn_id,
        l.transaction_id                                      AS ledger_txn_id,

        b.txn_date                                            AS bank_date,
        l.txn_date                                            AS ledger_date,
        DATEDIFF(
            DAY,
            COALESCE(l.txn_date, b.txn_date),
            COALESCE(b.txn_date, l.txn_date)
        )                                                     AS date_diff_days,

        b.amount                                              AS bank_amount,
        l.amount                                              AS ledger_amount,
        CAST(
            COALESCE(b.amount, 0) - COALESCE(l.amount, 0)
            AS DECIMAL(18,2)
        )                                                     AS amount_diff,
        CAST(
            ABS(COALESCE(b.amount, 0) - COALESCE(l.amount, 0))
            AS DECIMAL(18,2)
        )                                                     AS abs_amount_diff,

        COALESCE(b.is_duplicate_flag, 0)                      AS bank_dup_flag,
        COALESCE(l.is_duplicate_flag, 0)                      AS ledger_dup_flag,
        COALESCE(b.description, l.description)                AS description
    FROM bank_prep b
    FULL OUTER JOIN ledger_prep l
        ON b.clean_reference = l.clean_reference
)
SELECT
    reconciliation_ref,
    bank_account,
    transaction_type,
    bank_txn_id,
    ledger_txn_id,
    bank_date,
    ledger_date,
    date_diff_days,
    ABS(date_diff_days)                                       AS abs_date_diff_days,
    bank_amount,
    ledger_amount,
    amount_diff,
    abs_amount_diff,
    bank_dup_flag,
    ledger_dup_flag,
    description,

    CASE
        WHEN bank_txn_id IS NULL AND ledger_txn_id IS NOT NULL
            THEN 'Break - Unmatched in Bank'
        WHEN ledger_txn_id IS NULL AND bank_txn_id IS NOT NULL
            THEN 'Break - Unmatched in Ledger'
        WHEN bank_dup_flag = 1 OR ledger_dup_flag = 1
            THEN 'Break - Potential Duplicate'
        WHEN ABS(COALESCE(bank_amount, 0) - COALESCE(ledger_amount, 0)) > 0.01
            THEN 'Break - Amount Discrepancy'
        WHEN ABS(COALESCE(bank_amount, 0) - COALESCE(ledger_amount, 0)) > 0
             AND ABS(COALESCE(bank_amount, 0) - COALESCE(ledger_amount, 0)) <= 0.01
            THEN 'Break - Minor Rounding (<= 0.01)'
        WHEN bank_date <> ledger_date
            THEN 'Break - Timing / Date Mismatch'
        ELSE 'Matched'
    END AS recon_status,

    CAST(
        CASE
            WHEN bank_txn_id IS NULL THEN COALESCE(ledger_amount, 0)
            WHEN ledger_txn_id IS NULL THEN COALESCE(bank_amount, 0)
            WHEN bank_dup_flag = 1 OR ledger_dup_flag = 1
                THEN CASE WHEN COALESCE(bank_amount, 0) >= COALESCE(ledger_amount, 0)
                          THEN COALESCE(bank_amount, 0) ELSE COALESCE(ledger_amount, 0) END
            WHEN bank_amount <> ledger_amount
                THEN ABS(COALESCE(bank_amount, 0) - COALESCE(ledger_amount, 0))
            WHEN bank_date <> ledger_date
                THEN COALESCE(bank_amount, ledger_amount, 0)
            ELSE 0
        END
    AS DECIMAL(18,2)) AS exposure_amount,

    CASE
        WHEN DATEDIFF(DAY, COALESCE(bank_date, ledger_date), CAST(GETDATE() AS DATE)) <= 1
            THEN '0-1 Days'
        WHEN DATEDIFF(DAY, COALESCE(bank_date, ledger_date), CAST(GETDATE() AS DATE)) <= 5
            THEN '2-5 Days'
        ELSE '5+ Days Escalation'
    END AS aging_bucket
FROM joined_data;
GO