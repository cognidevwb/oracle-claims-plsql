-- ─────────────────────────────────────────────────────────────
--  PKG_CLAIMS — the claim lifecycle: register, reserve, assess, settle, close.
--  IN / OUT parameters, SYS_REFCURSOR result sets, multi-table DML.
-- ─────────────────────────────────────────────────────────────

CREATE OR REPLACE PACKAGE pkg_claims IS

  PROCEDURE register_claim(
      p_policy_id     IN  NUMBER,
      p_incident_date IN  DATE,
      p_description   IN  VARCHAR2,
      p_claim_id      OUT NUMBER,
      p_claim_ref     OUT VARCHAR2);

  PROCEDURE set_reserve(
      p_claim_id   IN  NUMBER,
      p_reserve    IN  NUMBER,
      p_new_total  OUT NUMBER);

  PROCEDURE add_claim_line(
      p_claim_id     IN  NUMBER,
      p_category     IN  VARCHAR2,
      p_gross_amount IN  NUMBER,
      p_line_id      OUT NUMBER);

  PROCEDURE approve_claim_line(
      p_claim_line_id   IN  NUMBER,
      p_approved_amount IN  NUMBER,
      p_claim_total     OUT NUMBER);

  PROCEDURE close_claim(
      p_claim_id   IN  NUMBER,
      p_reason     IN  VARCHAR2,
      p_final_paid OUT NUMBER);

  PROCEDURE list_open_claims(
      p_policy_id IN  NUMBER,
      p_cursor    OUT SYS_REFCURSOR);

  PROCEDURE claim_summary(
      p_claim_id     IN  NUMBER,
      p_line_count   OUT NUMBER,
      p_gross_total  OUT NUMBER,
      p_approved_sum OUT NUMBER);

END pkg_claims;
/

CREATE OR REPLACE PACKAGE BODY pkg_claims IS

  -- Register a new claim against a policy and hand back its id + reference.
  PROCEDURE register_claim(
      p_policy_id     IN  NUMBER,
      p_incident_date IN  DATE,
      p_description   IN  VARCHAR2,
      p_claim_id      OUT NUMBER,
      p_claim_ref     OUT VARCHAR2
  ) IS
    v_seq NUMBER;
  BEGIN
    SELECT seq_claim_id.NEXTVAL INTO v_seq FROM dual;

    p_claim_id  := v_seq;
    p_claim_ref := 'CLM-' || TO_CHAR(v_seq);

    INSERT INTO claims(claim_id, policy_id, claim_ref, status, incident_date, reported_at, description)
      VALUES (v_seq, p_policy_id, p_claim_ref, 'OPEN', p_incident_date, SYSDATE, p_description);

    INSERT INTO audit_events(event_id, entity_type, entity_id, event_type, detail, created_at)
      VALUES (seq_event_id.NEXTVAL, 'CLAIM', v_seq, 'REGISTERED', p_description, SYSDATE);
  END register_claim;

  -- Move the reserve on a claim and return the resulting exposure.
  PROCEDURE set_reserve(
      p_claim_id  IN  NUMBER,
      p_reserve   IN  NUMBER,
      p_new_total OUT NUMBER
  ) IS
  BEGIN
    UPDATE claims
       SET reserve_amount = p_reserve
     WHERE claim_id = p_claim_id;

    SELECT reserve_amount + paid_amount INTO p_new_total
      FROM claims
     WHERE claim_id = p_claim_id;

    INSERT INTO audit_events(event_id, entity_type, entity_id, event_type, detail, created_at)
      VALUES (seq_event_id.NEXTVAL, 'CLAIM', p_claim_id, 'RESERVE_SET', TO_CHAR(p_reserve), SYSDATE);
  END set_reserve;

  -- Add a line to an open claim.
  PROCEDURE add_claim_line(
      p_claim_id     IN  NUMBER,
      p_category     IN  VARCHAR2,
      p_gross_amount IN  NUMBER,
      p_line_id      OUT NUMBER
  ) IS
    v_seq NUMBER;
  BEGIN
    SELECT seq_claim_line_id.NEXTVAL INTO v_seq FROM dual;
    p_line_id := v_seq;

    INSERT INTO claim_lines(claim_line_id, claim_id, category, gross_amount, approved_amount, line_status)
      VALUES (v_seq, p_claim_id, p_category, p_gross_amount, 0, 'PENDING');
  END add_claim_line;

  -- Approve one line, capped at its gross amount, and return the claim's approved total.
  PROCEDURE approve_claim_line(
      p_claim_line_id   IN  NUMBER,
      p_approved_amount IN  NUMBER,
      p_claim_total     OUT NUMBER
  ) IS
    v_claim_id NUMBER;
    v_gross    NUMBER;
    v_capped   NUMBER;
  BEGIN
    SELECT claim_id, gross_amount INTO v_claim_id, v_gross
      FROM claim_lines
     WHERE claim_line_id = p_claim_line_id;

    IF p_approved_amount > v_gross THEN
      v_capped := v_gross;
    ELSE
      v_capped := p_approved_amount;
    END IF;

    UPDATE claim_lines
       SET approved_amount = v_capped,
           line_status     = 'APPROVED'
     WHERE claim_line_id = p_claim_line_id;

    SELECT NVL(SUM(approved_amount), 0) INTO p_claim_total
      FROM claim_lines
     WHERE claim_id = v_claim_id;
  END approve_claim_line;

  -- Close a claim, stamping the closure time and returning what was paid.
  PROCEDURE close_claim(
      p_claim_id   IN  NUMBER,
      p_reason     IN  VARCHAR2,
      p_final_paid OUT NUMBER
  ) IS
  BEGIN
    UPDATE claims
       SET status    = 'CLOSED',
           closed_at = SYSDATE
     WHERE claim_id = p_claim_id;

    SELECT paid_amount INTO p_final_paid
      FROM claims
     WHERE claim_id = p_claim_id;

    INSERT INTO audit_events(event_id, entity_type, entity_id, event_type, detail, created_at)
      VALUES (seq_event_id.NEXTVAL, 'CLAIM', p_claim_id, 'CLOSED', p_reason, SYSDATE);
  END close_claim;

  -- Every open claim on a policy, newest incident first.
  PROCEDURE list_open_claims(
      p_policy_id IN  NUMBER,
      p_cursor    OUT SYS_REFCURSOR
  ) IS
  BEGIN
    OPEN p_cursor FOR
      SELECT c.claim_id,
             c.claim_ref,
             c.incident_date,
             c.reserve_amount,
             c.paid_amount,
             p.product_code
        FROM claims c
        JOIN policies p ON p.policy_id = c.policy_id
       WHERE c.policy_id = p_policy_id
         AND c.status = 'OPEN'
       ORDER BY c.incident_date DESC;
  END list_open_claims;

  -- Line counts and money totals for one claim.
  PROCEDURE claim_summary(
      p_claim_id     IN  NUMBER,
      p_line_count   OUT NUMBER,
      p_gross_total  OUT NUMBER,
      p_approved_sum OUT NUMBER
  ) IS
  BEGIN
    SELECT COUNT(*), NVL(SUM(gross_amount), 0), NVL(SUM(approved_amount), 0)
      INTO p_line_count, p_gross_total, p_approved_sum
      FROM claim_lines
     WHERE claim_id = p_claim_id;
  END claim_summary;

END pkg_claims;
/
