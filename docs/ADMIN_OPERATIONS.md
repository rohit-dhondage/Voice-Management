# Developer (Admin) Operations Guide

## 1. Bootstrapping & Managing Admin Accounts
Admin accounts live in `admin_users` (never in `users`) and have no self-registration endpoint. Keep at least **2 active admins** in production (the server logs a startup `WARN` outside `dev` if fewer than 2 active admins exist).

### Create an Admin Account
```bash
java -jar sadhana-tracker.jar \
  --admin.bootstrap=create \
  --admin.bootstrap.email=admin@voice.org \
  --admin.bootstrap.password="StrongPass!123" \
  --admin.bootstrap.name="Primary Admin"
```
Copy the `otpauth://totp/...` URI printed once on startup into your authenticator app.

### Reset Password or TOTP
```bash
# Reset password
java -jar sadhana-tracker.jar --admin.bootstrap=reset-password --admin.bootstrap.email=admin@voice.org --admin.bootstrap.password="NewPass!123"

# Reset TOTP secret (prints new otpauth:// URI once)
java -jar sadhana-tracker.jar --admin.bootstrap=reset-totp --admin.bootstrap.email=admin@voice.org
```

## 2. Security & Environment Variables
- `ADMIN_JWT_SECRET`: Separate HMAC signing key for `aud: sadhana-admin` tokens.
- `ADMIN_TOTP_ENCRYPTION_KEY`: AES-256-GCM key used to encrypt `totp_secret` at rest.
- `ADMIN_CORS_ALLOWED_ORIGINS`: Comma-separated origins allowed on `/api/v1/admin/**` (dev default: `http://localhost:5173`).
- `APP_DEV_FIXED_CODES_ENABLED`: Must remain `false` outside the `dev` profile (the application refuses to start if enabled in any non-`dev` profile).
