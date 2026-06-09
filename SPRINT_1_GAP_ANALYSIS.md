# MentorHer Sprint 1 – Remaining Gaps

**Last Updated:** May 5, 2026  
**Current Status:** 85% Complete  
**Critical Path Items:** 3 major blockers

---

## ✅ What's Complete

- ✅ User registration & OTP auth
- ✅ Training modules (LMS) with progress tracking
- ✅ Quizzes & certification flow
- ✅ Mentor role transition (MENTEE → MENTOR on certification)
- ✅ Mentee roster management
- ✅ Session reporting (weekly reports)
- ✅ **Admin Dashboard Frontend** (all views built)
  - Admin mentors list with stats
  - Admin mentees deduplication view
  - Admin risk flags board with actions
  - Admin session analytics
  - Week overview & quick actions
- ✅ Risk engine (auto-flagging system)
- ✅ Role-based access control (backend)

---

## 🚨 CRITICAL BLOCKERS (Must Complete Sprint 1)

### 1. **Backend Dashboard Endpoints NOT EXPOSED** ⚠️ (Est. 1–2 days)

**Status:** Frontend built, backend incomplete

**What's Missing:**

- [ ] `/api/dashboard/stats/` – Week overview endpoint
- [ ] `/api/dashboard/mentors/` – Mentor list with stats
- [ ] `/api/dashboard/risks/` – Pending risk flags
- [ ] `/api/dashboard/reports/` – Session analytics (by week, mentor, location)
- [ ] Response schema contracts finalized

**Impact:** Admin dashboard UI is built but **cannot fetch data** → staff has no visibility

**Solution:** Backend needs to expose 4–5 endpoints with proper filtering & aggregation

---

### 2. **Analytics & CSV Export** ❌ (Est. 3–4 days) – NOT STARTED

**What's Missing:**

- [ ] Backend metrics aggregation service (mentor activation, report submission rate, dropout risk)
- [ ] CSV export endpoint (`/api/admin/export/`)
- [ ] Frontend analytics view with charts & date filtering

**Impact:** No reporting capability for leadership → cannot demonstrate impact

**Solution:**

1. Backend: Create `analytics_service.py` with aggregation functions
2. Backend: Add CSV export endpoint
3. Frontend: Add analytics view to admin module

---

### 3. **Frontend Admin Role Guards** ⚠️ (Est. 0.5 day)

**What's Missing:**

- [ ] GoRouter should prevent non-admin users from accessing `/admin/*` routes

**Current State:** Routes exist but not gated by role

**Solution:** Add `requiresAdminRole()` middleware to admin routes in `app_router.dart`

---

## 📋 HIGH-PRIORITY GAPS (Should Complete Sprint 1)

### 4. **Certificate PDF Generation** ⚠️ (Est. 1–2 days)

**What's Done:**

- ✅ Certificate model with `pdf_url` field
- ✅ Frontend displays certificate number

**What's Missing:**

- [ ] Backend PDF generation (using reportlab or similar)
- [ ] Downloadable certificate endpoint

**Impact:** Certificates exist but can't be downloaded/shared

---

### 5. **Individual Session Detail Tracking** ⚠️ (Est. 2–3 days)

**Current State:** Reports only track `sessions_count` + general notes

**What's Missing:**

- [ ] Separate session records (type, mentees count, hours, location, photo)
- [ ] Frontend form to capture per-session details
- [ ] Backend schema: `Session` model or nested tracking in `Report`

**Impact:** Admin analytics can't drill into session-level detail

---

## 🔄 MEDIUM-PRIORITY GAPS (Nice-to-Have)

### 6. **Offline Module Caching** ⚠️ (Est. 1 day – Testing only)

**What's Done:**

- ✅ Dio HTTP caching configured
- ✅ Module content can be streamed

**What's Missing:**

- [ ] Verification that modules work offline (needs manual testing)

---

### 7. **Mentee Account Linking** ⚠️ (Est. 2–3 days)

**What's Missing:**

- [ ] Mentees auto-create user accounts when added to roster (or remain "unclaimed")
- [ ] Mentee search/filter by name, school status
- [ ] Mentee deletion UI

**Impact:** Medium – can be done in Sprint 2

---

## 📊 Priority Execution Order

| #   | Task                               | Duration | Blocker? | Owner    |
| --- | ---------------------------------- | -------- | -------- | -------- |
| 1   | Backend dashboard endpoints        | 1–2 days | YES      | Backend  |
| 2   | Frontend admin role guards         | 0.5 day  | YES      | Frontend |
| 3   | Analytics & CSV export (backend)   | 2 days   | YES      | Backend  |
| 4   | Analytics view (frontend)          | 1 day    | YES      | Frontend |
| 5   | Certificate PDF generation         | 1–2 days | NO       | Backend  |
| 6   | Individual session detail tracking | 2–3 days | NO       | Both     |
| 7   | Offline caching validation         | 1 day    | NO       | QA       |
| 8   | Mentee account linking             | 2–3 days | NO       | Backend  |

---

## 🎯 Sprint 1 Launch Criteria

To ship, **ALL critical blockers must be resolved:**

- ✅ Backend dashboard endpoints responding
- ✅ Admin role guards protecting routes
- ✅ Analytics & export functional
- ⚠️ Certificate PDFs (can defer 1–2 weeks if needed)
- ⚠️ Session detail tracking (can defer to Sprint 2)

**Estimated Days to Launch:** 4–5 days (if done in parallel)

---

**Last Updated:** May 5, 2026
