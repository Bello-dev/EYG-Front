import 'package:flutter/services.dart';

/// Dark icons over light app content. The platform owns bar transparency.
const SystemUiOverlayStyle systemBarsOnLight = SystemUiOverlayStyle(
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarContrastEnforced: false,
);

/// Light navigation icons when the app fills the bottom inset with a dark bar.
const SystemUiOverlayStyle systemBarsOnDarkNav = SystemUiOverlayStyle(
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarContrastEnforced: false,
);

/// Light icons over a dark background in the dark Material theme.
const SystemUiOverlayStyle systemBarsOnDark = SystemUiOverlayStyle(
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarContrastEnforced: false,
);

Future<void> enableAppEdgeToEdge() =>
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
