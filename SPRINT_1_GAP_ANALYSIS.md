# MentorHer Sprint 1 – Gap Analysis & Completion Status

**Generated:** April 30, 2026  
**Status:** 70–75% Complete  
**Deadline:** March 13, 2026 (OVERDUE)

---

## Executive Summary

The MentorHer app has **strong core functionality** for mentors (onboarding, training, certification, mentee roster, reporting) but is **missing the critical Admin Dashboard** that is essential for Sprint 1 success. Without the admin dashboard, staff cannot monitor program health, detect risk, or trigger real-world intervention—which are core Sprint 1 objectives.

### Key Gaps:

1. **⚠️ Backend Dashboard Endpoints** – Frontend dashboard exists, backend exposure still incomplete (CRITICAL)
2. **❌ Analytics & Export** – Data export (CSV) not implemented (CRITICAL)
3. **⚠️ Risk Engine Integration** – Backend exists, frontend now includes admin risk actions, but reporting-risk parity still incomplete
4. **⚠️ Session Detail Tracking** – Sessions tracked at report level, not individually
5. **✅ Core Flows** – Registration, training, certification, mentee management, reporting mostly complete

---

## 1. Registration & Onboarding Flow ✅ (80% Complete)

### Implemented:

- ✅ Phone number (OTP) registration
- ✅ Email optional support
- ✅ Language selection (English/French)
- ✅ Full profile setup (display name, first name, last name, bio)
- ✅ Profile completion gatekeeper

### Files:

- Frontend: `lib/features/auth/view/registration_view.dart`, `otp_verification_view.dart`, `profile_setup_view.dart`
- Backend: `users/models.py`, `users/views.py`

### Missing:

- [ ] Optional mentor name selection during onboarding (PRD 3.1 – "Mentor name if they have one")
- [ ] "Request a Mentor" flow for users without mentor (PRD 3.1)
- [ ] Location capture (PRD 3.1 mentions "Location" field)

**Status:** Functional but missing optional flow branches. Core auth works.

---

## 2. Training Modules (LMS) ✅ (90% Complete)

### Implemented:

- ✅ Module types: TEXT_ARTICLE, VIDEO_MP4, AUDIO_MP3, PDF_DOC
- ✅ Module progress tracking (locally and via backend)
- ✅ Module re-open and resume capability
- ✅ Content file streaming (video, audio, PDF)
- ✅ Module completion detection (based on engagement rules)
- ✅ Section-based organization
- ✅ Progress persistence to backend via `/save-position/` endpoint
- ✅ Offline caching (Dio handles HTTP caching; offline resume not yet verified)

### Files:

- Frontend: `lib/features/trainning/view/module_detail_view.dart`, `training_provider.dart`, `training_models.dart`
- Backend: `lms/views.py`, `lms/serializers.py`, `lms/module_progress_service.py`

### Missing:

- [ ] **Offline caching verification** – Module content should be downloadable for offline study (PRD 3.2)
- [ ] **No possibility to skip** – Backend should enforce sequential or gated progression (not yet enforced on frontend)

**Status:** Core module flow works. Offline caching needs testing.

---

## 3. Quizzes & Certification ✅ (85% Complete)

### Implemented:

- ✅ Section quizzes with multiple choice questions
- ✅ Final quiz unlock logic (based on global progress + all section quizzes passed)
- ✅ Auto-grading (backend evaluates answers)
- ✅ 80% pass threshold
- ✅ Certificate generation & retrieval (with certificate number)
- ✅ Retake allowed (quiz history tracked)
- ✅ Mentor role promotion (when final quiz passed ≥80%, role changes to MENTOR) – **Just implemented**
- ✅ PDF certificate (stub in frontend; backend marks `pdf_url`)

### Files:

- Frontend: `lib/features/trainning/view/quiz_view.dart`, `certificates_view.dart`
- Backend: `lms/models.py` (Certificate model), `lms/views.py` (submit quiz endpoints)

### Gaps:

- [ ] **Certificate PDF generation** – Backend has placeholder; no actual PDF endpoint
- [ ] **Certificate verification URL** – Listed in serializer but not fully exposed
- [ ] **Role change reflection** – Mentor status updates backend; frontend should show "Mentor role active" banner (just added to certificates view)

