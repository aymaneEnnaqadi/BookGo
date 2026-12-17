CREATE TABLE pricing_config (
    -- A single row.
    id            SMALLINT PRIMARY KEY CHECK (id = 1),
    minimum_price NUMERIC(10, 2) NOT NULL CHECK (minimum_price >= 0),
    updated_by    UUID,
    updated_at    TIMESTAMPTZ    NOT NULL DEFAULT now()
);

INSERT INTO pricing_config (id, minimum_price) VALUES (1, 10.00);

CREATE TABLE deliveries (
    -- Chosen by the client (Idempotency-Key), and known by book-service before the row exists.
    id                  UUID PRIMARY KEY,
    borrowing_id        UUID           NOT NULL,
    type                VARCHAR(20)    NOT NULL CHECK (type IN ('OUTBOUND', 'RETURN')),
    sender_id           UUID           NOT NULL,
    recipient_id        UUID           NOT NULL,
    payer_id            UUID           NOT NULL,
    -- drivers.id in user-service, not users.id.
    driver_id           UUID,
    -- Copies of the names kept by the other services, to show a delivery without calling them.
    book_title          VARCHAR(200)   NOT NULL,
    sender_name         VARCHAR(120)   NOT NULL,
    recipient_name      VARCHAR(120)   NOT NULL,
    driver_name         VARCHAR(120),
    pickup_address      TEXT           NOT NULL,
    destination_address TEXT           NOT NULL,
    minimum_price       NUMERIC(10, 2) NOT NULL CHECK (minimum_price >= 0),
    proposed_price      NUMERIC(10, 2) NOT NULL,
    status              VARCHAR(20)    NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'ASSIGNED', 'PICKED_UP', 'IN_TRANSIT', 'DELIVERED', 'COMPLETED', 'CANCELLED',
                          'FAILED')),
    assigned_at         TIMESTAMPTZ,
    picked_up_at        TIMESTAMPTZ,
    delivered_at        TIMESTAMPTZ,
    completed_at        TIMESTAMPTZ,
    failure_reason      TEXT,
    created_at          TIMESTAMPTZ    NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ    NOT NULL DEFAULT now(),
    CHECK (sender_id <> recipient_id),
    CHECK (payer_id IN (sender_id, recipient_id)),
    CHECK (proposed_price >= minimum_price),
    CHECK (driver_id IS NOT NULL OR status IN ('PENDING', 'CANCELLED'))
);

-- One delivery for each way of a borrowing, even after a failure. Only a cancelled one can be replaced.
CREATE UNIQUE INDEX deliveries_borrowing_type_idx ON deliveries (borrowing_id, type)
    WHERE status <> 'CANCELLED';
CREATE INDEX deliveries_driver_id_status_idx ON deliveries (driver_id, status);
CREATE INDEX deliveries_status_idx ON deliveries (status);
CREATE INDEX deliveries_sender_id_idx ON deliveries (sender_id);
CREATE INDEX deliveries_recipient_id_idx ON deliveries (recipient_id);
