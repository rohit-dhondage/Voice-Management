#!/usr/bin/env python3
"""Live Backend + OpenAPI Contract Smoke Test (zero external dependencies).

Usage:
  python smoke_test_api.py
  python smoke_test_api.py --base-url http://localhost:8080/api/v1
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any


def parse_openapi_schemas(yaml_path: Path) -> dict[str, dict[str, Any]]:
    """Lightweight pure-Python parser for components.schemas in openapi.yaml."""
    if not yaml_path.exists():
        return {}
    lines = yaml_path.read_text(encoding="utf-8").splitlines()
    schemas: dict[str, dict[str, Any]] = {}
    in_components = False
    in_schemas = False
    current_schema: str | None = None
    section: str | None = None  # "required" | "properties"
    current_prop: str | None = None
    in_items = False

    for raw in lines:
        stripped = raw.strip()
        if not stripped or stripped.startswith("#"):
            continue
        indent = len(raw) - len(raw.lstrip(" "))

        if indent == 0:
            in_components = stripped == "components:"
            in_schemas = False
            current_schema = None
            continue
        if not in_components:
            continue

        if indent == 2:
            in_schemas = stripped == "schemas:"
            current_schema = None
            continue
        if not in_schemas:
            continue

        if indent == 4 and stripped.endswith(":"):
            current_schema = stripped[:-1]
            schemas[current_schema] = {"type": "object", "required": [], "properties": {}}
            section = None
            current_prop = None
            in_items = False
            continue
        if current_schema is None:
            continue

        if indent == 6:
            in_items = False
            current_prop = None
            if stripped.startswith("type:"):
                schemas[current_schema]["type"] = stripped.split(":", 1)[1].strip()
            if stripped == "required:":
                section = "required"
            elif stripped == "properties:":
                section = "properties"
            else:
                section = None
            continue

        if section == "required" and indent == 8 and stripped.startswith("- "):
            schemas[current_schema]["required"].append(stripped[2:].strip())
        elif section == "properties":
            if indent == 8 and stripped.endswith(":"):
                current_prop = stripped[:-1]
                schemas[current_schema]["properties"][current_prop] = {}
                in_items = False
            elif current_prop is not None:
                if indent == 10:
                    in_items = stripped == "items:"
                    m = re.match(r"\$ref:\s*['\"]#/components/schemas/([^'\"]+)['\"]", stripped)
                    if m:
                        schemas[current_schema]["properties"][current_prop]["$ref"] = m.group(1)
                    elif stripped.startswith("type:"):
                        schemas[current_schema]["properties"][current_prop]["type"] = stripped.split(":", 1)[1].strip()
                elif indent == 12 and in_items:
                    m = re.match(r"\$ref:\s*['\"]#/components/schemas/([^'\"]+)['\"]", stripped)
                    if m:
                        schemas[current_schema]["properties"][current_prop]["items_ref"] = m.group(1)

    return schemas


def validate_against_schema(
    data: Any,
    schema_name: str,
    schemas: dict[str, dict[str, Any]],
    path: str = "data",
    depth: int = 0,
) -> list[str]:
    """Validate required fields recursively against parsed OpenAPI schemas."""
    if depth > 6 or schema_name not in schemas or data is None:
        return []
    schema = schemas[schema_name]
    errors: list[str] = []

    if schema.get("type") not in (None, "object"):
        return []
    if isinstance(data, list):
        return errors
    if not isinstance(data, dict):
        return [f"{path}: expected object for {schema_name}, got {type(data).__name__}"]

    for req in schema.get("required", []):
        if req not in data:
            errors.append(f"{path}.{req}: missing required field (schema {schema_name})")

    props = schema.get("properties", {})
    for key, val in data.items():
        if key not in props or val is None:
            continue
        p = props[key]
        if "$ref" in p:
            errors.extend(validate_against_schema(val, p["$ref"], schemas, f"{path}.{key}", depth + 1))
        elif "items_ref" in p and isinstance(val, list) and val:
            errors.extend(
                validate_against_schema(val[0], p["items_ref"], schemas, f"{path}.{key}[0]", depth + 1)
            )
    return errors


def http_json(
    method: str,
    url: str,
    body: dict[str, Any] | None = None,
    token: str | None = None,
    timeout: int = 90,
) -> tuple[int, Any]:
    headers = {"Accept": "application/json"}
    data_bytes = None
    if body is not None:
        headers["Content-Type"] = "application/json"
        data_bytes = json.dumps(body).encode("utf-8")
    if token:
        headers["Authorization"] = f"Bearer {token}"

    req = urllib.request.Request(url, data=data_bytes, headers=headers, method=method)
    for attempt in range(2):
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                raw = resp.read().decode("utf-8")
                return resp.status, (json.loads(raw) if raw else None)
        except urllib.error.HTTPError as e:
            raw = e.read().decode("utf-8", errors="replace")
            if e.code in (502, 503, 504) and attempt == 0:
                continue
            try:
                return e.code, json.loads(raw)
            except Exception:
                return e.code, raw
        except Exception as e:
            if attempt == 0:
                continue
            return 0, {"detail": f"Network/timeout error: {e}"}
    return 0, {"detail": "Unknown error"}


def login_dev_user(base_url: str, mobile: str, otp: str = "123456") -> tuple[str | None, str | None]:
    status, _ = http_json("POST", f"{base_url}/auth/otp/request", {"mobileNumber": mobile, "purpose": "LOGIN"})
    if status not in (200, 201):
        return None, f"otp/request HTTP {status}"
    status, ver = http_json(
        "POST", f"{base_url}/auth/otp/verify", {"mobileNumber": mobile, "otp": otp, "purpose": "LOGIN"}
    )
    if status != 200 or not isinstance(ver, dict):
        return None, f"otp/verify HTTP {status}"
    vt = (ver.get("data") or {}).get("verificationToken")
    if not vt:
        return None, "missing verificationToken"
    status, login = http_json(
        "POST", f"{base_url}/auth/login", {"mobileNumber": mobile, "verificationToken": vt}
    )
    if status != 200 or not isinstance(login, dict):
        return None, f"auth/login HTTP {status}"
    data = login.get("data") or {}
    token = data.get("accessToken") or (data.get("tokens") or {}).get("accessToken")
    if not token:
        return None, "missing accessToken"
    return token, None


def login_admin(base_url: str, email: str, password: str, totp_code: str = "123456") -> tuple[str | None, str | None]:
    status, login = http_json(
        "POST", f"{base_url}/admin/auth/login", {"email": email, "password": password}
    )
    if status != 200 or not isinstance(login, dict):
        return None, f"admin/auth/login HTTP {status}"
    challenge = (login.get("data") or {}).get("challengeToken")
    if not challenge:
        return None, "missing challengeToken"
    status, mfa = http_json(
        "POST", f"{base_url}/admin/auth/mfa/verify", {"challengeToken": challenge, "totpCode": totp_code}
    )
    if status != 200 or not isinstance(mfa, dict):
        return None, f"admin/auth/mfa/verify HTTP {status}"
    token = (mfa.get("data") or {}).get("accessToken")
    if not token:
        return None, "missing admin accessToken"
    return token, None


def main() -> int:
    parser = argparse.ArgumentParser(description="Smoke-test live Sadhana Tracker API against openapi.yaml")
    parser.add_argument(
        "--base-url",
        default="https://voice-management.onrender.com/api/v1",
        help="Backend API base URL (default: Render live URL)",
    )
    args = parser.parse_args()
    base_url = args.base_url.rstrip("/")

    openapi_path = Path(__file__).resolve().parents[2] / "api-contract" / "openapi.yaml"
    schemas = parse_openapi_schemas(openapi_path)
    print(f"Target: {base_url}")
    print(f"OpenAPI schemas loaded: {len(schemas)} ({openapi_path.name})")
    print("-" * 72)

    failures = 0

    def check(
        label: str,
        method: str,
        path: str,
        token: str | None = None,
        allowed_statuses: tuple[int, ...] = (200,),
        data_schema: str | None = None,
    ) -> None:
        nonlocal failures
        status, payload = http_json(method, f"{base_url}{path}", token=token)
        if status not in allowed_statuses:
            failures += 1
            detail = payload.get("detail") if isinstance(payload, dict) else str(payload)[:120]
            print(f"[FAIL] {label:42s} -> HTTP {status} ({detail})")
            return

        schema_errs: list[str] = []
        if data_schema and isinstance(payload, dict) and status == 200:
            schema_errs = validate_against_schema(payload.get("data"), data_schema, schemas)

        if schema_errs:
            failures += 1
            print(f"[FAIL] {label:42s} -> HTTP {status} | SCHEMA MISMATCH: {schema_errs[0]}")
            for extra in schema_errs[1:4]:
                print(f"       {'':42s}   {extra}")
        else:
            print(f"[PASS] {label:42s} -> HTTP {status}")

    # 1. Public endpoints
    check("Public: GET /app/config", "GET", "/app/config", data_schema="AppConfigData")
    check("Public: GET /centres", "GET", "/centres")
    check("Public: GET /groups", "GET", "/groups")

    # 2. Devotee (+919000000014 Yudhishtir Devotee)
    dev_token, err = login_dev_user(base_url, "+919000000014")
    if not dev_token:
        print(f"[WARN] Could not login Devotee (+919000000014): {err}")
        failures += 1
    else:
        check("Devotee: GET /users/me", "GET", "/users/me", dev_token, data_schema="UserProfile")
        check("Devotee: GET /sadhana/activities", "GET", "/sadhana/activities", dev_token)
        check(
            "Devotee: GET /sadhana/me/current-week",
            "GET",
            "/sadhana/me/current-week",
            dev_token,
            data_schema="SadhanaWeekData",
        )
        check("Devotee: GET /sadhana/me/stats", "GET", "/sadhana/me/stats", dev_token)
        check("Devotee: GET /sadhana/me/history", "GET", "/sadhana/me/history?page=0&size=20", dev_token)
        check(
            "Devotee: GET /sadhana/me/score-summary",
            "GET",
            "/sadhana/me/score-summary",
            dev_token,
            data_schema="SadhanaScoreSummaryData",
        )
        check("Devotee: GET /seva/catalogue", "GET", "/seva/catalogue", dev_token)
        check("Devotee: GET /seva/roster/weekly", "GET", "/seva/roster/weekly", dev_token)
        check("Devotee: GET /seva/assignments/me", "GET", "/seva/assignments/me", dev_token)
        check("Devotee: GET /seva/me/weekly-progress", "GET", "/seva/me/weekly-progress", dev_token)
        check("Devotee: GET /leaderboards/me", "GET", "/leaderboards/me", dev_token)
        check("Devotee: GET /leaderboards/weekly/group", "GET", "/leaderboards/weekly/group", dev_token)
        check("Devotee: GET /notifications", "GET", "/notifications", dev_token)
        check(
            "Devotee: GET /notifications/unread-count",
            "GET",
            "/notifications/unread-count",
            dev_token,
            data_schema="UnreadCountData",
        )

    # 3. Head Preacher (+919000000001)
    pr_token, err = login_dev_user(base_url, "+919000000001")
    if not pr_token:
        print(f"[WARN] Could not login Preacher (+919000000001): {err}")
        failures += 1
    else:
        check("Preacher: GET /preacher/devotees", "GET", "/preacher/devotees", pr_token)
        check("Preacher: GET /preacher/dashboard", "GET", "/preacher/dashboard", pr_token)
        check("Preacher: GET /preacher/registrations/pending", "GET", "/preacher/registrations/pending", pr_token)
        check("Preacher: GET /preacher/onboarding/pending", "GET", "/preacher/onboarding/pending", pr_token)
        check(
            "Preacher: GET /counsellor-change/pending",
            "GET",
            "/counsellor-change-requests/pending",
            pr_token,
        )
        check(
            "Preacher: GET /preacher/residence-status/pending",
            "GET",
            "/preacher/residence-status-requests/pending",
            pr_token,
        )
        check(
            "Preacher: GET /preacher/requests/pending",
            "GET",
            "/preacher/requests/pending",
            pr_token,
        )

    # 4. IM (+919000000012)
    im_token, err = login_dev_user(base_url, "+919000000012")
    if not im_token:
        print(f"[WARN] Could not login IM (+919000000012): {err}")
        failures += 1
    else:
        check("IM: GET /im/dashboard", "GET", "/im/dashboard", im_token)
        check("IM: GET /im/seva/completions/pending", "GET", "/im/seva/completions/pending", im_token)
        check("IM: GET /im/seva/change-requests", "GET", "/im/seva/change-requests", im_token)
        check("IM: GET /im/seva/shortages", "GET", "/im/seva/shortages", im_token)
        check("IM: GET /im/appointments/current", "GET", "/im/appointments/current", im_token, allowed_statuses=(200, 404))

    # 5. Admin (admin1@sadhana.local)
    admin_token, err = login_admin(base_url, "admin1@sadhana.local", "Admin@1234")
    if not admin_token:
        print(f"[WARN] Could not login Admin (admin1@sadhana.local): {err}")
        failures += 1
    else:
        check("Admin: GET /admin/dashboard", "GET", "/admin/dashboard", admin_token)
        check("Admin: GET /admin/users", "GET", "/admin/users", admin_token)
        check("Admin: GET /admin/requests", "GET", "/admin/requests", admin_token)
        check("Admin: GET /admin/audit-logs", "GET", "/admin/audit-logs", admin_token)
        check("Admin: GET /admin/app-config", "GET", "/admin/app-config", admin_token)

    print("-" * 72)
    if failures:
        print(f"RESULT: {failures} check(s) FAILED.")
        return 1
    print("RESULT: ALL CHECKS PASSED.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
