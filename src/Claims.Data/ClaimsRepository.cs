using System.Data;
using Dapper;

namespace Claims.Data;

/// <summary>
/// Claim lifecycle data access.
///
/// TODAY every method here is a thin wrapper: the business logic lives in the
/// Oracle package <c>PKG_CLAIMS</c> under <c>sql/</c>, and these methods only
/// marshal parameters in and out of it. Nothing in this class knows what a
/// reserve is, how a line is capped, or what closing a claim writes.
/// </summary>
public sealed class ClaimsRepository
{
    private readonly IDbConnection _db;

    public ClaimsRepository(IDbConnection db) => _db = db;

    /// Backed by pkg_claims.register_claim (IN p_policy_id, IN p_incident_date,
    /// IN p_description, OUT p_claim_id, OUT p_claim_ref).
    public async Task<RegisteredClaim> RegisterClaimAsync(
        decimal policyId, DateTime incidentDate, string description, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_policy_id", policyId);
        p.Add("p_incident_date", incidentDate);
        p.Add("p_description", description);
        p.Add("p_claim_id", dbType: DbType.Decimal, direction: ParameterDirection.Output);
        p.Add("p_claim_ref", dbType: DbType.String, direction: ParameterDirection.Output, size: 30);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_claims.register_claim", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return new RegisteredClaim(p.Get<decimal>("p_claim_id"), p.Get<string>("p_claim_ref"));
    }

    /// Backed by pkg_claims.set_reserve (IN p_claim_id, IN p_reserve, OUT p_new_total).
    public async Task<decimal> SetReserveAsync(decimal claimId, decimal reserve, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_claim_id", claimId);
        p.Add("p_reserve", reserve);
        p.Add("p_new_total", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_claims.set_reserve", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("p_new_total");
    }

    /// Backed by pkg_claims.add_claim_line (IN p_claim_id, IN p_category,
    /// IN p_gross_amount, OUT p_line_id).
    public async Task<decimal> AddClaimLineAsync(
        decimal claimId, string category, decimal grossAmount, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_claim_id", claimId);
        p.Add("p_category", category);
        p.Add("p_gross_amount", grossAmount);
        p.Add("p_line_id", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_claims.add_claim_line", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("p_line_id");
    }

    /// Backed by pkg_claims.approve_claim_line (IN p_claim_line_id,
    /// IN p_approved_amount, OUT p_claim_total).
    public async Task<decimal> ApproveClaimLineAsync(
        decimal claimLineId, decimal approvedAmount, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_claim_line_id", claimLineId);
        p.Add("p_approved_amount", approvedAmount);
        p.Add("p_claim_total", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_claims.approve_claim_line", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("p_claim_total");
    }

    /// Backed by pkg_claims.close_claim (IN p_claim_id, IN p_reason, OUT p_final_paid).
    public async Task<decimal> CloseClaimAsync(decimal claimId, string reason, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_claim_id", claimId);
        p.Add("p_reason", reason);
        p.Add("p_final_paid", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_claims.close_claim", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("p_final_paid");
    }

    /// Backed by pkg_claims.list_open_claims (IN p_policy_id, OUT p_cursor SYS_REFCURSOR).
    public async Task<IReadOnlyList<OpenClaimRow>> ListOpenClaimsAsync(
        decimal policyId, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_policy_id", policyId);
        p.Add("p_cursor", dbType: DbType.Object, direction: ParameterDirection.Output);

        var rows = await _db.QueryAsync<OpenClaimRow>(new CommandDefinition(
            "pkg_claims.list_open_claims", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return rows.AsList();
    }

    /// Backed by pkg_claims.claim_summary (IN p_claim_id, OUT p_line_count,
    /// OUT p_gross_total, OUT p_approved_sum).
    public async Task<ClaimSummary> ClaimSummaryAsync(decimal claimId, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_claim_id", claimId);
        p.Add("p_line_count", dbType: DbType.Decimal, direction: ParameterDirection.Output);
        p.Add("p_gross_total", dbType: DbType.Decimal, direction: ParameterDirection.Output);
        p.Add("p_approved_sum", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_claims.claim_summary", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return new ClaimSummary(
            p.Get<decimal>("p_line_count"),
            p.Get<decimal>("p_gross_total"),
            p.Get<decimal>("p_approved_sum"));
    }
}
