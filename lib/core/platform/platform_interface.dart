import 'package:flutter/services.dart';

const _channel = MethodChannel('com.papernest.pocketvault/flags');

Future<void> setSecureFlag(bool enabled) async {
  try {
    await _channel.invokeMethod('setSecureFlag', {'enabled': enabled});
  } catch (_) {}
}
