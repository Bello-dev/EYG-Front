import 'package:flutter/services.dart';

/// Transparent system bars. Flutter insets keep text out of the status
/// and gesture areas, which is what Play asks for on Android 15.
const SystemUiOverlayStyle systemBarsOnLight = SystemUiOverlayStyle(
  statusBarColor: Color(0x00000000),
  systemNavigationBarColor: Color(0x00000000),
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarContrastEnforced: false,
);

/// Same transparent bars, with light icons, when a dark bar fills the bottom inset.
const SystemUiOverlayStyle systemBarsOnDarkNav = SystemUiOverlayStyle(
  statusBarColor: Color(0x00000000),
  systemNavigationBarColor: Color(0x00000000),
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarContrastEnforced: false,
);

Future<void> enableAppEdgeToEdge() {
  return SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
}
