/// API Endpoints for Omundu Django Backend (Sprint 1)
///
/// Server: https://backend.educateyounggirls.org
/// Swagger UI: https://backend.educateyounggirls.org/api/docs/
/// All JSON keys are camelCase. UUIDs for all IDs. ISO 8601 dates.
abstract class ApiEndpoints {
  // ============================================
  // BASE URL
  // ============================================

  /// Base URL — resolved from EnvConfig at runtime
  static const String baseUrl = 'https://backend.educateyounggirls.org/api';

  // ============================================
  // AUTH ENDPOINTS (/api/auth/)
  // ============================================

  /// Send OTP to phone or email
  /// POST: { "phone": "+237600000001", "channel": "sms" }
  static const String sendOtp = '/auth/send-otp/';

  /// Verify OTP code → returns access + refresh tokens
  /// POST: { "phone": "+237600000001", "otp_code": "123456" }
  static const String verifyOtp = '/auth/verify-otp/';

  /// Phone or email plus password. No OTP.
  static const String passwordLogin = '/auth/login/';
  static const String passwordSetup = '/auth/password/setup/';
  static const String passwordStatus = '/auth/password/status/';
  static const String passwordPin = '/auth/password/pin/';
  static const String passwordChange = '/auth/password/change/';
  static const String v2Today = '/v2/today/';
  static const String v2Home = '/v2/home/';
  static const String v2Analytics = '/v2/analytics/';
  static const String v2Ranking = '/v2/ranking/';
  static const String v2TodayCredit = '/v2/today/credit/';

  /// Request an OTP before irreversible account deletion.
  static const String accountDeletionRequest =
      '/auth/account-deletion/request/';

  /// Verify the OTP and permanently delete the account.
  static const String accountDeletionConfirm =
      '/auth/account-deletion/confirm/';

  /// Refresh JWT token
  /// POST: { "refresh": "..." }
  static const String refreshToken = '/auth/token/refresh/';

  /// Get current user profile
  /// GET (auth required)
  static const String me = '/auth/me/';

  /// Update my profile (partial)
  /// PATCH (auth required)
  static const String updateProfile = '/auth/profile/';

  /// Init direct R2 upload for profile photo
  /// POST: { "filename": "...", "mime_type": "image/png", "file_size": 123 }
  static const String initProfilePhotoUpload =
      '/auth/profile/photo-upload/init/';

  /// Upload profile photo through backend when browser direct R2 PUT is blocked
  static const String uploadProfilePhoto = '/auth/profile/photo-upload/';

  /// Complete profile (onboarding, first login)
  /// POST: { "display_name": "...", "first_name": "...", "last_name": "...", "bio": "..." }
  static const String completeProfile = '/auth/complete-profile/';

  /// Admin user management
  /// GET/POST (auth, ADMIN_HQ+)
  static const String adminUsers = '/auth/admin/users/';
  static const String adminUserCities = '/auth/admin/users/cities/';

  /// Admin user detail
  /// GET/PATCH/DELETE /auth/admin/users/{userId}/
  static String adminUserDetail(String userId) => '/auth/admin/users/$userId/';

  /// GET /auth/admin/pin/status/
  static const String adminPinStatus = '/auth/admin/pin/status/';

  /// POST /auth/admin/pin/setup/
  static const String adminPinSetup = '/auth/admin/pin/setup/';

  /// POST /auth/admin/pin/verify/
  static const String adminPinVerify = '/auth/admin/pin/verify/';

  /// GET /auth/admin/passkey/status/
  static const String adminPasskeyStatus = '/auth/admin/passkey/status/';

  /// POST /auth/admin/passkey/register/begin/
  static const String adminPasskeyRegisterBegin =
      '/auth/admin/passkey/register/begin/';

  /// POST /auth/admin/passkey/register/complete/
  static const String adminPasskeyRegisterComplete =
      '/auth/admin/passkey/register/complete/';

  /// POST /auth/admin/passkey/authenticate/begin/
  static const String adminPasskeyAuthenticateBegin =
      '/auth/admin/passkey/authenticate/begin/';

