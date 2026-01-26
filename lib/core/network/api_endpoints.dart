/// API Endpoints for Django Backend
///
/// Centralized endpoint constants for the Django REST Framework API.
abstract class ApiEndpoints {
  // ============================================
  // BASE URL
  // ============================================

  /// Base URL for development (change in production)
  static const String baseUrl = 'http://localhost:8000/api';

  /// Base URL for production
  static const String productionBaseUrl = 'https://api.mentorher.com/api';

  // ============================================
  // AUTH ENDPOINTS
  // ============================================

  /// Send OTP to phone number
  /// POST: { "phone": "+1234567890" }
  static const String sendOtp = '/auth/send-otp/';

  /// Verify OTP code
  /// POST: { "phone": "+1234567890", "otp": "123456" }
  static const String verifyOtp = '/auth/verify-otp/';

  /// Refresh JWT token
  /// POST: { "refresh": "refresh_token" }
  static const String refreshToken = '/auth/token/refresh/';

  /// Get current user profile
  /// GET (requires auth)
  static const String me = '/auth/me/';

  /// Update profile
  /// PATCH: { "display_name": "...", "bio": "..." }
  static const String updateProfile = '/auth/profile/';

  /// Complete profile setup
  /// POST: { "full_name": "...", "location": "...", "education_level": "..." }
  static const String completeProfile = '/auth/complete-profile/';

  // ============================================
  // MENTORS ENDPOINTS
  // ============================================

  /// List all mentors (with pagination & filters)
  /// GET: ?page=1&expertise=leadership&available=true
  static const String mentors = '/mentors/';

  /// Get mentor detail
  /// GET: /mentors/{id}/
  static String mentorDetail(String id) => '/mentors/$id/';

  /// Get mentor reviews
  /// GET: /mentors/{id}/reviews/
  static String mentorReviews(String id) => '/mentors/$id/reviews/';

  // ============================================
  // SESSIONS ENDPOINTS
  // ============================================

  /// List user's sessions
  /// GET: ?status=upcoming&page=1
  static const String sessions = '/sessions/';

  /// Book a new session
  /// POST: { "mentor_id": "...", "scheduled_at": "...", "title": "..." }
  static const String bookSession = '/sessions/book/';

  /// Get session detail
  /// GET: /sessions/{id}/
  static String sessionDetail(String id) => '/sessions/$id/';

  /// Cancel a session
  /// POST: /sessions/{id}/cancel/
  static String cancelSession(String id) => '/sessions/$id/cancel/';

  /// Rate a completed session
  /// POST: /sessions/{id}/rate/
  static String rateSession(String id) => '/sessions/$id/rate/';

  // ============================================
  // GOALS ENDPOINTS
  // ============================================

  /// List user's goals
  /// GET: ?status=active&category=academic
  static const String goals = '/goals/';

  /// Create a new goal
  /// POST: { "title": "...", "description": "...", "target_date": "..." }
  static const String createGoal = '/goals/';

  /// Get goal detail
  /// GET: /goals/{id}/
  static String goalDetail(String id) => '/goals/$id/';

  /// Update goal progress
  /// PATCH: /goals/{id}/
  static String updateGoal(String id) => '/goals/$id/';

  /// Delete goal
  /// DELETE: /goals/{id}/
  static String deleteGoal(String id) => '/goals/$id/';

  // ============================================
  // RESOURCES ENDPOINTS
  // ============================================

  /// List resources
  /// GET: ?type=article&category=leadership&page=1
  static const String resources = '/resources/';

  /// Get resource detail
  /// GET: /resources/{id}/
  static String resourceDetail(String id) => '/resources/$id/';

  // ============================================
  // CHAT ENDPOINTS
  // ============================================

  /// List conversations
  /// GET
  static const String conversations = '/chat/conversations/';

  /// Get conversation messages
  /// GET: /chat/conversations/{id}/messages/
  static String conversationMessages(String id) => '/chat/conversations/$id/messages/';

  /// Send message
  /// POST: /chat/conversations/{id}/messages/
  static String sendMessage(String id) => '/chat/conversations/$id/messages/';

  // ============================================
  // NOTIFICATIONS ENDPOINTS
  // ============================================

  /// List notifications
  /// GET: ?unread_only=true
  static const String notifications = '/notifications/';

  /// Mark notification as read
  /// POST: /notifications/{id}/read/
  static String markNotificationRead(String id) => '/notifications/$id/read/';

  /// Mark all notifications as read
  /// POST
  static const String markAllNotificationsRead = '/notifications/read-all/';

  // ============================================
  // TRAINING & CERTIFICATION ENDPOINTS
  // ============================================

  /// List training modules
  static const String trainingModules = '/training/modules/';

  /// Get module detail with lessons
  static String moduleDetail(String id) => '/training/modules/$id/';

  /// Submit quiz answers
  static String submitQuiz(String moduleId) => '/training/modules/$moduleId/quiz/submit/';

  /// Get user certifications
  static const String certifications = '/training/certifications/';
}