**Status:** 85% complete. Cert generation needs backend PDF implementation.

---

## 4. Mentor Roster (Mentees) ✅ (75% Complete)

### Implemented:

- ✅ Add mentee (name, estimated age, school, school status, phone, notes)
- ✅ Edit mentee details
- ✅ View list of mentees
- ✅ Phone field (mandatory for future reconciliation)
- ✅ School status enum (IN_SCHOOL, OUT_OF_SCHOOL, DROPOUT_RISK, GRADUATED)
- ✅ Mentee detail view with full information

### Files:

- Frontend: `lib/features/mentees/view/add_mentee_view.dart`, `mentee_detail_view.dart`, `all_mentees_view.dart`
- Backend: `mentorship/models.py` (Mentee model), `mentorship/views.py`

### Missing:

- [ ] **Unclaimed user accounts feature** – PRD 4 asks: "Can we have them as unclaimed user accounts?" Currently mentees don't auto-create linked user accounts
- [ ] **Mentee search/filter** – List view lacks search or filtering by school status / name
- [ ] **Mentee deletion** – No delete endpoint; soft-delete support exists in model but no UI

**Status:** Core roster works. Mentee linking and search are missing.

---

## 5. Session Reporting Flow ✅ (70% Complete)

### Implemented:

- ✅ Certified mentors can submit weekly reports
- ✅ Session count tracking
- ✅ Session type (one-on-one, group, remote) – Backend support
- ✅ Date selection
- ✅ Session notes
- ✅ Summary, challenges, highlights fields
- ✅ Report status tracking (DRAFT, SYNCING, PROCESSING, FLAGGED_AUTO, APPROVED, REJECTED)
- ✅ Automatic ReportID (UUID)
- ✅ Mentee selection (add existing or new)
- ✅ Session history view

### Files:

- Frontend: `lib/features/reporting/view/submit_report_view.dart`, `reports_view.dart`
- Backend: `reporting/models.py`, `reporting/views.py`, `reporting/services.py`

### Missing:

- [ ] **Individual session detail tracking** – Currently reports have `sessions_count` and general notes, but NOT individual session records (type, mentees per session, hours per session, attendees)
- [ ] **Session photos** – PRD 5 mentions "optional photo"; backend supports but frontend form doesn't expose
- [ ] **GPS location** – Backend has `gps_lat`, `gps_long` but not captured in form
- [ ] **Session hours tracking** – No `total_hours` field per session or per report
- [ ] **Add new mentees while reporting** – Not exposed in report form UI

**Status:** Basic reporting works. Individual session detail is incomplete.

---

## 6. Admin Dashboard ✅ (70% Complete – Frontend Built, Awaiting Backend Endpoints)

### ✅ JUST BUILT (April 28, 2026):

#### A. Mentor View ✅

- ✅ Mentor list (`AdminMentorsView`)
- ✅ Last active date (with "days ago" formatting)
- ✅ Reports submitted this week + total
- ✅ XP balance
- ✅ Certification status (badge)
- ✅ Risk flags display
- ✅ Inactivity warning (2+ weeks unactive)

#### B. View Mentees ✅

- ✅ Deduplicated mentee list (`AdminMenteesView`)
- ✅ School status with color coding
- ✅ Last attendance date
- ✅ Duplicate detection (appears in multiple rosters)
- ✅ Age display
- ✅ Risk status badges
- ✅ Session tracking (30-day)

#### C. Session View ✅

- ✅ Total sessions dashboard (`AdminSessionsView`)
- ✅ By week (weekly trend)
- ✅ By mentor (sessions + hours)
- ✅ By location (with GPS display)
- ✅ Attendance rate
- ✅ Session type breakdown (in-person vs. remote)

#### D. Risk Flags ✅

- ✅ Risk flag board (`AdminRisksView`)
- ✅ Displays all risk types (missing reports, mentor absent, mentee absent, problem notes)
- ✅ Severity levels with color coding (CRITICAL/HIGH/MEDIUM/LOW)
- ✅ Action buttons: "Needs follow-up", "Intervention started", "Resolved"
- ✅ Expandable details with audit trail
- ✅ Auto-refresh after action
- ⚠️ Backend currently exposes resolve-only action (`resolution_notes`), so follow-up/intervention are tracked as notes, not distinct status states

