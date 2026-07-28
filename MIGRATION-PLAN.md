# Stored procedures → .NET — migration plan

Deterministic map of every Oracle PL/SQL + SQL Server T-SQL stored procedure found in this project to the C# repository method that will replace it. Data access: **Dapper**; async: **yes**; target namespace: `Claims.Data`.

| Stored procedure | Dialect | C# method | Parameters (SQL → C#) | Tables | Returns |
| --- | --- | --- | --- | --- | --- |
| `pkg_claims.add_claim_line` | Oracle PL/SQL | `ClaimsRepository.AddClaimLineAsync` | IN `p_claim_id`→`claimId`<br>IN `p_category`→`category`<br>IN `p_gross_amount`→`grossAmount`<br>OUT `p_line_id`→`lineId` | claim_lines, dual | a scalar decimal |
| `pkg_claims.approve_claim_line` | Oracle PL/SQL | `ClaimsRepository.ApproveClaimLineAsync` | IN `p_claim_line_id`→`claimLineId`<br>IN `p_approved_amount`→`approvedAmount`<br>OUT `p_claim_total`→`claimTotal` | claim_lines | a scalar decimal |
| `pkg_claims.claim_summary` | Oracle PL/SQL | `ClaimsRepository.ClaimSummaryAsync` | IN `p_claim_id`→`claimId`<br>OUT `p_line_count`→`lineCount`<br>OUT `p_gross_total`→`grossTotal`<br>OUT `p_approved_sum`→`approvedSum` | claim_lines | several OUT values (a result record) |
| `pkg_claims.close_claim` | Oracle PL/SQL | `ClaimsRepository.CloseClaimAsync` | IN `p_claim_id`→`claimId`<br>IN `p_reason`→`reason`<br>OUT `p_final_paid`→`finalPaid` | audit_events, claims | a scalar decimal |
| `pkg_claims.list_open_claims` | Oracle PL/SQL | `ClaimsRepository.ListOpenClaimsAsync` | IN `p_policy_id`→`policyId`<br>OUT `p_cursor`→`cursor` | claims, policies | a row-returning result set |
| `pkg_claims.register_claim` | Oracle PL/SQL | `ClaimsRepository.RegisterClaimAsync` | IN `p_policy_id`→`policyId`<br>IN `p_incident_date`→`incidentDate`<br>IN `p_description`→`description`<br>OUT `p_claim_id`→`claimId`<br>OUT `p_claim_ref`→`claimRef` | audit_events, claims, dual | several OUT values (a result record) |
| `pkg_claims.set_reserve` | Oracle PL/SQL | `ClaimsRepository.SetReserveAsync` | IN `p_claim_id`→`claimId`<br>IN `p_reserve`→`reserve`<br>OUT `p_new_total`→`newTotal` | audit_events, claims | a scalar decimal |
| `pkg_payments.list_overdue_invoices` | Oracle PL/SQL | `PaymentsRepository.ListOverdueInvoicesAsync` | IN `p_as_of`→`asOf`<br>OUT `p_cursor`→`cursor` | customers, policies, premium_invoices | a row-returning result set |
| `pkg_payments.outstanding_premium` | Oracle PL/SQL | `PaymentsRepository.OutstandingPremiumAsync` | IN `p_policy_id`→`policyId` | premium_invoices | a scalar object |
| `pkg_payments.payment_history` | Oracle PL/SQL | `PaymentsRepository.PaymentHistoryAsync` | IN `p_claim_id`→`claimId`<br>OUT `p_cursor`→`cursor` | payments | a row-returning result set |
| `pkg_payments.post_premium` | Oracle PL/SQL | `PaymentsRepository.PostPremiumAsync` | IN `p_invoice_id`→`invoiceId`<br>IN `p_amount`→`amount`<br>OUT `p_new_balance`→`newBalance` | premium_invoices | a scalar decimal |
| `pkg_payments.reverse_payment` | Oracle PL/SQL | `PaymentsRepository.ReversePaymentAsync` | IN `p_payment_id`→`paymentId`<br>IN `p_reason`→`reason`<br>OUT `p_paid_total`→`paidTotal` | audit_events, claims, payments | a scalar decimal |
| `pkg_payments.settle_claim` | Oracle PL/SQL | `PaymentsRepository.SettleClaimAsync` | IN `p_claim_id`→`claimId`<br>IN `p_amount`→`amount`<br>IN `p_reference`→`reference`<br>OUT `p_paid_total`→`paidTotal` | claims, payments | a scalar decimal |
| `pkg_policy.endorse_policy` | Oracle PL/SQL | `PolicyRepository.EndorsePolicyAsync` | IN `p_policy_id`→`policyId`<br>IN `p_new_sum_insured`→`newSumInsured`<br>OUT `p_new_premium`→`newPremium` | audit_events, customers, policies | a scalar decimal |
| `pkg_policy.issue_policy` | Oracle PL/SQL | `PolicyRepository.IssuePolicyAsync` | IN `p_customer_id`→`customerId`<br>IN `p_product_code`→`productCode`<br>IN `p_sum_insured`→`sumInsured`<br>IN `p_effective_from`→`effectiveFrom`<br>OUT `p_policy_id`→`policyId`<br>OUT `p_premium`→`premium` | customers, dual, policies, premium_invoices | several OUT values (a result record) |
| `pkg_policy.lapse_policy` | Oracle PL/SQL | `PolicyRepository.LapsePolicyAsync` | IN `p_policy_id`→`policyId`<br>IN `p_lapse_date`→`lapseDate`<br>OUT `p_arrears`→`arrears` | audit_events, policies, premium_invoices | a scalar decimal |
| `pkg_policy.policies_for_customer` | Oracle PL/SQL | `PolicyRepository.PoliciesForCustomerAsync` | IN `p_customer_id`→`customerId`<br>OUT `p_cursor`→`cursor` | policies | a row-returning result set |
| `pkg_policy.rate_premium` | Oracle PL/SQL | `PolicyRepository.RatePremiumAsync` | IN `p_product_code`→`productCode`<br>IN `p_sum_insured`→`sumInsured`<br>IN `p_risk_band`→`riskBand` | — | a scalar object |
| `pkg_policy.renew_policy` | Oracle PL/SQL | `PolicyRepository.RenewPolicyAsync` | IN `p_policy_id`→`policyId`<br>IN `p_renew_from`→`renewFrom`<br>OUT `p_new_premium`→`newPremium`<br>OUT `p_invoice_id`→`invoiceId` | customers, dual, policies, premium_invoices | several OUT values (a result record) |
| `pkg_reporting.claims_ageing` | Oracle PL/SQL | `ReportingRepository.ClaimsAgeingAsync` | IN `p_as_of`→`asOf`<br>OUT `p_cursor`→`cursor` | claims | a row-returning result set |
| `pkg_reporting.loss_ratio_by_product` | Oracle PL/SQL | `ReportingRepository.LossRatioByProductAsync` | IN `p_from`→`from`<br>IN `p_to`→`to`<br>OUT `p_cursor`→`cursor` | claims, policies | a row-returning result set |
| `pkg_reporting.portfolio_exposure` | Oracle PL/SQL | `ReportingRepository.PortfolioExposureAsync` | IN `p_product_code`→`productCode`<br>OUT `p_policy_count`→`policyCount`<br>OUT `p_sum_insured`→`sumInsured`<br>OUT `p_reserves`→`reserves` | claims, policies | several OUT values (a result record) |
| `pkg_reporting.purge_audit_events` | Oracle PL/SQL | `ReportingRepository.PurgeAuditEventsAsync` | IN `p_older_than`→`olderThan`<br>OUT `p_removed`→`removed` | audit_events | a scalar decimal |
| `pkg_reporting.top_customers_by_claims` | Oracle PL/SQL | `ReportingRepository.TopCustomersByClaimsAsync` | IN `p_limit`→`limit`<br>OUT `p_cursor`→`cursor` | claims, customers, policies | a row-returning result set |

