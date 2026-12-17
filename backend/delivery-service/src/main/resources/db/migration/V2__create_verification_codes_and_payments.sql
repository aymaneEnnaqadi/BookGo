CREATE TABLE verification_codes (
    id              UUID PRIMARY KEY,
    delivery_id     UUID        NOT NULL REFERENCES deliveries (id),
    -- The member who shows this code to the driver.
    holder_id       UUID        NOT NULL,
    operation       VARCHAR(20) NOT NULL CHECK (operation IN ('PICKUP', 'DELIVERY')),
    -- Never in clear text. The key is in the environment.
    code_ciphertext TEXT        NOT NULL,
    failed_attempts INTEGER     NOT NULL DEFAULT 0 CHECK (failed_attempts >= 0),
    used_at         TIMESTAMPTZ,
    blocked_at      TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (delivery_id, operation)
);

CREATE TABLE payments (
    id          UUID PRIMARY KEY,
    delivery_id UUID           NOT NULL UNIQUE REFERENCES deliveries (id),
    amount      NUMERIC(10, 2) NOT NULL CHECK (amount >= 0),
    status      VARCHAR(20)    NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'PAID')),
    paid_at     TIMESTAMPTZ,
    created_at  TIMESTAMPTZ    NOT NULL DEFAULT now(),
    CHECK ((status = 'PAID') = (paid_at IS NOT NULL))
);
