import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

String? whatsappNumber(String input) {
  if (!RegExp(r'^[+\d\s().-]+$').hasMatch(input)) return null;
  var digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('00')) {
    digits = digits.substring(2);
  } else if (!input.trimLeft().startsWith('+') &&
      RegExp(r'^6\d{8}$').hasMatch(digits)) {
    digits = '237$digits';
  }
  return RegExp(r'^[1-9]\d{7,14}$').hasMatch(digits) ? digits : null;
}

Uri? whatsappDraftUri(String phone, String message) {
  final number = whatsappNumber(phone);
  return number == null
      ? null
      : Uri.https('wa.me', '/$number', {'text': message});
}

Future<void> openWhatsAppDraft(
  BuildContext context, {
  required String phone,
  required String name,
  required String topic,
  String? week,
}) async {
  final message = context.tr(
    'whatsapp.$topic',
    namedArgs: {
      'name': name.trim().isEmpty
          ? context.tr('whatsapp.contact')
          : name.trim(),
      'week': ?week,
    },
  );
  final uri = whatsappDraftUri(phone, message);
  try {
    if (uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return;
    }
  } on Exception {
    // The same guidance applies when WhatsApp cannot be opened.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.tr('whatsapp.open_failed'))));
  }
}
