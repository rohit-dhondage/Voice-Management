# Backend Gap Analysis (v0.5.0 & Developer/Admin Spec)

> **Audit Date:** 2026-12-25  
> **Baseline Commit:** `34c824c` (`v0.5.0`)  
> **Scope:** `admin-openapi.yaml`, `D-01`–`D-15`, `F-01`–`F-07`, `M-01`–`M-05`, `L-01`–`L-14`

---

## 1. Admin API Endpoints (`admin-openapi.yaml`)

| Endpoint | Status | Current Implementation / Gap |
|---|---|---|
| `POST /admin/auth/login` | PARTIAL | `AdminAuthController`, `AdminAuthServiceImpl` — missing per-IP rate limiting, failed-login audit log row, and email alert. |
| `POST /admin/auth/mfa/verify` | PARTIAL | `AdminAuthController`, `AdminAuthServiceImpl` — `totpSecret` not encrypted at rest; `challengeToken` not single-use; TOTP wrong-attempt lockout not enforced on MFA step. |
| `POST /admin/auth/refresh` | PARTIAL | `AdminAuthController`, `AdminAuthServiceImpl` — does not rotate refresh token on refresh. |
| `POST /admin/auth/logout` | DONE | `AdminAuthController`, `AdminAuthServiceImpl`. |
| `GET /admin/me` | DONE | `AdminAuthController`, `AdminAuthServiceImpl`. |
| `GET /admin/centres`, `POST /admin/centres`, `PATCH /admin/centres/{id}` | DONE | `AdminConsoleController`, `AdminConsoleServiceImpl`. |
| `POST /admin/centres/{id}/head-preacher` | DONE | `AdminConsoleController`, `AdminConsoleServiceImpl`. |
| `GET /admin/requests` | PARTIAL | `AdminConsoleController`, `AdminConsoleServiceImpl` — covers `DEVOTEE_REGISTRATION`, `PREACHER_ONBOARDING`, `ACCOUNT_DELETION`; missing `COUNSELLOR_CHANGE`, `RESIDENCE_STATUS_CHANGE`, `CENTRE_TRANSFER`, `IM_APPOINTMENT`. |
| `GET /admin/requests/{type}/{id}` | PARTIAL | Missing `slaDays` and `currentApprovers` fields in detail response; missing 4 non-registration types. |
| `POST /admin/requests/{type}/{id}/decision` | PARTIAL | Missing configurable SLA table, bypassed-approver notifications, and 4 non-registration types. |
| `GET /admin/users` | PARTIAL | Missing `role`, `status`, `centreId` query filters. |
| `GET /admin/users/{id}` | DONE | `AdminConsoleController`, `AdminConsoleServiceImpl`. |
| `POST /admin/users/{id}/suspend`, `/reactivate`, `/deactivate` | DONE | `AdminConsoleController`, `AdminConsoleServiceImpl` (anonymisation in `deactivate` needs FCM token cleanup). |
| `POST /admin/users/{id}/force-logout` | DONE | `AdminConsoleController`, `AdminConsoleServiceImpl`. |
| `POST /admin/users/{id}/change-mobile` | PARTIAL | Uses `OtpPurpose.MOBILE_CHANGE`; `OtpPurpose.ADMIN_CHANGE_MOBILE` + `admin-openapi.yaml` doc needed. |
| `POST /admin/users/{id}/role` | DONE | `AdminConsoleController`, `AdminConsoleServiceImpl`. |
| `POST /admin/counsellor-reassignments` | PARTIAL | Updates `user.counsellor`, missing audit history per counselee & counselee notification. |
| `GET /admin/app-config`, `PUT /admin/app-config` | DONE | `AdminConsoleController`, `AdminConsoleServiceImpl`, `AppConfigEntity`. |
| `GET /admin/audit-logs` | PARTIAL | Missing `actor`, `action`, `entityType`, `from`, `to` filters; missing DB `UPDATE`/`DELETE` trigger; missing `requestId`/`ip`. |
| `GET /admin/dashboard` | PARTIAL | Missing age buckets (`<3d`, `3-7d`, `>=7d`) and `lastScheduledJobResults`. |

---

## 2. Decisions (`D-01`–`D-15`)

