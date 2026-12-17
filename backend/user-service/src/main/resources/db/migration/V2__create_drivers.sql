CREATE TABLE drivers (
    id                 UUID PRIMARY KEY,
    user_id            UUID        NOT NULL REFERENCES users (id),
    vehicle_type       VARCHAR(40) NOT NULL CHECK (vehicle_type IN ('MOTORCYCLE', 'CAR')),
    application_status VARCHAR(20) NOT NULL DEFAULT 'PENDING'
        CHECK (application_status IN ('PENDING', 'APPROVED', 'REJECTED')),
    available          BOOLEAN     NOT NULL DEFAULT FALSE,
    rejection_reason   TEXT,
    reviewed_by        UUID REFERENCES users (id),
    reviewed_at        TIMESTAMPTZ,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    -- One profile for each account. DriverServiceImpl recognises a second application by this name.
    CONSTRAINT drivers_user_id_key UNIQUE (user_id),
    CHECK (NOT available OR application_status = 'APPROVED')
);

CREATE INDEX drivers_application_status_available_idx ON drivers (application_status, available);
