# Backend Handoff: Mentee Operations

This note is for backend team implementation only. Frontend was aligned to consume the current mentorship endpoints and payload shapes.

## Why this handoff exists

Frontend mentee flows now depend on strict endpoint and payload consistency for:

- listing mentees
- creating mentees
- retrieving mentee detail
- updating mentees

A few backend-side guarantees are needed so UX stays stable and predictable.

## Requested backend additions/guarantees

### 1) Keep update endpoint path stable

Expected endpoint:

- `PATCH /api/mentors/mentees/{mentee_id}/update/`

Why:

- Frontend update operation targets this path. Any path drift creates silent update failures.

### 2) Use a dedicated update serializer for mentees

Recommended:

- Keep a dedicated `MenteeUpdateSerializer` limited to editable fields only.
- Do not expose read-only fields as writable in update requests.

Why:

- Prevents accidental writes to immutable/system-managed fields.
- Produces cleaner OpenAPI docs and fewer client validation mismatches.

### 3) Enforce mentor ownership on detail and update

Required query scope:

- For detail/update, always filter by both mentee id and authenticated mentor profile.

Why:

- Prevents cross-mentor data access and edits.
- Keeps authorization behavior consistent with list endpoint.

### 4) Keep create payload fields canonical

Expected create request keys:

- `first_name`
- `last_name`
- `estimated_age` (optional)
- `school_name` (optional)
- `school_status`
- `personal_phone` (optional)
- `force_create` (optional)

Why:

- Frontend maps user full name into first/last name before submit.
- Field naming consistency avoids 400 validation noise.

### 5) Keep response fields canonical (snake_case)

Expected response keys used by frontend parser:

- `id`
- `first_name`
- `last_name`
- `full_name`
- `estimated_age`
- `school_name`
- `school_status`
- `personal_phone`
- `primary_mentor`
- `created_at`
- `updated_at`

Why:

- Frontend parser is resilient but relies on these canonical names to avoid fallback logic.

### 6) Return ordered mentee lists (newest first)

Recommended list ordering:

- `order_by("-created_at")`

Why:

- Keeps newly added mentees visible immediately at top of list, matching user expectation.

### 7) Soft-duplicate behavior contract for create

Expected behavior:

- On potential duplicate, return HTTP 409 with:
  - `detail`
  - `possible_duplicate`
  - `duplicate_name`

Why:

- Frontend can surface actionable conflict feedback and support force-create confirmation flows.

## Error contract (minimum)

Please keep these statuses/messages stable:

- `401` unauthenticated
- `404` mentee not found (for out-of-scope mentor too)
- `409` duplicate candidate on create

Why:

- Frontend screens use these semantics for empty/not-found/error UX.

## Optional improvements (nice to have)

- Add pagination metadata to mentee list when volume grows.
- Add search query support server-side (name, phone, school).
- Add bulk update endpoint for school status changes.

These are not blockers for current frontend release.
