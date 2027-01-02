# VOICE Sadhana Tracker & Seva Management — API Standards

**Contract Version:** `0.5.0` (Finalized)  
**OpenAPI Target:** `3.0.3` ([openapi.yaml](./openapi.yaml))  
**Backend:** Java 21 / Spring Boot 3.5.x / PostgreSQL / Hibernate  
**Frontend:** Flutter / Dart  

---

## 1. Contract-First Workflow

1. `api-contract/openapi.yaml` is the single source of truth shared between the Flutter and Spring Boot teams.
2. Any endpoint, payload, or status-code change must be agreed in `openapi.yaml` **before** implementation.
3. Endpoints marked `x-proposed: true` / `[PROPOSED - PENDING APPROVAL]` must be reviewed and approved before coding.

---  

## 2. Core Conventions

| Convention | Standard |
|---|---|
| Base path | `/api/v1` |
| Content type (success) | `application/json` |
| Content type (errors) | `application/problem+json` |
| Property naming | `camelCase` |
| Resource IDs | UUID strings (`format: uuid`) |
| Dates | `YYYY-MM-DD` (`format: date`) |
| Timestamps | ISO 8601 UTC (`format: date-time`, e.g. `2026-12-19T14:30:00Z`) |
| Authentication | JWT Bearer (`Authorization: Bearer <access_token>`) |
| Pagination query params | `page` (default `0`), `size` (default `20`, max `100`) |

---

## 3. Standard Response Wrappers

### 3.1 Single-Resource / Non-Paginated Success Response
Every `200` / `201` response with a body uses the standard wrapper:
```json
{
  "success": true,
  "message": "Operation completed successfully",
  "data": {},
  "meta": null
}
```

### 3.2 Paginated Success Response
```json
{
  "success": true,
  "message": "Records retrieved successfully",
  "data": [],
  "meta": {
    "page": 0,
    "size": 20,
    "totalElements": 100,
    "totalPages": 5
  }
}
```

### 3.3 Error Response (RFC 9457 Problem Details)
All `4xx` and `5xx` error responses use `Content-Type: application/problem+json`:
```json
{
  "type": "about:blank",
  "title": "Validation Failed",
  "status": 400,
  "detail": "The submitted request contains invalid data.",
  "instance": "/api/v1/sadhana/me/entries",
  "code": "VALIDATION_ERROR",
  "errors": [
    {
      "field": "entryDate",
      "message": "Entry date is required"
    }
  ]
}
```

### 3.4 HTTP Status Codes
| Code | Usage |
|---|---|
| `200` | Successful read, update, or action returning a body |
| `201` | Resource created |
| `202` | Accepted for asynchronous processing |
| `204` | Successful operation without a response body (e.g. `DELETE`) |
| `400` | Malformed request or Bean Validation failure |
| `401` | Missing, expired, or invalid JWT / credentials |
| `403` | Authenticated user lacks role, centre, or ownership permission |
| `404` | Resource not found |
| `409` | State conflict (duplicate entry, invalid workflow transition, overlapping IM appointment) |
| `422` | Semantically invalid input (if adopted by team) |
| `429` | Rate limit exceeded (e.g. OTP requests/verification) |
| `500` | Unexpected internal server error |

### 3.5 Canonical Error Codes
| Code | HTTP | Meaning |
|---|---|---|
| `VALIDATION_ERROR` | `400` | Request body or query parameter validation failed |
| `PARTIAL_ENTRY_NOT_ALLOWED` | `400` | Sadhana daily entry is missing one or more required activities |
| `UNAUTHORIZED` / `INVALID_OTP` | `401` | Missing/expired/invalid JWT, refresh token, or OTP |
| `FORBIDDEN` | `403` | Caller lacks role, centre, or ownership permission |
| `RESOURCE_NOT_FOUND` | `404` | Target entity does not exist |
| `WEEK_PERMANENTLY_LOCKED` | `409` | Sadhana week is past Tuesday `00:00:00` IST exclusive |
| `SEVA_SLOT_FULL` | `409` | Daily capacity reached for selected Seva |
| `ALREADY_BOOKED` | `409` | Devotee already booked this Seva on this date |
| `CENTRE_FREQUENCY_LIMIT_REACHED` | `409` | Centre weekly frequency limit reached for Seva |
| `WEEK_NOT_OPEN` | `409` | Booking for the selected Seva week has not opened yet (opens Saturday `00:00:00` IST) |
| `USER_ON_BREAK` | `409` | Devotee is currently `On Break` and must turn it off before booking |
| `CAPACITY_BELOW_BOOKED` | `409` | New `capacityPerDay` is below already-booked count on an upcoming date |
| `ACTIVE_FUTURE_SEVAS_EXIST` | `409` | Cannot turn `On Break` while holding unreplaced future Sevas |
| `DESIGNATION_CONFLICT` | `409` | Devotee already holds an active centre designation (single designation at a time rule) |
| `DEVOTEE_ON_BREAK_LOCKED` | `409` | Devotee is snapshotted as `ON_BREAK` for that date; attendance cannot be marked |
| `FUTURE_DATE_NOT_ALLOWED` | `400` | Morning Program attendance cannot be recorded for future dates |
| `ALREADY_REGISTERED` | `409` | Mobile number is already registered |
| `RATE_LIMIT_EXCEEDED` | `429` | OTP resend cooldown or hourly/daily cap exceeded (see `Retry-After` header) |
| `OTP_ATTEMPTS_EXCEEDED` | `429` | OTP invalidated after 5 failed verification attempts |
| `INTERNAL_ERROR` | `500` | Unexpected server error |

---

## 4. Security & Data Integrity Rules

1. **Server-Derived Identity & Permissions:** The backend always derives `userId`, `role`, centre permissions, counsellor relationship, IM appointment, and account status from the authenticated JWT/database — never from client payloads.
2. **Server-Calculated Sadhana Scores:** Clients submit raw activity values only. Request DTOs must never accept authoritative scores.
3. **No Deletion of Historical Sadhana:** Historical Sadhana entries cannot be deleted (`DELETE` is prohibited). Corrections via `PATCH` must preserve immutable audit history.
4. **No Sensitive Data Exposure:** User profile responses must never expose password hashes, OTPs, or refresh tokens.
5. **Mandatory Rejection Reasons:** When `decision` is `REJECT` (especially IM Seva completion rejection, preacher decisions, transfer/counsellor decisions), a non-empty `reason` is mandatory.
6. **Preacher View-Only Centre Visibility:** Preachers can view Sadhana and Seva records of all active residents in their own centre (view-only, regardless of counsellor) and assigned counselees outside their centre.
7. **IM Role Separation:** An IM is always a devotee account, never a preacher account, does not perform Seva, and cannot have overlapping active appointments for the same centre.

---

## 5. Spring Boot Implementation Guidelines

- Follow `com.sadhana.<module>.{controller,service,repository,entity,dto}` separation.
- Controllers handle HTTP mapping and Bean Validation (`@Valid`) only; business logic belongs in `@Service` classes.
- Use `@RestControllerAdvice` to map exceptions to `ProblemDetail` (`application/problem+json`).
- Use `@Transactional` for multi-step state transitions and audit logging.
- Manage all schema changes via Hibernate (`ddl-auto=update`) and store timestamps in UTC.