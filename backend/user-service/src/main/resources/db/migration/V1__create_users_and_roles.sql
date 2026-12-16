CREATE TABLE users (
    id            UUID PRIMARY KEY,
    full_name     VARCHAR(120) NOT NULL CHECK (btrim(full_name) <> ''),
    email         VARCHAR(254) NOT NULL CHECK (email = lower(email)),
    phone         VARCHAR(25)  NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    status        VARCHAR(20)  NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'SUSPENDED')),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    -- UserServiceImpl recognises a duplicate email by this name.
    CONSTRAINT users_email_key UNIQUE (email)
);

CREATE TABLE user_roles (
    user_id UUID        NOT NULL REFERENCES users (id),
    role    VARCHAR(20) NOT NULL CHECK (role IN ('MEMBER', 'DRIVER', 'ADMIN')),
    PRIMARY KEY (user_id, role)
);
