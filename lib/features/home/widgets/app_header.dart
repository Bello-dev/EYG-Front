import 'package:flutter/material.dart';

/// App Header Widget
///
/// Displays the MentorHer logo and user avatar
class AppHeader extends StatelessWidget {
  final String userInitial;
  final VoidCallback? onAvatarTap;

  const AppHeader({super.key, required this.userInitial, this.onAvatarTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // MentorHer Logo
          Row(
            children: [
              Icon(
                Icons.favorite_border,
                color: const Color(0xFF2CB5EA),
                size: 28,
              ),
              const SizedBox(width: 8),
              RichText(
                text: const TextSpan(
                  children: [
                    TextSpan(
                      text: 'Mentor',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    TextSpan(
                      text: 'Her',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2CB5EA),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // User Avatar
          GestureDetector(
            onTap: onAvatarTap,
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFF2CB5EA),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                userInitial.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