  /// POST /auth/admin/passkey/authenticate/complete/
  static const String adminPasskeyAuthenticateComplete =
      '/auth/admin/passkey/authenticate/complete/';

  /// POST /auth/admin/passkey/revoke-all/
  static const String adminPasskeyRevokeAll = '/auth/admin/passkey/revoke-all/';

  /// DELETE /auth/admin/passkey/{passkeyId}/
  static String adminPasskeyRevoke(String passkeyId) =>
      '/auth/admin/passkey/$passkeyId/';

  // ============================================
  // MENTORSHIP ENDPOINTS (/api/mentors/)
  // ============================================

  /// My mentor profile
  /// GET (auth, MENTOR+)
  static const String mentorProfile = '/mentors/profile/';

  /// Update my mentor profile
  /// PATCH (auth, MENTOR+)
  static const String updateMentorProfile = '/mentors/profile/update/';

  /// List my mentees
  /// GET (auth, MENTOR+)
  static const String mentees = '/mentors/mentees/';

  /// Add a mentee
  /// POST (auth, MENTOR+)
  static const String addMentee = '/mentors/mentees/add/';

  /// Mentee detail
  /// GET /mentors/mentees/{menteeId}/
  static String menteeDetail(String menteeId) => '/mentors/mentees/$menteeId/';

  /// Update mentee
  /// PATCH /mentors/mentees/{menteeId}/update/
  static String updateMentee(String menteeId) =>
      '/mentors/mentees/$menteeId/update/';

  /// My supervision links
  /// GET (auth, MENTOR+)
  static const String supervisionLinks = '/mentors/links/';

  /// Create supervision link (SECTOR_CHIEF+)
  /// POST: `{ "mentor": "<uuid>", "parent_mentor": "<uuid>" }`
  static const String createSupervisionLink = '/mentors/links/create/';

  /// Delete supervision link (SECTOR_CHIEF+)
  /// DELETE /mentors/links/{linkId}/delete/
  static String deleteSupervisionLink(String linkId) =>
      '/mentors/links/$linkId/delete/';

  /// Onboarding mentor candidates (certified mentors)
  /// GET /mentors/onboarding/mentor-candidates/?query=&locality=&limit=
  static const String onboardingMentorCandidates =
      '/mentors/onboarding/mentor-candidates/';

  /// Onboarding assignment status for current user
  /// GET /mentors/onboarding/status/
  static const String onboardingStatus = '/mentors/onboarding/status/';
  static const String mentorAssignmentRequests =
      '/mentors/assignment-requests/';
  static String assignMentorRequest(String requestId) =>
      '/mentors/assignment-requests/$requestId/assign/';
  static String cancelMentorRequest(String requestId) =>
      '/mentors/assignment-requests/$requestId/cancel/';
  static const String reportCompliance = '/reports/compliance/';
  static const String menteeImports = '/admin/imports/mentees/';

  /// Mentor certification status for current user
  /// GET /mentors/status/
  static const String mentorStatus = '/mentors/status/';

  // ============================================
  // TRAINING / LMS ENDPOINTS (/api/training/)
  // ============================================

  /// List published courses
  /// GET (auth)
  static const String courses = '/training/courses/';

  /// Course detail (modules + quiz)
  /// GET /training/courses/{courseId}/
  static String courseDetail(String courseId) => '/training/courses/$courseId/';

  /// Course progress tracking
  /// GET /training/courses/{courseId}/progress/
  static String courseProgress(String courseId) =>
      '/training/courses/$courseId/progress/';

  /// Reset all course progress for the current user (dev only).
  /// POST /training/courses/{courseId}/progress/reset/
  static String resetCourseProgress(String courseId) =>
      '/training/courses/$courseId/progress/reset/';

