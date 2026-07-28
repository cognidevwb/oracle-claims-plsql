using System.Data;
using Dapper;

namespace Claims.Data;

/// <summary>
/// Underwriting data access — quote, issue, endorse, lapse, renew.
///
/// Every method delegates to the Oracle package <c>PKG_POLICY</c> under
/// <c>sql/</c>. The rating table, the risk loadings and the renewal rules all
/// live in PL/SQL; this class only passes arguments through.
/// </summary>
public sealed class PolicyRepository
{
    private readonly IDbConnection _db;

    public PolicyRepository(IDbConnection db) => _db = db;

    /// Backed by the pkg_policy.rate_premium FUNCTION (IN p_product_code,
    /// IN p_sum_insured, IN p_risk_band, RETURN NUMBER).
    public async Task<decimal> RatePremiumAsync(
        string productCode, decimal sumInsured, string riskBand, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_product_code", productCode);
        p.Add("p_sum_insured", sumInsured);
        p.Add("p_risk_band", riskBand);
        p.Add("result", dbType: DbType.Decimal, direction: ParameterDirection.ReturnValue);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_policy.rate_premium", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("result");
    }

    /// Backed by pkg_policy.issue_policy (IN p_customer_id, IN p_product_code,
    /// IN p_sum_insured, IN p_effective_from, OUT p_policy_id, OUT p_premium).
    public async Task<IssuedPolicy> IssuePolicyAsync(
        decimal customerId, string productCode, decimal sumInsured, DateTime effectiveFrom,
        CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_customer_id", customerId);
        p.Add("p_product_code", productCode);
        p.Add("p_sum_insured", sumInsured);
        p.Add("p_effective_from", effectiveFrom);
        p.Add("p_policy_id", dbType: DbType.Decimal, direction: ParameterDirection.Output);
        p.Add("p_premium", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_policy.issue_policy", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return new IssuedPolicy(p.Get<decimal>("p_policy_id"), p.Get<decimal>("p_premium"));
    }

    /// Backed by pkg_policy.endorse_policy (IN p_policy_id, IN p_new_sum_insured,
    /// OUT p_new_premium).
    public async Task<decimal> EndorsePolicyAsync(
        decimal policyId, decimal newSumInsured, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_policy_id", policyId);
        p.Add("p_new_sum_insured", newSumInsured);
        p.Add("p_new_premium", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_policy.endorse_policy", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("p_new_premium");
    }

    /// Backed by pkg_policy.lapse_policy (IN p_policy_id, IN p_lapse_date, OUT p_arrears).
    public async Task<decimal> LapsePolicyAsync(
        decimal policyId, DateTime lapseDate, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_policy_id", policyId);
        p.Add("p_lapse_date", lapseDate);
        p.Add("p_arrears", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_policy.lapse_policy", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("p_arrears");
    }

    /// Backed by pkg_policy.renew_policy (IN p_policy_id, IN p_renew_from,
    /// OUT p_new_premium, OUT p_invoice_id).
    public async Task<RenewedPolicy> RenewPolicyAsync(
        decimal policyId, DateTime renewFrom, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_policy_id", policyId);
        p.Add("p_renew_from", renewFrom);
        p.Add("p_new_premium", dbType: DbType.Decimal, direction: ParameterDirection.Output);
        p.Add("p_invoice_id", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_policy.renew_policy", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return new RenewedPolicy(p.Get<decimal>("p_new_premium"), p.Get<decimal>("p_invoice_id"));
    }

    /// Backed by pkg_policy.policies_for_customer (IN p_customer_id,
    /// OUT p_cursor SYS_REFCURSOR).
    public async Task<IReadOnlyList<PolicyRow>> PoliciesForCustomerAsync(
        decimal customerId, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_customer_id", customerId);
        p.Add("p_cursor", dbType: DbType.Object, direction: ParameterDirection.Output);

        var rows = await _db.QueryAsync<PolicyRow>(new CommandDefinition(
            "pkg_policy.policies_for_customer", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return rows.AsList();
    }
}
