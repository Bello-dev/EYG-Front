import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/constants/app_constants.dart';

/// General Helper Functions
///
/// Utility functions used throughout the app.
abstract class Helpers {
  // ============================================
  // DATE & TIME HELPERS
  // ============================================

  /// Format date to short format (e.g., "Jan 15")
  static String formatDateShort(DateTime date) =>
      DateFormat(AppConstants.dateFormatShort).format(date);

  /// Format date to medium format (e.g., "Jan 15, 2024")
  static String formatDateMedium(DateTime date) =>
      DateFormat(AppConstants.dateFormatMedium).format(date);

  /// Format date to long format (e.g., "January 15, 2024")
  static String formatDateLong(DateTime date) =>
      DateFormat(AppConstants.dateFormatLong).format(date);

  /// Format time (e.g., "2:30 PM")
  static String formatTime(DateTime time) =>
      DateFormat(AppConstants.timeFormat).format(time);

  /// Format date and time
  static String formatDateTime(DateTime dateTime) =>
      DateFormat(AppConstants.dateTimeFormat).format(dateTime);

  /// Get relative time string (e.g., "2 hours ago", "Yesterday")
  static String getRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      final minutes = difference.inMinutes;
      return '$minutes ${minutes == 1 ? 'minute' : 'minutes'} ago';
    } else if (difference.inHours < 24) {
      final hours = difference.inHours;
      return '$hours ${hours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inDays < 7) {
      final days = difference.inDays;
      if (days == 1) return 'Yesterday';
      return '$days days ago';
    } else {
      return formatDateMedium(dateTime);
    }
  }

  // ============================================
  // STRING HELPERS
  // ============================================

  /// Capitalize first letter
  static String capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  /// Capitalize each word
  static String capitalizeWords(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map(capitalize).join(' ');
  }

  /// Truncate text with ellipsis
  static String truncate(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }

  /// Get initials from name (e.g., "John Doe" -> "JD")
  static String getInitials(String name, {int maxInitials = 2}) {
    if (name.isEmpty) return '';
    final words = name.trim().split(' ');
    final initials = words
        .take(maxInitials)
        .map((word) => word.isNotEmpty ? word[0].toUpperCase() : '')
        .join();
    return initials;
  }

  // ============================================
  // UI HELPERS
  // ============================================

  /// Show snackbar
  static void showSnackBar(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        action: action,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Show success snackbar
  static void showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Show error snackbar
  static void showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Hide keyboard
  static void hideKeyboard(BuildContext context) {
    FocusScope.of(context).unfocus();
  }

  // ============================================
  // NUMBER HELPERS
  // ============================================

  /// Format number with commas (e.g., 1000 -> "1,000")
  static String formatNumber(int number) =>
      NumberFormat('#,##0').format(number);

  /// Format currency
  static String formatCurrency(double amount, {String symbol = r'$'}) =>
      '$symbol${NumberFormat('#,##0.00').format(amount)}';

  /// Format percentage
  static String formatPercentage(double value, {int decimals = 0}) =>
      '${value.toStringAsFixed(decimals)}%';

  // ============================================
  // VALIDATION HELPERS
  // ============================================

  /// Check if string is a valid email
  static bool isValidEmail(String email) => RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  ).hasMatch(email);

  /// Check if string is a valid URL
  static bool isValidUrl(String url) =>
      Uri.tryParse(url)?.hasAbsolutePath ?? false;
}
