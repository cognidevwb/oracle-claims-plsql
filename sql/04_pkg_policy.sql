-- ─────────────────────────────────────────────────────────────
--  PKG_POLICY — underwriting: quote, issue, endorse, lapse, renew.
--  Branching logic, a rating FUNCTION, and a renewal batch.
-- ─────────────────────────────────────────────────────────────

CREATE OR REPLACE PACKAGE pkg_policy IS

  FUNCTION rate_premium(
      p_product_code IN VARCHAR2,
      p_sum_insured  IN NUMBER,
      p_risk_band    IN VARCHAR2) RETURN NUMBER;

  PROCEDURE issue_policy(
      p_customer_id    IN  NUMBER,
      p_product_code   IN  VARCHAR2,
      p_sum_insured    IN  NUMBER,
      p_effective_from IN  DATE,
      p_policy_id      OUT NUMBER,
      p_premium        OUT NUMBER);

  PROCEDURE endorse_policy(
      p_policy_id       IN  NUMBER,
      p_new_sum_insured IN  NUMBER,
      p_new_premium     OUT NUMBER);

  PROCEDURE lapse_policy(
      p_policy_id  IN  NUMBER,
      p_lapse_date IN  DATE,
      p_arrears    OUT NUMBER);

  PROCEDURE renew_policy(
      p_policy_id   IN  NUMBER,
      p_renew_from  IN  DATE,
      p_new_premium OUT NUMBER,
      p_invoice_id  OUT NUMBER);

  PROCEDURE policies_for_customer(
      p_customer_id IN  NUMBER,
      p_cursor      OUT SYS_REFCURSOR);

END pkg_policy;
/

