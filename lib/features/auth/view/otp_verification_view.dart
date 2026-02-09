import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:mentor_her/core/routes/app_routes.dart';

/// OTP Verification View
///
/// Allows users to verify their phone number using a 4-digit code.
class OTPVerificationView extends StatefulWidget {
  const OTPVerificationView({super.key});

  @override
  State<OTPVerificationView> createState() => _OTPVerificationViewState();
}

class _OTPVerificationViewState extends State<OTPVerificationView> {
  // Using list of controllers for individual boxes or a single controller with focus nodes
  // For simplicity and matching the cursor style, let's use a single controller but custom UI
  final TextEditingController _otpController = TextEditingController();
  int _resendTimer = 24;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
  }

  void _startResendTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && _resendTimer > 0) {
        setState(() {
          _resendTimer--;
        });
        _startResendTimer();
      }
    });
  }

  void _onKeyTap(String value) {
    if (_otpController.text.length < 4) {
      setState(() {
        _otpController.text = _otpController.text + value;
      });
    }
  }

  void _onBackspace() {
    if (_otpController.text.isNotEmpty) {
      setState(() {
        _otpController.text = _otpController.text.substring(
          0,
          _otpController.text.length - 1,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Progress dots placeholder
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 24,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2CB5EA),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ],
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    // Title
                    Text(
                      tr('otp_verification.title'),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                    ),
                    const SizedBox(height: 12),
                    // Subtitle
                    RichText(
                      text: TextSpan(
                        text: tr('otp_verification.subtitle_prefix'),
                        style: Theme.of(
                          context,
                        ).textTheme.bodyLarge?.copyWith(color: Colors.blueGrey),
                        children: [
                          TextSpan(
                            text: "+1 555-0123.",
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 40),

                    // OTP Input Fields (Read-only visual representation of controller)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(4, (index) {
                        bool active = index == _otpController.text.length;
                        bool filled = index < _otpController.text.length;
                        String char = filled ? _otpController.text[index] : "";

                        return Container(
                          width: 60,
                          height: 60,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: active || filled
                                  ? const Color(0xFF2CB5EA)
                                  : Colors.grey.shade300,
                              width: active ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            color: filled ? Colors.white : Colors.white,
                          ),
                          child: Text(
                            char,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 32),

                    // Resend Timer
                    Center(
                      child: RichText(
                        text: TextSpan(
                          text: tr('otp_verification.resend_prefix'),
                          style: TextStyle(color: Colors.blueGrey),
                          children: [
                            TextSpan(
                              text: _resendTimer > 0
                                  ? tr(
                                      'otp_verification.resend_timer',
                                      namedArgs: {
                                        'seconds': _resendTimer.toString(),
                                      },
                                    )
                                  : tr('otp_verification.resend'),
                              style: const TextStyle(
                                color: Color(0xFF2CB5EA),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Numeric Keyboard
            Container(
              color: Colors.white, // Or transparent
              child: Column(
                children: [
                  for (var row in [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                  ])
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: row.map((key) {
                        return Expanded(
                          child: InkWell(
                            onTap: () => _onKeyTap(key),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Text(
                                key,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  // Last row with 0 and backspace
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      const Expanded(
                        child: SizedBox(), // Empty space
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () => _onKeyTap('0'),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Text(
                              '0',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: _onBackspace,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Icon(Icons.backspace_outlined),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Verify Button
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 16,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _otpController.text.length == 4
                            ? () {
                                Navigator.pushNamed(context, AppRoutes.profile);
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2CB5EA),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          elevation: 0,
                        ),
                        child: Text(tr('otp_verification.verify')),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }
}
