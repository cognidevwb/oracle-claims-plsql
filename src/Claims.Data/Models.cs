namespace Claims.Data;

/// A claim as the open-claims report returns it.
public sealed record OpenClaimRow(
    decimal ClaimId,
    string ClaimRef,
    DateTime IncidentDate,
    decimal ReserveAmount,
    decimal PaidAmount,
    string ProductCode);

/// Line counts and money totals for a single claim.
public sealed record ClaimSummary(decimal LineCount, decimal GrossTotal, decimal ApprovedSum);

/// A newly registered claim: its id and the reference the customer is told.
public sealed record RegisteredClaim(decimal ClaimId, string ClaimRef);

/// One premium invoice past its due date, with the customer who owes it.
public sealed record OverdueInvoiceRow(
    decimal InvoiceId,
    decimal PolicyId,
    DateTime DueDate,
    decimal Balance,
    string FullName);

/// A payment made against a claim.
public sealed record PaymentRow(
    decimal PaymentId,
    decimal Amount,
    string Method,
    DateTime PaidAt,
    string? Reference);

/// A policy on a customer's account.
public sealed record PolicyRow(
    decimal PolicyId,
    string ProductCode,
    string Status,
    decimal AnnualPremium,
    decimal SumInsured,
    DateTime? EffectiveTo);

/// A freshly issued policy and the premium it was rated at.
public sealed record IssuedPolicy(decimal PolicyId, decimal Premium);

/// A renewal: the new premium and the invoice raised for it.
public sealed record RenewedPolicy(decimal NewPremium, decimal InvoiceId);

/// Paid versus written premium for one product line.
public sealed record LossRatioRow(
    string ProductCode,
    decimal ClaimCount,
    decimal PaidTotal,
    decimal PremiumTotal);

/// How long an open claim has been open.
public sealed record ClaimAgeRow(
    decimal ClaimId,
    string ClaimRef,
    DateTime ReportedAt,
    decimal DaysOpen,
    decimal ReserveAmount);

/// Headline exposure for a product line.
public sealed record PortfolioExposure(decimal PolicyCount, decimal SumInsured, decimal Reserves);

/// A customer ranked by what their claims have cost.
public sealed record TopCustomerRow(
    decimal CustomerId,
    string FullName,
    decimal ClaimCount,
    decimal PaidTotal);
