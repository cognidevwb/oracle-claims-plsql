# oracle-claims-plsql

An insurance claims platform whose business logic lives in **Oracle PL/SQL stored procedures**, with a .NET 9 data layer that does nothing but call them.

This is a test corpus for the **"Move stored procedures to .NET"** playbook: the workbench reads every procedure, maps it to the repository method that should replace it, and ports the logic out of PL/SQL and into C# — one procedure at a time, each compiled before the next.

## What's here

```
sql/                          24 procedures + functions across 4 packages
  01_schema.sql               7 tables, sequences, indexes
  02_pkg_claims.sql           register → reserve → assess → settle → close
  03_pkg_payments.sql         claim settlement + premium collection
  04_pkg_policy.sql           quote → issue → endorse → lapse → renew
  05_pkg_reporting.sql        loss ratios, ageing, exposure, housekeeping

src/Claims.Data/              the .NET side — four repositories, one per package
  ClaimsRepository.cs         7 methods, every one a wrapper over PKG_CLAIMS
  PaymentsRepository.cs       6 methods over PKG_PAYMENTS
  PolicyRepository.cs         6 methods over PKG_POLICY
  ReportingRepository.cs      5 methods over PKG_REPORTING
  Models.cs                   the row/result records the reports return

src/Claims.App/               a console host that wires the repositories together
```

## The starting state

Every repository method today is a thin marshalling shim. This is the shape the migration exists to remove:

```csharp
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
```

Nothing in C# knows what a reserve is. `PKG_CLAIMS.SET_RESERVE` updates the claim, re-reads the exposure and writes an audit row — and none of that is visible or testable from the application.

## What the corpus covers

Deliberately varied, so the migration has to handle more than one shape:

| | |
| --- | --- |
| `IN` / `OUT` parameters | throughout — including procedures with 3 `OUT` scalars (`claim_summary`, `portfolio_exposure`) |
| `SYS_REFCURSOR` result sets | 7 procedures, several over multi-table joins |
| Multi-statement writes | 13 procedures write; `register_claim`, `settle_claim` and `reverse_payment` touch several tables in one call |
| Standalone `FUNCTION`s | `rate_premium`, `outstanding_premium` — scalar returns, not `OUT` params |
| Branching business rules | `rate_premium`'s product/risk matrix, `approve_claim_line`'s cap at gross |
| Server-clock writes | `SYSDATE` stamped into `payments.paid_at` and `audit_events.created_at` |
| Cross-package calls | `pkg_policy.issue_policy` and `renew_policy` both call `rate_premium` |
| `DELETE` + rowcount | `purge_audit_events` returns `SQL%ROWCOUNT` |

## Running it through the playbook

1. Open the repo in CogniDev Workbench (**Open from GitHub → cognidevwb/oracle-claims-plsql**).
2. Run **Understand** so the structural shards exist.
3. Run **Move stored procedures to .NET**.

The run plans one task per procedure, ports each into the repository that already calls it, compiles after every one, and finishes with a coverage report reconciling all 24 procedures against the delivered C# — including that each one still writes the tables it used to write.

## Building

```bash
dotnet build -c Release
```

No database is required to build or run the console host; it wires the object graph and prints what is registered.
