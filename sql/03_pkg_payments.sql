-- ─────────────────────────────────────────────────────────────
--  PKG_PAYMENTS — settling claims and collecting premium.
--  Multi-statement writes, a scalar FUNCTION, a ref-cursor report.
-- ─────────────────────────────────────────────────────────────

CREATE OR REPLACE PACKAGE pkg_payments IS

  PROCEDURE settle_claim(
      p_claim_id  IN  NUMBER,
      p_amount    IN  NUMBER,
      p_reference IN  VARCHAR2,
      p_paid_total OUT NUMBER);

  PROCEDURE post_premium(
      p_invoice_id  IN  NUMBER,
      p_amount      IN  NUMBER,
      p_new_balance OUT NUMBER);

  PROCEDURE reverse_payment(
      p_payment_id IN  NUMBER,
      p_reason     IN  VARCHAR2,
      p_paid_total OUT NUMBER);

  FUNCTION outstanding_premium(p_policy_id IN NUMBER) RETURN NUMBER;

  PROCEDURE list_overdue_invoices(
      p_as_of  IN  DATE,
      p_cursor OUT SYS_REFCURSOR);

  PROCEDURE payment_history(
      p_claim_id IN  NUMBER,
      p_cursor   OUT SYS_REFCURSOR);

END pkg_payments;
/

CREATE OR REPLACE PACKAGE BODY pkg_payments IS

  -- Pay out against a claim: record the payment, roll the claim's paid total.
  PROCEDURE settle_claim(
      p_claim_id   IN  NUMBER,
      p_amount     IN  NUMBER,
      p_reference  IN  VARCHAR2,
      p_paid_total OUT NUMBER
  ) IS
  BEGIN
    INSERT INTO payments(payment_id, claim_id, amount, method, paid_at, reference)
      VALUES (seq_payment_id.NEXTVAL, p_claim_id, p_amount, 'BANK', SYSDATE, p_reference);

    UPDATE claims
       SET paid_amount    = paid_amount + p_amount,
           reserve_amount = GREATEST(reserve_amount - p_amount, 0)
     WHERE claim_id = p_claim_id;

    SELECT paid_amount INTO p_paid_total
      FROM claims
     WHERE claim_id = p_claim_id;
  END settle_claim;

  -- Apply a premium payment to an invoice and return the remaining balance.
  PROCEDURE post_premium(
      p_invoice_id  IN  NUMBER,
      p_amount      IN  NUMBER,
      p_new_balance OUT NUMBER
  ) IS
  BEGIN
    UPDATE premium_invoices
       SET balance = balance - p_amount,
           status  = CASE WHEN balance - p_amount <= 0 THEN 'PAID' ELSE 'PARTIAL' END
     WHERE invoice_id = p_invoice_id;

    SELECT balance INTO p_new_balance
      FROM premium_invoices
     WHERE invoice_id = p_invoice_id;
  END post_premium;

  -- Back out a payment and restate the claim's paid total.
  PROCEDURE reverse_payment(
      p_payment_id IN  NUMBER,
      p_reason     IN  VARCHAR2,
      p_paid_total OUT NUMBER
  ) IS
    v_claim_id NUMBER;
    v_amount   NUMBER;
  BEGIN
    SELECT claim_id, amount INTO v_claim_id, v_amount
      FROM payments
     WHERE payment_id = p_payment_id;

    DELETE FROM payments
     WHERE payment_id = p_payment_id;

    UPDATE claims
       SET paid_amount = paid_amount - v_amount
     WHERE claim_id = v_claim_id;

    SELECT paid_amount INTO p_paid_total
      FROM claims
     WHERE claim_id = v_claim_id;

    INSERT INTO audit_events(event_id, entity_type, entity_id, event_type, detail, created_at)
      VALUES (seq_event_id.NEXTVAL, 'PAYMENT', p_payment_id, 'REVERSED', p_reason, SYSDATE);
  END reverse_payment;

  -- What a policy still owes across all its invoices.
  FUNCTION outstanding_premium(p_policy_id IN NUMBER) RETURN NUMBER IS
    v_total NUMBER;
  BEGIN
    SELECT NVL(SUM(balance), 0) INTO v_total
      FROM premium_invoices
     WHERE policy_id = p_policy_id
       AND status <> 'PAID';
    RETURN v_total;
  END outstanding_premium;

  -- Invoices past their due date as of a given day, with the customer on them.
  PROCEDURE list_overdue_invoices(
      p_as_of  IN  DATE,
      p_cursor OUT SYS_REFCURSOR
  ) IS
  BEGIN
    OPEN p_cursor FOR
      SELECT i.invoice_id,
             i.policy_id,
             i.due_date,
             i.balance,
             c.full_name
        FROM premium_invoices i
        JOIN policies p ON p.policy_id = i.policy_id
        JOIN customers c ON c.customer_id = p.customer_id
       WHERE i.due_date < p_as_of
         AND i.status <> 'PAID'
       ORDER BY i.due_date;
  END list_overdue_invoices;

  -- Every payment made against one claim.
  PROCEDURE payment_history(
      p_claim_id IN  NUMBER,
      p_cursor   OUT SYS_REFCURSOR
  ) IS
  BEGIN
    OPEN p_cursor FOR
      SELECT pm.payment_id,
             pm.amount,
             pm.method,
             pm.paid_at,
             pm.reference
        FROM payments pm
       WHERE pm.claim_id = p_claim_id
       ORDER BY pm.paid_at DESC;
  END payment_history;

END pkg_payments;
/
