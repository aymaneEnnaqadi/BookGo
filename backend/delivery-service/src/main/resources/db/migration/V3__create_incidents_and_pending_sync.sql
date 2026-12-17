CREATE TABLE incidents (
    id           UUID PRIMARY KEY,
    borrowing_id UUID        NOT NULL,
    -- Null when the problem concerns the borrowing only.
    delivery_id  UUID REFERENCES deliveries (id),
    reporter_id  UUID        NOT NULL,
    category     VARCHAR(40) NOT NULL,
    description  TEXT        NOT NULL,
    status       VARCHAR(20) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'RESOLVED')),
    resolution   TEXT,
    resolved_by  UUID,
    resolved_at  TIMESTAMPTZ,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX incidents_status_idx ON incidents (status);

-- Changes that book-service must know about, written in the same transaction as the change itself.
CREATE TABLE pending_sync (
    -- Also the id of the operation for book-service.
    id            UUID PRIMARY KEY,
    delivery_id   UUID        NOT NULL REFERENCES deliveries (id),
    event_type    VARCHAR(40) NOT NULL
        CHECK (event_type IN ('DELIVERY_CREATED', 'OUTBOUND_RECEIVED', 'RETURN_RECEIVED', 'DELIVERY_CANCELLED')),
    payload       JSONB       NOT NULL,
    -- FAILED: book-service refused it for good. Somebody must look at it.
    status        VARCHAR(20) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'PROCESSED', 'FAILED')),
    attempts      INTEGER     NOT NULL DEFAULT 0 CHECK (attempts >= 0),
    next_retry_at TIMESTAMPTZ,
    processed_at  TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX pending_sync_status_next_retry_at_idx ON pending_sync (status, next_retry_at);
CREATE INDEX pending_sync_delivery_id_idx ON pending_sync (delivery_id);
