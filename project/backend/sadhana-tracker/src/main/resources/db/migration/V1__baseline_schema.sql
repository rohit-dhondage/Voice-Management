-- Baseline schema for VOICE Sadhana Tracker (v0.2.0 - v0.4.0 core tables)
CREATE TABLE IF NOT EXISTS centres (
    id UUID PRIMARY KEY,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    code VARCHAR(16) NOT NULL UNIQUE,
    name VARCHAR(120) NOT NULL,
    city VARCHAR(80),
    active BOOLEAN NOT NULL DEFAULT TRUE,
    member_sequence BIGINT NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS sadhana_groups (
    id UUID PRIMARY KEY,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    code VARCHAR(32) NOT NULL UNIQUE,
    name VARCHAR(64) NOT NULL,
    display_order INT NOT NULL,
    default_weekly_seva_requirement INT NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    unique_id VARCHAR(32) NOT NULL UNIQUE,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(160),
    mobile_number VARCHAR(20) NOT NULL UNIQUE,
    role VARCHAR(20) NOT NULL,
    centre_id UUID NOT NULL REFERENCES centres(id),
    group_id UUID REFERENCES sadhana_groups(id),
    counsellor_id UUID REFERENCES users(id),
    residence_status VARCHAR(32) NOT NULL,
    account_status VARCHAR(32) NOT NULL,
    active_im BOOLEAN NOT NULL DEFAULT FALSE,
    profile_photo_url VARCHAR(500)
);
