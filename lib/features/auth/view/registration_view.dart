import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:intl_phone_field/intl_phone_field.dart';

/// Registration View
///
/// Allows users to enter their phone number for registration.
class RegistrationView extends StatefulWidget {
  const RegistrationView({Key? key}) : super(key: key);

  @override
  State<RegistrationView> createState() => _RegistrationViewState();
}

class _RegistrationViewState extends State<RegistrationView> {
  final TextEditingController _phoneController = TextEditingController();
  String? _selectedCountryCode = '+1';
  bool _isValidNumber = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(tr('registration.title')),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Text(
              tr('registration.subtitle'),
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 24),

            // Phone Number Input
            Row(
              children: [
                // Country Code Dropdown
                DropdownButton<String>(
                  value: _selectedCountryCode,
                  items: ['+1', '+44', '+33', '+91', '+61', '+81', '+49', '+86']
                      .map(
                        (code) =>
                            DropdownMenuItem(value: code, child: Text(code)),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCountryCode = value;
                    });
                  },
                ),

                const SizedBox(width: 8),

                // Phone Number Field
                Expanded(
                  child: IntlPhoneField(
                    controller: _phoneController,
                    initialCountryCode: 'US',
                    decoration: InputDecoration(
                      labelText: tr('registration.phone_hint'),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (phone) {
                      setState(() {
                        _isValidNumber = phone.completeNumber.isNotEmpty;
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Info Text
            Text(
              tr('registration.info'),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
            ),

            const Spacer(),

            // Progress Indicator
            Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.circle, size: 8, color: Colors.blue),
                  SizedBox(width: 4),
                  Icon(Icons.circle, size: 8, color: Colors.grey),
                  SizedBox(width: 4),
                  Icon(Icons.circle, size: 8, color: Colors.grey),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Send Verification Code Button
            ElevatedButton(
              onPressed: _isValidNumber
                  ? () {
                      // TODO: Handle sending verification code
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(tr('registration.send_code')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }
}
