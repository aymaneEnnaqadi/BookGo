CREATE TABLE borrowings (
    id                   UUID PRIMARY KEY,
    book_id              UUID         NOT NULL REFERENCES books (id),
    owner_id             UUID         NOT NULL,
    borrower_id          UUID         NOT NULL,
    -- Copy of the name kept by user-service, taken when the request is sent.
    borrower_name        VARCHAR(120) NOT NULL,
    status               VARCHAR(20)  NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'ACCEPTED', 'REJECTED', 'BORROWED', 'RETURNING', 'COMPLETED', 'CANCELLED')),
    owner_pickup_address TEXT,
    outbound_delivery_id UUID,
    return_delivery_id   UUID,
    accepted_at          TIMESTAMPTZ,
    borrowed_at          TIMESTAMPTZ,
    returned_at          TIMESTAMPTZ,
    created_at           TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at           TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CHECK (owner_id <> borrower_id)
);

-- One active borrowing for each book.
CREATE UNIQUE INDEX borrowings_active_book_idx ON borrowings (book_id)
    WHERE status IN ('ACCEPTED', 'BORROWED', 'RETURNING');
-- One waiting request for each member and book.
CREATE UNIQUE INDEX borrowings_pending_request_idx ON borrowings (book_id, borrower_id)
    WHERE status = 'PENDING';
CREATE INDEX borrowings_borrower_id_status_idx ON borrowings (borrower_id, status);
CREATE INDEX borrowings_owner_id_status_idx ON borrowings (owner_id, status);