#### E. Staff Actions ⚠️

- ✅ View pending risks and act on them (risk board)
- ✅ Risk resolution with notes
- ⚠️ Register new certified mentors (backend endpoint exists via `/users/register/`)
- ⚠️ Submit report on behalf of mentor (backend endpoint `/reports/submit-proxy/` exists)

### Backend Support:

- ✅ Risk flag model & auto-flagging logic exists
- ✅ Proxy report submission endpoint exists (`/reports/submit-proxy/`)
- ✅ Risk resolution endpoint exists
- ✅ Staff role hierarchy (SECTOR_CHIEF, ADMIN_HQ, SUPER_ADMIN) implemented
- ✅ ReportingDashboard stats functions exist (get_week_overview, get_mentor_stats, etc.)
- ⚠️ **Dashboard API endpoints NOT YET EXPOSED** – See [BACKEND_DASHBOARD_GAPS.md](BACKEND_DASHBOARD_GAPS.md)

### Frontend: ✅ BUILT

  - Models: `AdminModelsModel` (week overview, mentor stats, mentee stats, risk flags, trends, session analytics)
  - Repository: `AdminRepository` (API calls with mock handling)
  - Providers: `admin_provider.dart` (Riverpod state management)
  - Views:
    - `AdminDashboardView` – Main dashboard with week overview + quick actions
    - `AdminMentorsView` – Mentor list with filtering/stats
    - `AdminMenteesView` – Mentee deduplication view
    - `AdminRisksView` – Risk flag board with action buttons
    - `AdminSessionsView` – Session analytics

 ✅ **Navigation wired** – GoRouter routes added for all admin views
 ✅ **Admin repository provider** – Registered in DI via `apiClientProvider`

 **Status:** 85% Complete. Frontend UI fully built and wired. Awaiting:
1. Backend to expose dashboard endpoints (see BACKEND_DASHBOARD_GAPS.md)
2. Backend response shape stabilization for dashboard contract
 3. Backend role-action parity for risk follow-up/intervention states

---

## 7. Analytics & Data Export ❌ (0% Complete – CRITICAL GAP)

### Required Metrics (PRD Section 7):

- [ ] Mentor activation rate
- [ ] Weekly report submission rate
- [ ] Unique mentees per mentor
- [ ] Attendance continuity (last date + trend)
- [ ] Dropout risk detection
- [ ] Interventions started count

### Export Format:

- [ ] CSV export of all above metrics

### What Exists:

- ✅ Backend models track all necessary data
- ✅ Risk flag system can flag dropout risks
- ❌ **No analytics views** in frontend
- ❌ **No CSV export endpoint** in backend
- ❌ **No metrics aggregation service**

### What Needs to Be Built:

1. **Backend analytics service** (2 days):
   - Aggregation functions for mentor activation, report trends, mentee attendance
   - CSV generation utility
   - Endpoint to serve CSV download

2. **Frontend analytics view** (2 days):
   - Charts (mentor activation rate, weekly submission, dropout risk)
   - Data table with export button
   - Date range filtering

**Status:** NOT STARTED.

---

## 8. Risk Engine Integration ⚠️ (50% Complete)

### Implemented:

- ✅ Backend auto-flags reports that trigger risk rules
- ✅ RiskFlag model created with statuses (PENDING, FLAGGED, RESOLVED)
- ✅ Risk resolution endpoint for staff
- ✅ Risk rules: missing reports, inactivity, mentee non-attendance, problem notes

### Missing:

- [ ] Frontend risk flag details view (`lib/features/reporting/view/risks_view.dart` exists but may be incomplete)
- [ ] Dedicated backend status transitions for follow-up/intervention (currently only resolve endpoint exists with notes)

**Status:** 65%. Frontend admin risk actions exist; backend needs richer action-state support.

---

## 9. Certification & Role Transition ⚠️ (80% Complete)

### Implemented:

- ✅ Mentor certification upon passing final quiz (≥80%)
- ✅ `is_certified_active` flag in `MentorProfile`
- ✅ Certification gatekeeper for reporting (`@RequiresCertification`)
- ✅ Role change from MENTEE to MENTOR in User model
- ✅ Certificate model with certificate number and PDF placeholder

### Just Added:

