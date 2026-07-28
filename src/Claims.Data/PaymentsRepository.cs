using System.Data;
using Dapper;

namespace Claims.Data;

/// <summary>
/// Settlement and premium collection.
///
/// Every method delegates to the Oracle package <c>PKG_PAYMENTS</c> under
/// <c>sql/</c>. The rules about what a settlement does to a claim's reserve, and
/// how a premium payment moves an invoice's status, are all in the procedure.
/// </summary>
public sealed class PaymentsRepository
{
    private readonly IDbConnection _db;

    public PaymentsRepository(IDbConnection db) => _db = db;

    /// Backed by pkg_payments.settle_claim (IN p_claim_id, IN p_amount,
    /// IN p_reference, OUT p_paid_total).
    public async Task<decimal> SettleClaimAsync(
        decimal claimId, decimal amount, string reference, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_claim_id", claimId);
        p.Add("p_amount", amount);
        p.Add("p_reference", reference);
        p.Add("p_paid_total", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_payments.settle_claim", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("p_paid_total");
    }

    /// Backed by pkg_payments.post_premium (IN p_invoice_id, IN p_amount, OUT p_new_balance).
    public async Task<decimal> PostPremiumAsync(decimal invoiceId, decimal amount, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_invoice_id", invoiceId);
        p.Add("p_amount", amount);
        p.Add("p_new_balance", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_payments.post_premium", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("p_new_balance");
    }

    /// Backed by pkg_payments.reverse_payment (IN p_payment_id, IN p_reason, OUT p_paid_total).
    public async Task<decimal> ReversePaymentAsync(decimal paymentId, string reason, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_payment_id", paymentId);
        p.Add("p_reason", reason);
        p.Add("p_paid_total", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_payments.reverse_payment", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("p_paid_total");
    }

    /// Backed by the pkg_payments.outstanding_premium FUNCTION (IN p_policy_id, RETURN NUMBER).
    public async Task<decimal> OutstandingPremiumAsync(decimal policyId, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_policy_id", policyId);
        p.Add("result", dbType: DbType.Decimal, direction: ParameterDirection.ReturnValue);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_payments.outstanding_premium", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("result");
    }

    /// Backed by pkg_payments.list_overdue_invoices (IN p_as_of, OUT p_cursor SYS_REFCURSOR).
    public async Task<IReadOnlyList<OverdueInvoiceRow>> ListOverdueInvoicesAsync(
        DateTime asOf, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_as_of", asOf);
        p.Add("p_cursor", dbType: DbType.Object, direction: ParameterDirection.Output);

        var rows = await _db.QueryAsync<OverdueInvoiceRow>(new CommandDefinition(
            "pkg_payments.list_overdue_invoices", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return rows.AsList();
    }

    /// Backed by pkg_payments.payment_history (IN p_claim_id, OUT p_cursor SYS_REFCURSOR).
    public async Task<IReadOnlyList<PaymentRow>> PaymentHistoryAsync(
        decimal claimId, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_claim_id", claimId);
        p.Add("p_cursor", dbType: DbType.Object, direction: ParameterDirection.Output);

        var rows = await _db.QueryAsync<PaymentRow>(new CommandDefinition(
            "pkg_payments.payment_history", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return rows.AsList();
    }
}
