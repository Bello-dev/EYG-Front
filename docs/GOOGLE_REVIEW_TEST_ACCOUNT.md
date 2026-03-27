# Google Review Test Account (Option 1: Fixed OTP)

This app now supports a dedicated reviewer account:

- **Email:** `reviewer@test.com`
- **Fixed OTP:** `123456`

## Frontend behavior implemented

- If identifier is `reviewer@test.com` (email channel), `sendOtp` succeeds immediately.
- OTP verification only accepts `123456` for that reviewer email.
- Flow still calls the normal `verify-otp` backend endpoint so tokens are issued normally.

## Backend requirements (for Google validation)

To ensure testers can access all authenticated features, backend must:

1. Ensure user `reviewer@test.com` exists and is active (not banned).
2. In `POST /auth/verify-otp/`, accept `otp_code=123456` when `email=reviewer@test.com`.
3. Return a **normal auth response** (same as production login), including:
   - `access`
   - `refresh`
   - `isNewUser` / `is_new_user`
   - `user`
4. Keep permissions/scopes for this account sufficient to review required app features.

## Recommended backend safety controls

- Gate this rule behind an environment flag (example: `GOOGLE_REVIEW_OTP_ENABLED=true`).
- Restrict to the single email `reviewer@test.com` only.
- Disable/remove rule after Google review approval.
