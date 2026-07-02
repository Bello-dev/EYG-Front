import 'dart:convert';
import 'dart:io';

import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

/// Hosts that require TLS public-key pinning when a pin is configured.
const pinnedApiHosts = <String>{'backend.educateyounggirls.org'};

String? get _configuredPin {
  const pin = String.fromEnvironment('API_TLS_PIN_SHA256');
  return pin.isEmpty ? null : pin;
}

void configureTlsPinningForDio(dynamic httpClientAdapter) {
  if (kIsWeb || httpClientAdapter is! IOHttpClientAdapter) {
    return;
  }

  final expectedPin = _configuredPin;
  if (expectedPin == null) {
    return;
  }

  httpClientAdapter.createHttpClient = () {
    final client = HttpClient()
      ..badCertificateCallback = (cert, host, port) {
        final normalizedHost = host.toLowerCase();
        if (!pinnedApiHosts.contains(normalizedHost)) {
          return false;
        }

        final fingerprint = base64.encode(cert.der);
        return fingerprint == expectedPin;
      };
    return client;
  };
}
