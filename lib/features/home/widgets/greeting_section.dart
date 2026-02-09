import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

/// Greeting Section Widget
///
/// Displays a personalized, time-based greeting
class GreetingSection extends StatelessWidget {
  final String userName;

  const GreetingSection({super.key, required this.userName});

  /// Get time-based greeting
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return tr('home.greeting_morning');
    } else if (hour < 17) {
      return tr('home.greeting_afternoon');
    } else {
      return tr('home.greeting_evening');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_getGreeting()}, $userName',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr('home.greeting_subtitle'),
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: Colors.blueGrey),
          ),
        ],
      ),
    );
  }
}
