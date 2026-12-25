-- v0.5.0 Admin Console, Head Preacher Governance, OTP Limits, & Account Deletion
ALTER TABLE centres ADD COLUMN IF NOT EXISTS head_preacher_id UUID;

ALTER TABLE users ADD COLUMN IF NOT EXISTS on_break BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE users ADD COLUMN IF NOT EXISTS daily_sadhana_reminder_enabled BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE users ADD COLUMN IF NOT EXISTS rejection_reason VARCHAR(500);

CREATE TABLE IF NOT EXISTS admin_users (
    id UUID PRIMARY KEY,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    email VARCHAR(160) NOT NULL UNIQUE,
    password_hash VARCHAR(120) NOT NULL,
    full_name VARCHAR(120) NOT NULL,
    totp_secret VARCHAR(256) NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    failed_login_attempts INT NOT NULL DEFAULT 0,
    locked_until TIMESTAMPTZ,
    last_login_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS admin_refresh_tokens (
    id UUID PRIMARY KEY,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    admin_id UUID NOT NULL REFERENCES admin_users(id),
    token_hash VARCHAR(128) NOT NULL UNIQUE,
    expires_at TIMESTAMPTZ NOT NULL,
    revoked BOOLEAN NOT NULL DEFAULT FALSE,
    revoked_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS admin_audit_logs (
    id UUID PRIMARY KEY,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    admin_id UUID NOT NULL,
    admin_email VARCHAR(160) NOT NULL,
    action VARCHAR(64) NOT NULL,
    entity_type VARCHAR(64) NOT NULL,
    entity_id UUID,
    request_id VARCHAR(64),
    ip VARCHAR(64),
    reason VARCHAR(500),
    details VARCHAR(1000)
);

CREATE TABLE IF NOT EXISTS app_config_settings (
    id UUID PRIMARY KEY,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    config_key VARCHAR(32) NOT NULL UNIQUE,
    minimum_app_version VARCHAR(32) NOT NULL,
    maintenance_mode BOOLEAN NOT NULL DEFAULT FALSE,
    maintenance_message VARCHAR(500)
);

CREATE TABLE IF NOT EXISTS override_sla_configs (
    id UUID PRIMARY KEY,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    request_type VARCHAR(40) NOT NULL UNIQUE,
    sla_days BIGINT NOT NULL DEFAULT 7
);

CREATE TABLE IF NOT EXISTS account_deletion_requests (
    id UUID PRIMARY KEY,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    user_id UUID NOT NULL,
    centre_id UUID NOT NULL,
    status VARCHAR(24) NOT NULL,
    processed_by_admin_id UUID,
    processed_at TIMESTAMPTZ
);
