using System.Data;
using Dapper;

namespace Claims.Data;

/// <summary>
/// The read side — loss ratios, ageing, exposure — plus one housekeeping job.
///
/// Every method delegates to the Oracle package <c>PKG_REPORTING</c> under
/// <c>sql/</c>. The aggregation and the bucketing live in the procedures.
/// </summary>
public sealed class ReportingRepository
{
    private readonly IDbConnection _db;

    public ReportingRepository(IDbConnection db) => _db = db;

    /// Backed by pkg_reporting.loss_ratio_by_product (IN p_from, IN p_to,
    /// OUT p_cursor SYS_REFCURSOR).
    public async Task<IReadOnlyList<LossRatioRow>> LossRatioByProductAsync(
        DateTime from, DateTime to, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_from", from);
        p.Add("p_to", to);
        p.Add("p_cursor", dbType: DbType.Object, direction: ParameterDirection.Output);

        var rows = await _db.QueryAsync<LossRatioRow>(new CommandDefinition(
            "pkg_reporting.loss_ratio_by_product", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return rows.AsList();
    }

    /// Backed by pkg_reporting.claims_ageing (IN p_as_of, OUT p_cursor SYS_REFCURSOR).
    public async Task<IReadOnlyList<ClaimAgeRow>> ClaimsAgeingAsync(
        DateTime asOf, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_as_of", asOf);
        p.Add("p_cursor", dbType: DbType.Object, direction: ParameterDirection.Output);

        var rows = await _db.QueryAsync<ClaimAgeRow>(new CommandDefinition(
            "pkg_reporting.claims_ageing", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return rows.AsList();
    }

    /// Backed by pkg_reporting.portfolio_exposure (IN p_product_code,
    /// OUT p_policy_count, OUT p_sum_insured, OUT p_reserves).
    public async Task<PortfolioExposure> PortfolioExposureAsync(
        string productCode, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_product_code", productCode);
        p.Add("p_policy_count", dbType: DbType.Decimal, direction: ParameterDirection.Output);
        p.Add("p_sum_insured", dbType: DbType.Decimal, direction: ParameterDirection.Output);
        p.Add("p_reserves", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_reporting.portfolio_exposure", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return new PortfolioExposure(
            p.Get<decimal>("p_policy_count"),
            p.Get<decimal>("p_sum_insured"),
            p.Get<decimal>("p_reserves"));
    }

    /// Backed by pkg_reporting.top_customers_by_claims (IN p_limit,
    /// OUT p_cursor SYS_REFCURSOR).
    public async Task<IReadOnlyList<TopCustomerRow>> TopCustomersByClaimsAsync(
        decimal limit, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_limit", limit);
        p.Add("p_cursor", dbType: DbType.Object, direction: ParameterDirection.Output);

        var rows = await _db.QueryAsync<TopCustomerRow>(new CommandDefinition(
            "pkg_reporting.top_customers_by_claims", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return rows.AsList();
    }

    /// Backed by pkg_reporting.purge_audit_events (IN p_older_than, OUT p_removed).
    public async Task<decimal> PurgeAuditEventsAsync(DateTime olderThan, CancellationToken ct = default)
    {
        var p = new DynamicParameters();
        p.Add("p_older_than", olderThan);
        p.Add("p_removed", dbType: DbType.Decimal, direction: ParameterDirection.Output);

        await _db.ExecuteAsync(new CommandDefinition(
            "pkg_reporting.purge_audit_events", p,
            commandType: CommandType.StoredProcedure, cancellationToken: ct));

        return p.Get<decimal>("p_removed");
    }
}