CREATE OR REPLACE PACKAGE BODY pkg_policy IS

  -- Base rate by product, loaded for risk band.
  FUNCTION rate_premium(
      p_product_code IN VARCHAR2,
      p_sum_insured  IN NUMBER,
      p_risk_band    IN VARCHAR2
  ) RETURN NUMBER IS
    v_base   NUMBER := 0.012;
    v_load   NUMBER := 1;
    v_result NUMBER;
  BEGIN
    IF p_product_code = 'HOME' THEN
      v_base := 0.009;
    ELSIF p_product_code = 'MOTOR' THEN
      v_base := 0.021;
    ELSIF p_product_code = 'TRAVEL' THEN
      v_base := 0.035;
    END IF;

    IF p_risk_band = 'HIGH' THEN
      v_load := 1.45;
    ELSIF p_risk_band = 'LOW' THEN
      v_load := 0.85;
    END IF;

    v_result := ROUND(p_sum_insured * v_base * v_load, 2);
    RETURN v_result;
  END rate_premium;

  -- Issue a policy and its first premium invoice.
  PROCEDURE issue_policy(
      p_customer_id    IN  NUMBER,
      p_product_code   IN  VARCHAR2,
      p_sum_insured    IN  NUMBER,
      p_effective_from IN  DATE,
      p_policy_id      OUT NUMBER,
      p_premium        OUT NUMBER
  ) IS
    v_band VARCHAR2(10);
    v_id   NUMBER;
  BEGIN
    SELECT risk_band INTO v_band
      FROM customers
     WHERE customer_id = p_customer_id;

    p_premium := rate_premium(p_product_code, p_sum_insured, v_band);

    SELECT seq_claim_id.NEXTVAL INTO v_id FROM dual;
    p_policy_id := v_id;

    INSERT INTO policies(policy_id, customer_id, product_code, status, effective_from,
                         effective_to, annual_premium, excess_amount, sum_insured)
      VALUES (v_id, p_customer_id, p_product_code, 'ACTIVE', p_effective_from,
              ADD_MONTHS(p_effective_from, 12), p_premium, 250, p_sum_insured);

    INSERT INTO premium_invoices(invoice_id, policy_id, due_date, amount_due, balance, status)
      VALUES (seq_invoice_id.NEXTVAL, v_id, p_effective_from, p_premium, p_premium, 'OPEN');
  END issue_policy;

  -- Change the sum insured mid-term and re-rate.
  PROCEDURE endorse_policy(
      p_policy_id       IN  NUMBER,
      p_new_sum_insured IN  NUMBER,
      p_new_premium     OUT NUMBER
  ) IS
    v_product VARCHAR2(20);
    v_band    VARCHAR2(10);
  BEGIN
    SELECT p.product_code, c.risk_band INTO v_product, v_band
      FROM policies p
      JOIN customers c ON c.customer_id = p.customer_id
     WHERE p.policy_id = p_policy_id;

    p_new_premium := rate_premium(v_product, p_new_sum_insured, v_band);

    UPDATE policies
       SET sum_insured    = p_new_sum_insured,
           annual_premium = p_new_premium
     WHERE policy_id = p_policy_id;

    INSERT INTO audit_events(event_id, entity_type, entity_id, event_type, detail, created_at)
      VALUES (seq_event_id.NEXTVAL, 'POLICY', p_policy_id, 'ENDORSED', TO_CHAR(p_new_sum_insured), SYSDATE);
  END endorse_policy;

  -- Lapse a policy for non-payment and report the arrears left behind.
  PROCEDURE lapse_policy(
      p_policy_id  IN  NUMBER,
      p_lapse_date IN  DATE,
      p_arrears    OUT NUMBER
  ) IS
  BEGIN
    UPDATE policies
       SET status       = 'LAPSED',
           effective_to = p_lapse_date
     WHERE policy_id = p_policy_id;

    SELECT NVL(SUM(balance), 0) INTO p_arrears
      FROM premium_invoices
     WHERE policy_id = p_policy_id
       AND status <> 'PAID';

    INSERT INTO audit_events(event_id, entity_type, entity_id, event_type, detail, created_at)
      VALUES (seq_event_id.NEXTVAL, 'POLICY', p_policy_id, 'LAPSED', TO_CHAR(p_arrears), SYSDATE);
  END lapse_policy;

  -- Roll a policy forward a year and raise the renewal invoice.
  PROCEDURE renew_policy(
      p_policy_id   IN  NUMBER,
      p_renew_from  IN  DATE,
      p_new_premium OUT NUMBER,
      p_invoice_id  OUT NUMBER
  ) IS
    v_product VARCHAR2(20);
    v_sum     NUMBER;
    v_band    VARCHAR2(10);
    v_inv     NUMBER;
  BEGIN
    SELECT p.product_code, p.sum_insured, c.risk_band INTO v_product, v_sum, v_band
      FROM policies p
      JOIN customers c ON c.customer_id = p.customer_id
     WHERE p.policy_id = p_policy_id;

    p_new_premium := rate_premium(v_product, v_sum, v_band);

    UPDATE policies
       SET status         = 'ACTIVE',
           effective_from = p_renew_from,
           effective_to   = ADD_MONTHS(p_renew_from, 12),
           annual_premium = p_new_premium
     WHERE policy_id = p_policy_id;

    SELECT seq_invoice_id.NEXTVAL INTO v_inv FROM dual;
    p_invoice_id := v_inv;

    INSERT INTO premium_invoices(invoice_id, policy_id, due_date, amount_due, balance, status)
      VALUES (v_inv, p_policy_id, p_renew_from, p_new_premium, p_new_premium, 'OPEN');
  END renew_policy;

  -- Every policy a customer holds, with its outstanding premium.
  PROCEDURE policies_for_customer(
      p_customer_id IN  NUMBER,
      p_cursor      OUT SYS_REFCURSOR
  ) IS
  BEGIN
    OPEN p_cursor FOR
      SELECT p.policy_id,
             p.product_code,
             p.status,
             p.annual_premium,
             p.sum_insured,
             p.effective_to
        FROM policies p
       WHERE p.customer_id = p_customer_id
       ORDER BY p.effective_from DESC;
  END policies_for_customer;

END pkg_policy;
/
