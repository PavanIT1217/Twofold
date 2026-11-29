import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/models.dart';
import '../data/readiness.dart';
import 'reminders.dart';

/// Feeds the iOS Home Screen and Lock Screen widgets, the Control Center
/// button and the Siri shortcut.
///
/// Widgets can be seen without unlocking, so they only ever get dates and
/// counts: never titles, names or any other detail from the vault.
class HomeWidgets {
  const HomeWidgets();

  static const _channel = MethodChannel('twofold/widgets');

  bool get _supported => !kIsWeb && Platform.isIOS;

  /// Publishes upcoming due dates (next 45 days) and readiness counts.
  Future<void> update(Iterable<VaultItem> items) async {
    if (!_supported) return;
    final now = DateTime.now();
    final readiness = readinessOf(items);
    try {
      await _channel.invokeMethod<void>('update', {
        'dues': [
          for (final u in upcomingDates(items, now)) formatFieldDate(u.date),
        ],
        'ready': readiness.done.length,
        'readyTotal': readiness.total,
      });
    } on Object {
      // Widgets are a nicety; never let them break the app.
    }
  }

  /// Removes everything the widgets show (e.g. when Twofold is removed).
  Future<void> clear() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('clear');
    } on Object {
      // Ignore.
    }
  }

  /// What a widget, control or shortcut asked the app to show, once.
  Future<String?> takeLaunchAction() async {
    if (!_supported) return null;
    try {
      return await _channel.invokeMethod<String>('takeLaunchAction');
    } on Object {
      return null;
    }
  }
}