## Dialect quirks & porting notes

### `pkg_claims.add_claim_line` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_claims.approve_claim_line` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_claims.claim_summary` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_claims.close_claim` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_claims.list_open_claims` (Oracle PL/SQL)

- Oracle SYS_REFCURSOR OUT → return a materialized typed row list (do not surface a raw reader).
- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_claims.register_claim` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- This procedure stamps rows with the DATABASE server's clock (SYSDATE / GETDATE() / SYSUTCDATETIME()). Keep that function IN the SQL text so the timestamp still comes from the database — do NOT substitute `DateTime.Now`, which is the application server's clock in its local time zone.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_claims.set_reserve` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_payments.list_overdue_invoices` (Oracle PL/SQL)

- Oracle SYS_REFCURSOR OUT → return a materialized typed row list (do not surface a raw reader).
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_payments.outstanding_premium` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_payments.payment_history` (Oracle PL/SQL)

- Oracle SYS_REFCURSOR OUT → return a materialized typed row list (do not surface a raw reader).
- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_payments.post_premium` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_payments.reverse_payment` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_payments.settle_claim` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- This procedure stamps rows with the DATABASE server's clock (SYSDATE / GETDATE() / SYSUTCDATETIME()). Keep that function IN the SQL text so the timestamp still comes from the database — do NOT substitute `DateTime.Now`, which is the application server's clock in its local time zone.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_policy.endorse_policy` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_policy.issue_policy` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_policy.lapse_policy` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_policy.policies_for_customer` (Oracle PL/SQL)

- Oracle SYS_REFCURSOR OUT → return a materialized typed row list (do not surface a raw reader).
- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_policy.rate_premium` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_policy.renew_policy` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_reporting.claims_ageing` (Oracle PL/SQL)

- Oracle SYS_REFCURSOR OUT → return a materialized typed row list (do not surface a raw reader).
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_reporting.loss_ratio_by_product` (Oracle PL/SQL)

- Oracle SYS_REFCURSOR OUT → return a materialized typed row list (do not surface a raw reader).
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_reporting.portfolio_exposure` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_reporting.purge_audit_events` (Oracle PL/SQL)

- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

### `pkg_reporting.top_customers_by_claims` (Oracle PL/SQL)

- Oracle SYS_REFCURSOR OUT → return a materialized typed row list (do not surface a raw reader).
- NUMBER → decimal (not double) to preserve exact money/precision.
- Oracle is implicit-commit-free: keep the caller's transaction boundary; do not COMMIT inside the method.
- Dapper: use `DynamicParameters` for OUT/return values and `QueryAsync<T>` for result sets.

