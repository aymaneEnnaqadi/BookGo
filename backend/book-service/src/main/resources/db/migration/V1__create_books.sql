CREATE TABLE books (
    id          UUID PRIMARY KEY,
    owner_id    UUID         NOT NULL,
    -- Copy of the name kept by user-service, so that reading the catalogue does not depend on it.
    owner_name  VARCHAR(120) NOT NULL,
    title       VARCHAR(200) NOT NULL CHECK (btrim(title) <> ''),
    author      VARCHAR(150) NOT NULL CHECK (btrim(author) <> ''),
    category    VARCHAR(80)  NOT NULL,
    description TEXT         NOT NULL,
    condition   VARCHAR(30)  NOT NULL CHECK (condition IN ('NEW', 'GOOD', 'USED', 'WORN')),
    cover_path  VARCHAR(255),
    status      VARCHAR(20)  NOT NULL DEFAULT 'AVAILABLE'
        CHECK (status IN ('AVAILABLE', 'RESERVED', 'BORROWED', 'UNAVAILABLE')),
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE INDEX books_owner_id_idx ON books (owner_id);
CREATE INDEX books_status_category_idx ON books (status, category);
