import 'dart:io' show Platform;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;

// ─── Change this ONE line when testing on a physical device ───────────────────
// Run `ifconfig | grep "inet " | grep -v 127` on your Mac to find your LAN IP.
const String _devMachineLanIp = '10.199.139.167';
// ─────────────────────────────────────────────────────────────────────────────

// Production URLs (Render deployment)
const String _prodApiUrl = 'https://chat-app-backend-7ycl.onrender.com/api/v1';
const String _prodSocketUrl = 'https://chat-app-backend-7ycl.onrender.com';

late String appBaseUrl;
late String appSocketUrl;

/// Call once in main() before runApp().
/// Resolution priority:
///   1. --dart-define=API_BASE_URL / SOCKET_URL  (always wins)
///   2. Release build                             → Render URLs
///   3. Android emulator                          → 10.0.2.2:5000
///   4. iOS simulator                             → localhost:5000
///   5. Physical device (any OS)                  → _devMachineLanIp:5000
Future<void> initAppConfig() async {
  // 1. Build-time overrides
  const injectedApi = String.fromEnvironment('API_BASE_URL');
  const injectedSocket = String.fromEnvironment('SOCKET_URL');

  if (injectedApi.isNotEmpty && injectedSocket.isNotEmpty) {
    appBaseUrl = injectedApi;
    appSocketUrl = injectedSocket;
    return;
  }

  // 2. Release → production
  if (kReleaseMode) {
    appBaseUrl = _prodApiUrl;
    appSocketUrl = _prodSocketUrl;
    return;
  }

  // 3-5. Debug: detect device type
  final host = await _resolveDebugHost();
  appBaseUrl = 'http://$host:5000/api/v1';
  appSocketUrl = 'http://$host:5000';
}

Future<String> _resolveDebugHost() async {
  final info = DeviceInfoPlugin();

  if (Platform.isAndroid) {
    final android = await info.androidInfo;
    // isPhysicalDevice is false for AVD emulators
    if (!android.isPhysicalDevice) return '10.0.2.2';
    return _devMachineLanIp;
  }

  if (Platform.isIOS) {
    final ios = await info.iosInfo;
    // isPhysicalDevice is false for iOS Simulator
    if (!ios.isPhysicalDevice) return 'localhost';
    return _devMachineLanIp;
  }

  // macOS / desktop
  return 'localhost';
}
