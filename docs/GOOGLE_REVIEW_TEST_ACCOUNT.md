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

## Google Play Console (Restricted Access) - Copy/Paste

Use the following values in the Google Play Console form.

### Instruction name

Google Play review access using fixed OTP account

### Username, email address or phone number

reviewer@test.com

### Password

123456

### Instructions text (English)

Use the test account below to access all restricted parts of the app.

- Login method: Email + OTP
- Email: reviewer@test.com
- OTP code: 123456

Steps:

1. Open the app and choose login with email.
2. Enter reviewer@test.com and continue.
3. When asked for OTP, enter 123456.
4. You will be logged in and can access authenticated/restricted features.

Notes:

- This account is reserved for Google Play review.
- If access fails, please retry once and ensure internet connection is available.
