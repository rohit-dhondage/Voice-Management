# Flyway Database Migration Notes

## Migrations
- `V1__baseline_schema.sql`: Core tables (`centres`, `sadhana_groups`, `users`) baseline.
- `V2__v0_5_0_admin_and_governance.sql`: Adds `admin_users`, `admin_refresh_tokens`, `admin_audit_logs`, `app_config_settings`, `override_sla_configs`, `account_deletion_requests`, and `centres.head_preacher_id` / `users.rejection_reason` / `on_break` / `daily_sadhana_reminder_enabled`.
- `V3__admin_audit_log_immutability_trigger.sql`: PostgreSQL trigger raising an exception on any `UPDATE` or `DELETE` on `admin_audit_logs`.

## Running Against an Existing Development Database
1. Backup the existing database first (`pg_dump`).
2. `spring.flyway.baseline-on-migrate=true` is enabled so existing tables are baselined at `V1` and `V2`/`V3` apply cleanly.
3. Outside local `dev`, use `--spring.profiles.active=prod` which enforces `spring.jpa.hibernate.ddl-auto=validate`.