  /// Get progress for a specific module.
  /// GET /training/courses/{courseId}/modules/{moduleId}/progress/
  static String moduleProgress(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/progress/';

  /// Update progress for a specific module.
  /// POST /training/courses/{courseId}/modules/{moduleId}/progress/update/
  static String updateModuleProgress(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/progress/update/';

  /// Recalculate module completion (fixes stuck in-progress media).
  /// POST /training/courses/{courseId}/modules/{moduleId}/progress/recalculate/
  static String recalculateModuleProgress(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/progress/recalculate/';

  /// Manually mark a module complete for the current user.
  /// POST /training/courses/{courseId}/modules/{moduleId}/progress/mark-complete/
  static String markModuleComplete(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/progress/mark-complete/';

  /// List all module progress for a course.
  /// GET /training/courses/{courseId}/modules-progress/
  static String listModuleProgress(String courseId) =>
      '/training/courses/$courseId/modules-progress/';

  /// Save current module position immediately.
  /// POST /training/courses/{courseId}/modules/{moduleId}/save-position/
  static String saveModulePosition(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/save-position/';

  /// Get the active session for a course.
  /// GET /training/courses/{courseId}/active-session/
  static String activeSession(String courseId) =>
      '/training/courses/$courseId/active-session/';

  /// Start or resume a session for a course.
  /// POST /training/courses/{courseId}/sessions/start/
  static String startSession(String courseId) =>
      '/training/courses/$courseId/sessions/start/';

  /// Pause the active session for a course.
  /// POST /training/courses/{courseId}/sessions/pause/
  static String pauseSession(String courseId) =>
      '/training/courses/$courseId/sessions/pause/';

  /// Check whether the final quiz can be unlocked
  /// GET /training/courses/{courseId}/can-unlock-final/
  static String canUnlockFinalQuiz(String courseId) =>
      '/training/courses/$courseId/can-unlock-final/';

  /// Submit quiz answers
  /// POST /training/courses/{courseId}/section-quiz/
  /// Body: `{ "answers": { "<questionId>": "A"|"B"|"C"|"D" } }`
  static String sectionQuiz(String courseId) =>
      '/training/courses/$courseId/section-quiz/';

  /// Legacy alias for section quiz submission
  static String submitQuiz(String courseId) => sectionQuiz(courseId);

  /// Final quiz submission
  /// POST /training/courses/{courseId}/final-quiz/
  static String finalQuiz(String courseId) =>
      '/training/courses/$courseId/final-quiz/';

  /// My certificates
  /// GET (auth)
  static const String certificates = '/training/certificates/';

  /// Admin manual certificates
  /// GET /training/admin/certificates/
  static const String adminCertificates = '/training/admin/certificates/';

  /// POST /training/admin/certificates/issue/
  static const String adminCertificatesIssue =
      '/training/admin/certificates/issue/';

  static String adminCertificateShare(String certificateId) =>
      '/training/admin/certificates/$certificateId/share/';

  /// Offline / in-person learners
  /// GET/POST /training/offline-learners/
  static const String offlineLearners = '/training/offline-learners/';

  /// GET /training/offline-learners/{userId}/
  static String offlineLearnerDetail(String userId) =>
      '/training/offline-learners/$userId/';

  /// POST /training/offline-learners/{userId}/progress/
  static String offlineLearnerProgress(String userId) =>
      '/training/offline-learners/$userId/progress/';

  /// POST /training/offline-learners/{userId}/final-exam/
  static String offlineLearnerFinalExam(String userId) =>
      '/training/offline-learners/$userId/final-exam/';

  /// GET /training/offline-learners/{userId}/certificate/
  static String offlineLearnerCertificate(String userId) =>
      '/training/offline-learners/$userId/certificate/';

  /// Secure module asset access
  /// GET /training/courses/{courseId}/modules/{moduleId}/access/
  static String moduleAccess(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/access/';

  /// Direct module asset upload init.
  /// POST /training/courses/{courseId}/modules/{moduleId}/uploads/init/
  static String moduleUploadInit(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/uploads/init/';

  /// PUT /training/courses/{courseId}/modules/{moduleId}/uploads/binary/
  static String moduleUploadBinary(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/uploads/binary/';

  /// Direct module asset upload completion.
  /// POST /training/courses/{courseId}/modules/{moduleId}/uploads/complete/
  static String moduleUploadComplete(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/uploads/complete/';

  /// Admin LMS course authoring
  /// GET/POST /training/admin/courses/
  static const String adminCourses = '/training/admin/courses/';

  /// Admin LMS course detail
  /// GET/PATCH/DELETE /training/admin/courses/{courseId}/
  static String adminCourseDetail(String courseId) =>
      '/training/admin/courses/$courseId/';

  /// Admin LMS section creation
  /// POST /training/admin/courses/{courseId}/sections/
  static String adminCourseSections(String courseId) =>
      '/training/admin/courses/$courseId/sections/';

  /// Admin LMS section detail
  /// PATCH/DELETE /training/admin/courses/{courseId}/sections/{sectionId}/
  static String adminCourseSectionDetail(String courseId, String sectionId) =>
      '/training/admin/courses/$courseId/sections/$sectionId/';

  /// Admin LMS module creation
  /// POST /training/admin/courses/{courseId}/sections/{sectionId}/modules/
  static String adminCourseModules(String courseId, String sectionId) =>
      '/training/admin/courses/$courseId/sections/$sectionId/modules/';

  /// Admin LMS module detail
  /// PATCH/DELETE /training/admin/courses/{courseId}/sections/{sectionId}/modules/{moduleId}/
  static String adminCourseModuleDetail(
    String courseId,
    String sectionId,
    String moduleId,
  ) =>
      '/training/admin/courses/$courseId/sections/$sectionId/modules/$moduleId/';

  /// Admin LMS module asset deletion
  /// DELETE /training/admin/courses/{courseId}/sections/{sectionId}/modules/{moduleId}/asset/
  static String adminCourseModuleAsset(
    String courseId,
    String sectionId,
    String moduleId,
  ) =>
      '/training/admin/courses/$courseId/sections/$sectionId/modules/$moduleId/asset/';

  /// Admin LMS section quiz
  /// POST/PATCH/DELETE /training/admin/courses/{courseId}/sections/{sectionId}/quiz/
  static String adminSectionQuiz(String courseId, String sectionId) =>
      '/training/admin/courses/$courseId/sections/$sectionId/quiz/';

  /// Admin LMS final quiz
  /// POST/PATCH/DELETE /training/admin/courses/{courseId}/final-quiz/
  static String adminFinalQuiz(String courseId) =>
      '/training/admin/courses/$courseId/final-quiz/';

  /// Admin LMS validation
  /// GET /training/admin/courses/{courseId}/validate/
  static String adminCourseValidate(String courseId) =>
      '/training/admin/courses/$courseId/validate/';

  /// Admin LMS publish/unpublish
  static String adminCoursePublish(String courseId) =>
      '/training/admin/courses/$courseId/publish/';

  static String adminCourseUnpublish(String courseId) =>
      '/training/admin/courses/$courseId/unpublish/';

  /// Admin LMS reorder
  static String adminCourseReorder(String courseId) =>
      '/training/admin/courses/$courseId/reorder/';

  // ============================================
  // REPORTING ENDPOINTS (/api/reports/)
  // ============================================

  /// My reports
  /// GET (auth, MENTOR+)
  static const String myReports = '/reports/mine/';

  /// One of my reports, including the supervisor reply
  /// GET /reports/mine/{reportId}/
  static String myReport(String reportId) => '/reports/mine/$reportId/';

  /// Submit weekly report
  /// POST (auth, MENTOR+)
  static const String submitReport = '/reports/submit/';

  /// Optional session photo. POST multipart field `file`.
  static const String uploadReportProof = '/reports/proofs/';

  /// Submit proxy report (SECTOR_CHIEF+)
  /// POST
  static const String submitProxyReport = '/reports/submit-proxy/';

  /// Pending risk flags (SECTOR_CHIEF+)
  /// GET
  static const String pendingRisks = '/reports/risks/pending/';

  /// Create a manual risk flag (MENTOR+)
  /// POST
  static const String createRisk = '/reports/risks/';

  /// Resolve a risk flag (SECTOR_CHIEF+)
  /// POST /reports/risks/{riskId}/resolve/
  static String resolveRisk(String riskId) => '/reports/risks/$riskId/resolve/';
  static String riskProgress(String riskId) =>
      '/reports/risks/$riskId/progress/';

  // ============================================
  // SHOP / ECONOMY ENDPOINTS (/api/shop/)
  // ============================================

  /// My wallet (Germs balance)
  /// GET (auth)
  static const String wallet = '/shop/wallet/';

  /// Available shop items
  /// GET (auth)
  static const String shopItems = '/shop/items/';

  /// Purchase an item
  /// POST: `{ "item_id": "<uuid>" }`
  static const String purchase = '/shop/purchase/';

  /// Upcoming events
  /// GET (auth)
  static const String events = '/shop/events/';

  /// Register for an event
  /// POST /shop/events/{eventId}/register/
  static String registerEvent(String eventId) =>
      '/shop/events/$eventId/register/';

  /// Unregister from an event
  /// DELETE /shop/events/{eventId}/unregister/
  static String unregisterEvent(String eventId) =>
      '/shop/events/$eventId/unregister/';

  // ============================================
  // NOTIFICATIONS ENDPOINTS (/api/notifications/)
  // ============================================

  /// My notifications
  /// GET (auth)
  static const String notifications = '/notifications/';

  /// Unread notification count
  /// GET (auth)
  static const String unreadCount = '/notifications/unread-count/';

  /// Mark notification as read
  /// POST /notifications/{notificationId}/read/
  static String markNotificationRead(String notificationId) =>
      '/notifications/$notificationId/read/';

  /// Mark all notifications as read
  /// POST
  static const String markAllRead = '/notifications/read-all/';

  /// Register a device token for push notifications
  /// POST (auth)
  static const String registerDevice = '/notifications/devices/register/';

  /// Unregister a device token
  /// POST (auth)
  static const String unregisterDevice = '/notifications/devices/unregister/';

  // ============================================
  // AUDIT ENDPOINTS (/api/audit/) — ADMIN_HQ+
  // ============================================

  /// List audit logs
  /// GET (auth, ADMIN_HQ+)
  static const String auditLogs = '/audit/logs/';

  /// Audit log detail
  /// GET /audit/logs/{logId}/
  static String auditLogDetail(String logId) => '/audit/logs/$logId/';

  // ============================================
  // DASHBOARD ENDPOINTS (/api/dashboard/) — ADMIN_HQ+
  // ============================================

  /// Global stats
  static const String dashboardStats = '/dashboard/stats/';

  /// Mentors overview
  static const String dashboardMentors = '/dashboard/mentors/';

  /// Reports overview
  static const String dashboardReports = '/dashboard/reports/';
  static String dashboardReport(String reportId) =>
      '/dashboard/reports/$reportId/';
  static String dashboardReportReview(String reportId) =>
      '/dashboard/reports/$reportId/review/';
  static String dashboardMentorMentees(String mentorId) =>
      '/dashboard/mentors/$mentorId/mentees/';
  static String dashboardMentorProgress(String mentorId) =>
      '/dashboard/mentors/$mentorId/progress/';

  /// Risks overview
  static const String dashboardRisks = '/dashboard/risks/';

  /// Mentees overview
  static const String dashboardMentees = '/dashboard/mentees/';

  /// Performance trends
  static const String dashboardTrends = '/dashboard/trends/';

  /// Session analytics
  static const String dashboardSessions = '/dashboard/sessions/';

  /// Admin analytics KPIs
  static const String dashboardAnalytics = '/dashboard/analytics/';

  /// CSV export
  static const String dashboardExport = '/dashboard/export/';

  /// Individual mentor stats
  static String dashboardMentorStats(String mentorId) =>
      '/dashboard/mentors/$mentorId/stats/';

  // ============================================
  // CORE / PUBLIC ENDPOINTS
  // ============================================

  /// Health check (public)
  /// GET
  static const String health = '/health/';

  /// Version check
  /// POST: { "current_version": "1.0.0" }
  static const String versionCheck = '/version/check/';

  /// Quote of the day
  /// GET (auth)
  static const String quoteOfDay = '/quote/today/';
  static const String weeklyGuides = '/weekly-guides/';
  static String weeklyGuidePdf(String id) => '$weeklyGuides$id/pdf/';

  /// Admin daily quotes
  static const String adminQuotes = '/quote/admin/';

  static String adminQuoteDetail(String quoteId) => '/quote/admin/$quoteId/';
}
