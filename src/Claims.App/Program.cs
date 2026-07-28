using System.Data;
using Claims.Data;

// A walk through the claim lifecycle, exercising each repository.
//
// The repositories are constructed against an IDbConnection the host supplies
// (Oracle.ManagedDataAccess in production). This sample builds the object graph
// and prints the plan of work rather than opening a real connection, so the
// project compiles and runs anywhere.

IDbConnection? db = null;

var claims = new ClaimsRepository(db!);
var payments = new PaymentsRepository(db!);
var policies = new PolicyRepository(db!);
var reporting = new ReportingRepository(db!);

Console.WriteLine("Claims platform — data access wired:");
Console.WriteLine($"  {nameof(ClaimsRepository)}     → PKG_CLAIMS      ({claims.GetType().GetMethods().Length} members)");
Console.WriteLine($"  {nameof(PaymentsRepository)}   → PKG_PAYMENTS    ({payments.GetType().GetMethods().Length} members)");
Console.WriteLine($"  {nameof(PolicyRepository)}     → PKG_POLICY      ({policies.GetType().GetMethods().Length} members)");
Console.WriteLine($"  {nameof(ReportingRepository)}  → PKG_REPORTING   ({reporting.GetType().GetMethods().Length} members)");
Console.WriteLine();
Console.WriteLine("Business logic currently lives in the Oracle packages under sql/.");
