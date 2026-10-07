import 'package:flutter/services.dart';

/// Calls a number through Android's telephony service. Works in any
/// isolate the plugin is registered in, with or without an app screen,
/// as long as the phone permission was granted earlier. Returns false
/// where it can't place the call (no permission, not Android).
abstract final class MediwristCaller {
  static const _channel = MethodChannel('mediwrist/caller');

  static Future<bool> canCall() async {
    try {
      return await _channel.invokeMethod<bool>('canCall') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> placeCall(String number) async {
    try {
      return await _channel.invokeMethod<bool>('placeCall', {'number': number}) ?? false;
    } on MissingPluginException {
      return false;
    }
  }
}
