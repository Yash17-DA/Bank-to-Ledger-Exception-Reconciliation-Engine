SELECT
    recon_status,
    COUNT(*) AS record_count,
    SUM(exposure_amount) AS total_exposure
FROM dbo.vw_bank_ledger_reconciliation
GROUP BY recon_status
ORDER BY record_count DESC;