- ✅ Certificate screen now shows "Mentor role is active" banner
- ✅ `currentUserProvider` refresh after final quiz (so role change reflects everywhere)

**Status:** 80%. Certificate PDF generation still needed.

---

## 10. Authentication & Authorization ✅ (85% Complete)

### Implemented:

- ✅ OTP-based auth (no password)
- ✅ Phone & email OTP channels
- ✅ JWT token management
- ✅ Session validity checks (14-day window)
- ✅ Role-based access control (MENTEE, MENTOR, SECTOR_CHIEF, ADMIN_HQ, SUPER_ADMIN)
- ✅ Permission decorators (`@RequiresCertification`, `@IsSectorChiefOrAbove`)

### Missing:

- [ ] Admin role guards in frontend GoRouter (for dashboard access)

**Status:** 85%. Backend solid; frontend just needs route gating.

---

## Summary Table

| Feature                   | Status    | Priority     | Est. Days to Complete         |
| ------------------------- | --------- | ------------ | ----------------------------- |
| Registration & Onboarding | 80% ✅    | Medium       | 1–2                           |
| Training Modules (LMS)    | 90% ✅    | Medium       | 1 (offline caching test)      |
| Quizzes & Certification   | 85% ✅    | High         | 2–3 (PDF generation)          |
| Mentee Roster             | 75% ✅    | Medium       | 1–2                           |
| Session Reporting         | 70% ✅    | High         | 2–3 (session details, photos) |
| **Admin Dashboard**       | **80% ✅** | **CRITICAL** | **1–2** (backend endpoints + role guards) |
| **Admin Dashboard**       | **85% ✅** | **CRITICAL** | **1–2** (backend endpoints + contract cleanup) |
| **Analytics & Export**    | **0% ❌** | **CRITICAL** | **3–4**                       |
| Risk Engine               | 50% ⚠️    | High         | 1                             |
| Certification & Role      | 80% ✅    | Medium       | 1 (PDF cert)                  |

---

## Critical Path to Sprint 1 Completion

To launch Sprint 1 by deadline (already overdue), prioritize **in this order**:

### Phase 1 (Urgent – 2–3 days):

1. **Admin Dashboard Backend Exposure** (2–3 days)
   - Backend stats endpoints
   - Response contract stabilization
   - Role guards verification

### Phase 2 (High – 3–4 days):

2. **Analytics & Export** (3–4 days)
   - Backend metrics aggregation
   - CSV export
   - Frontend analytics view

### Phase 3 (Medium – 2–3 days):

3. **Session Detail Tracking** (2–3 days)
   - Add individual session records to reports
   - Capture session type, mentees, hours, photo per session

### Phase 4 (Polish – 1–2 days):

4. **Certificate PDF Generation** (1–2 days)
   - Backend PDF generation service
   - Make certificates downloadable

---

## What Was Just Added (This Session)

1. ✅ **Module progress persistence** – `/save-position/` calls now made when modules are opened
2. ✅ **LMS progress repository methods** – `saveModuleProgress()`, `listModuleProgress()`, `updateModuleProgress()` added
3. ✅ **Current user refresh on final quiz** – Role change (mentee→mentor) now propagates app-wide
4. ✅ **Certificate number display** – Certificates screen now shows `certificateNumber`
5. ✅ **Mentor role banner** – Certificates view displays "Mentor role is active" or "Finish course to unlock Mentor role"

---

## Recommendations

1. **Immediate:** Start admin dashboard development (highest ROI for Sprint 1 success)
2. **Parallel:** Begin session details schema changes to support per-session tracking
3. **Backend:** Implement dashboard endpoints (`/dashboard/*`)
4. **Frontend:** Create admin module with role-gated routes
5. **Testing:** Verify offline module caching behavior end-to-end
6. **Deployment:** Plan staggered rollout (mentors first, then staff dashboard)

---

## Open Questions for Product/Design

1. Should mentees auto-create user accounts, or remain in unclaimed state until they "claim" their profile?
2. What makes a session "at-risk" (problem notes keywords, low attendance, etc.)?
3. Should intervention history (follow-ups, actions taken) be tracked separately from risk flags?
4. Is the 65% global progress threshold (for final quiz unlock) correct, or should it be configurable per course?

---

**Last Updated:** April 30, 2026  
**Next Review:** After admin dashboard implementation