| ID | Status | Implementation / Gap |
|---|---|---|
| `D-01` | PARTIAL | `admin-openapi.yaml` exists, needs full response/error schemas and `from`/`to`/`role`/`status`/`centreId` params. |
| `D-02` | PARTIAL | Separate `admin_users` & `AdminJwtService` (`aud: sadhana-admin`) done; needs 2 separate `SecurityFilterChain`s, encrypted `totpSecret`, single-use `challengeToken`, refresh rotation, IP rate limit, Spring Mail alerts, `.env.example`, `--admin.bootstrap`, and admin-only CORS. |
| `D-03` | PARTIAL | `PreacherServiceImpl` enforces `headPreacherId`; need to ensure suspended/deactivated Head Preacher clears/treats centre as having no Head Preacher, and `LAST_ACTIVE_PREACHER` (`409`) check. |
| `D-04` | PARTIAL | Immediate `emergency=true` & `>=7d` & `noApprover` done for registrations; needs configurable `override_sla_configs` table and all 7 request types. |
| `D-05` | PARTIAL | Reason >= 10 chars & `reviewedByType=DEVELOPER` done; needs bypassed-approver notifications and DB trigger on `admin_audit_logs`. |
| `D-06` | DONE | `DeviceFcmToken` & `NotificationServiceImpl` use classic FCM registration token. |
| `D-07` | PARTIAL | Error codes in `API_STANDARDS.md` & `openapi.yaml` aligned; add `DATE_NOT_BOOKABLE` and `LAST_ACTIVE_PREACHER` to `API_STANDARDS.md` & `openapi.yaml`. |
| `D-08` | DONE | `CounsellorController` & `CounsellorServiceImpl` enforce current-counsellor-only (`403` otherwise). |
| `D-09` | DONE | `OtpServiceImpl` enforces 45s cooldown, 5 wrong attempts (`429 OTP_ATTEMPTS_EXCEEDED`), 5/hr/mobile, 20/day/IP. |
| `D-10` | DONE | `RefreshToken` has 90-day sliding expiry, per-device rows, revoke on logout/force-logout/deactivation. |
| `D-11` | PARTIAL | `DELETE /users/me` (`202`) & anonymisation done; also remove FCM tokens on deletion/deactivation. |
| `D-12` | DONE | `AdminConsoleServiceImpl.changeMobile` verifies OTP token, revokes sessions, logs audit. |
| `D-13` | DONE | `IstTimeUtil.isWeekLocked` computes lock from timestamps at read/write time. |
| `D-14` | PARTIAL | Dev OTP `123456` active in `dev` profile; add explicit fail-fast startup guard if dev-fixed-OTP switch is enabled outside `dev`, plus fixed dev admin TOTP code in `dev` only. |
| `D-15` | MISSING | Currently uses Hibernate `ddl-auto=update`; add Flyway baseline + versioned migrations (`V1`–`V3`), `ddl-auto=validate` outside `dev`/`local`, and `docs/MIGRATION_NOTES.md`. |

---

## 3. Fixes (`F-01`–`F-07`), Mobile Additions (`M-01`–`M-05`), & Loopholes (`L-01`–`L-14`)

| ID | Status | Notes |
|---|---|---|
| `F-01`–`F-03`, `F-05`–`F-06` | DONE | `F-01` (`[PROPOSED]` labels removed), `F-02` (error codes), `F-03` (Tue `00:00:00` IST), `F-05` (`D-08`), `F-06` (`D-06`). |
| `F-04` | DONE | `UserProfile.rejectionReason` added in `openapi.yaml` & `UserProfileMapper`. |
| `F-07` | MISSING | Align docs & build to Flyway (`D-15`). |
| `M-01`–`M-04` | DONE | `isCentreHead`, `applicantType`/`reviewedByType`, `actorType`, `ALREADY_REGISTERED`/`OTP_ATTEMPTS_EXCEEDED`. |
| `M-05` | PARTIAL | `CentreSummaryResponse` has `hasActiveHeadPreacher`; ensure `CentreServiceImpl` populates it on `/centres` & `/centres/{id}`. |
| `L-01`–`L-14` | PARTIAL | `L-04`–`L-06`, `L-09`, `L-11` largely done; `L-01`–`L-03`, `L-07`, `L-08`, `L-10`, `L-13` completed in Tasks B–E. |
