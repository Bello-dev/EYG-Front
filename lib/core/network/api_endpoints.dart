/// API Endpoints for MentorHer Django Backend (Sprint 1)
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

  /// Get progress for a specific module.
  /// GET /training/courses/{courseId}/modules/{moduleId}/progress/
  static String moduleProgress(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/progress/';

  /// Update progress for a specific module.
  /// POST /training/courses/{courseId}/modules/{moduleId}/progress/update/
  static String updateModuleProgress(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/progress/update/';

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

  /// Secure module asset access
  /// GET /training/courses/{courseId}/modules/{moduleId}/access/
  static String moduleAccess(String courseId, String moduleId) =>
      '/training/courses/$courseId/modules/$moduleId/access/';

  // ============================================
  // REPORTING ENDPOINTS (/api/reports/)
  // ============================================

  /// My reports
  /// GET (auth, MENTOR+)
  static const String myReports = '/reports/mine/';

  /// Submit weekly report
  /// POST (auth, MENTOR+)
  static const String submitReport = '/reports/submit/';

  /// Submit proxy report (SECTOR_CHIEF+)
  /// POST
  static const String submitProxyReport = '/reports/submit-proxy/';

  /// Pending risk flags (SECTOR_CHIEF+)
  /// GET
  static const String pendingRisks = '/reports/risks/pending/';

  /// Resolve a risk flag (SECTOR_CHIEF+)
  /// POST /reports/risks/{riskId}/resolve/
  static String resolveRisk(String riskId) => '/reports/risks/$riskId/resolve/';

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

  /// Admin daily quotes
  static const String adminQuotes = '/quote/admin/';

  static String adminQuoteDetail(String quoteId) => '/quote/admin/$quoteId/';
}
