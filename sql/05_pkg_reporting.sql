-- ─────────────────────────────────────────────────────────────
--  PKG_REPORTING — the read side: loss ratios, ageing, exposure.
--  Aggregates, ref cursors, and one procedure that only returns scalars.
-- ─────────────────────────────────────────────────────────────

CREATE OR REPLACE PACKAGE pkg_reporting IS

  PROCEDURE loss_ratio_by_product(
      p_from   IN  DATE,
      p_to     IN  DATE,
      p_cursor OUT SYS_REFCURSOR);

  PROCEDURE claims_ageing(
      p_as_of  IN  DATE,
      p_cursor OUT SYS_REFCURSOR);

  PROCEDURE portfolio_exposure(
      p_product_code IN  VARCHAR2,
      p_policy_count OUT NUMBER,
      p_sum_insured  OUT NUMBER,
      p_reserves     OUT NUMBER);

  PROCEDURE top_customers_by_claims(
      p_limit  IN  NUMBER,
      p_cursor OUT SYS_REFCURSOR);

  PROCEDURE purge_audit_events(
      p_older_than IN  DATE,
      p_removed    OUT NUMBER);

END pkg_reporting;
/

CREATE OR REPLACE PACKAGE BODY pkg_reporting IS

  -- Paid versus earned premium, per product, over a window.
  PROCEDURE loss_ratio_by_product(
      p_from   IN  DATE,
      p_to     IN  DATE,
      p_cursor OUT SYS_REFCURSOR
  ) IS
  BEGIN
    OPEN p_cursor FOR
      SELECT p.product_code,
             COUNT(c.claim_id)         AS claim_count,
             NVL(SUM(c.paid_amount),0) AS paid_total,
             NVL(SUM(p.annual_premium),0) AS premium_total
        FROM policies p
        JOIN claims c ON c.policy_id = p.policy_id
       WHERE c.incident_date BETWEEN p_from AND p_to
       GROUP BY p.product_code
       ORDER BY p.product_code;
  END loss_ratio_by_product;

  -- Open claims bucketed by how long they have been open.
  PROCEDURE claims_ageing(
      p_as_of  IN  DATE,
      p_cursor OUT SYS_REFCURSOR
  ) IS
  BEGIN
    OPEN p_cursor FOR
      SELECT c.claim_id,
             c.claim_ref,
             c.reported_at,
             TRUNC(p_as_of - c.reported_at) AS days_open,
             c.reserve_amount
        FROM claims c
       WHERE c.status = 'OPEN'
       ORDER BY days_open DESC;
  END claims_ageing;

  -- Headline exposure numbers for one product line.
  PROCEDURE portfolio_exposure(
      p_product_code IN  VARCHAR2,
      p_policy_count OUT NUMBER,
      p_sum_insured  OUT NUMBER,
      p_reserves     OUT NUMBER
  ) IS
  BEGIN
    SELECT COUNT(*), NVL(SUM(sum_insured), 0)
      INTO p_policy_count, p_sum_insured
      FROM policies
     WHERE product_code = p_product_code
       AND status = 'ACTIVE';

    SELECT NVL(SUM(c.reserve_amount), 0) INTO p_reserves
      FROM claims c
      JOIN policies p ON p.policy_id = c.policy_id
     WHERE p.product_code = p_product_code
       AND c.status = 'OPEN';
  END portfolio_exposure;

  -- Customers ranked by what they have cost us.
  PROCEDURE top_customers_by_claims(
      p_limit  IN  NUMBER,
      p_cursor OUT SYS_REFCURSOR
  ) IS
  BEGIN
    OPEN p_cursor FOR
      SELECT cu.customer_id,
             cu.full_name,
             COUNT(cl.claim_id)          AS claim_count,
             NVL(SUM(cl.paid_amount), 0) AS paid_total
        FROM customers cu
        JOIN policies po ON po.customer_id = cu.customer_id
        JOIN claims cl ON cl.policy_id = po.policy_id
       GROUP BY cu.customer_id, cu.full_name
       ORDER BY paid_total DESC
       FETCH FIRST p_limit ROWS ONLY;
  END top_customers_by_claims;

  -- Housekeeping: drop audit rows older than a cutoff, report how many went.
  PROCEDURE purge_audit_events(
      p_older_than IN  DATE,
      p_removed    OUT NUMBER
  ) IS
  BEGIN
    DELETE FROM audit_events
     WHERE created_at < p_older_than;

    p_removed := SQL%ROWCOUNT;
  END purge_audit_events;

END pkg_reporting;
/
