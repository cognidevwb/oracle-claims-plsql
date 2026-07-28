-- ─────────────────────────────────────────────────────────────
--  Claims processing schema — the tables the PL/SQL packages operate on.
--  Oracle 19c. Reference data first, then the transactional tables.
-- ─────────────────────────────────────────────────────────────

CREATE TABLE customers (
  customer_id     NUMBER(12)      NOT NULL,
  full_name       VARCHAR2(120)   NOT NULL,
  email           VARCHAR2(160),
  date_of_birth   DATE,
  risk_band       VARCHAR2(10)    DEFAULT 'STANDARD',
  created_at      DATE            DEFAULT SYSDATE,
  CONSTRAINT pk_customers PRIMARY KEY (customer_id)
);

CREATE TABLE policies (
  policy_id       NUMBER(12)      NOT NULL,
  customer_id     NUMBER(12)      NOT NULL,
  product_code    VARCHAR2(20)    NOT NULL,
  status          VARCHAR2(20)    DEFAULT 'ACTIVE',
  effective_from  DATE            NOT NULL,
  effective_to    DATE,
  annual_premium  NUMBER(12,2)    DEFAULT 0,
  excess_amount   NUMBER(12,2)    DEFAULT 0,
  sum_insured     NUMBER(14,2)    DEFAULT 0,
  CONSTRAINT pk_policies PRIMARY KEY (policy_id),
  CONSTRAINT fk_policies_customer FOREIGN KEY (customer_id) REFERENCES customers (customer_id)
);

CREATE TABLE claims (
  claim_id        NUMBER(12)      NOT NULL,
  policy_id       NUMBER(12)      NOT NULL,
  claim_ref       VARCHAR2(30)    NOT NULL,
  status          VARCHAR2(20)    DEFAULT 'OPEN',
  incident_date   DATE            NOT NULL,
  reported_at     DATE            DEFAULT SYSDATE,
  closed_at       DATE,
  reserve_amount  NUMBER(14,2)    DEFAULT 0,
  paid_amount     NUMBER(14,2)    DEFAULT 0,
  description     VARCHAR2(400),
  CONSTRAINT pk_claims PRIMARY KEY (claim_id)
);

CREATE TABLE claim_lines (
  claim_line_id   NUMBER(12)      NOT NULL,
  claim_id        NUMBER(12)      NOT NULL,
  category        VARCHAR2(40)    NOT NULL,
  gross_amount    NUMBER(14,2)    DEFAULT 0,
  approved_amount NUMBER(14,2)    DEFAULT 0,
  line_status     VARCHAR2(20)    DEFAULT 'PENDING',
  CONSTRAINT pk_claim_lines PRIMARY KEY (claim_line_id)
);

CREATE TABLE payments (
  payment_id      NUMBER(12)      NOT NULL,
  claim_id        NUMBER(12)      NOT NULL,
  amount          NUMBER(14,2)    NOT NULL,
  method          VARCHAR2(20)    DEFAULT 'BANK',
  paid_at         DATE            DEFAULT SYSDATE,
  reference       VARCHAR2(40),
  CONSTRAINT pk_payments PRIMARY KEY (payment_id)
);

CREATE TABLE premium_invoices (
  invoice_id      NUMBER(12)      NOT NULL,
  policy_id       NUMBER(12)      NOT NULL,
  due_date        DATE            NOT NULL,
  amount_due      NUMBER(12,2)    DEFAULT 0,
  balance         NUMBER(12,2)    DEFAULT 0,
  status          VARCHAR2(20)    DEFAULT 'OPEN',
  CONSTRAINT pk_premium_invoices PRIMARY KEY (invoice_id)
);

CREATE TABLE audit_events (
  event_id        NUMBER(12)      NOT NULL,
  entity_type     VARCHAR2(30)    NOT NULL,
  entity_id       NUMBER(12)      NOT NULL,
  event_type      VARCHAR2(40)    NOT NULL,
  detail          VARCHAR2(400),
  created_at      DATE            DEFAULT SYSDATE,
  CONSTRAINT pk_audit_events PRIMARY KEY (event_id)
);

CREATE SEQUENCE seq_claim_id      START WITH 1000 INCREMENT BY 1;
CREATE SEQUENCE seq_claim_line_id START WITH 1000 INCREMENT BY 1;
CREATE SEQUENCE seq_payment_id    START WITH 1000 INCREMENT BY 1;
CREATE SEQUENCE seq_invoice_id    START WITH 1000 INCREMENT BY 1;
CREATE SEQUENCE seq_event_id      START WITH 1000 INCREMENT BY 1;

CREATE INDEX ix_claims_policy    ON claims (policy_id);
CREATE INDEX ix_claim_lines_claim ON claim_lines (claim_id);
CREATE INDEX ix_payments_claim   ON payments (claim_id);
CREATE INDEX ix_invoices_policy  ON premium_invoices (policy_id);
