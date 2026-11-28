import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Copies text and clears the clipboard again after [clearAfter], so a copied
/// password doesn't linger.
///
/// On Android 13+, sensitive copies are marked with `EXTRA_IS_SENSITIVE` so
/// keyboards and clipboard popups don't preview or retain the plaintext.
class ClipboardGuard {
  ClipboardGuard({
    this.clearAfter = const Duration(seconds: 30),
    DateTime Function()? clock,
    Future<void> Function(String text, bool sensitive)? writer,
    Future<String?> Function()? reader,
  }) : _clock = clock ?? DateTime.now,
       _writer = writer ?? _defaultWrite,
       _reader = reader ?? _defaultRead;

  static const _channel = MethodChannel('com.webappslab.twofold/clipboard');

  final Duration clearAfter;
  final DateTime Function() _clock;
  final Future<void> Function(String text, bool sensitive) _writer;
  final Future<String?> Function() _reader;

  Timer? _timer;
  String? _lastCopied;
  DateTime? _clearAt;

  Future<void> copy(String text, {bool sensitive = false}) async {
    await _writer(text, sensitive);
    _lastCopied = text;
    _clearAt = _clock().add(clearAfter);
    _timer?.cancel();
    _timer = Timer(clearAfter, () => clear());
  }

  /// Clears the clipboard if [clearAfter] elapsed while the app was suspended
  /// in the background (for example on iOS where Dart timers pause).
  Future<void> clearIfExpired() async {
    final clearAt = _clearAt;
    if (clearAt != null && !_clock().isBefore(clearAt)) {
      await clear();
    }
  }

  /// Clears the clipboard. Unless [force] is true, only clears if the
  /// clipboard still holds what Twofold copied so we never clobber something
  /// else the user copied afterwards.
  Future<void> clear({bool force = false}) async {
    _timer?.cancel();
    _timer = null;
    final copied = _lastCopied;
    _lastCopied = null;
    _clearAt = null;
    if (copied == null && !force) return;
    if (!force && copied != null) {
      try {
        final current = await _reader();
        if (current != null && current != copied) return;
      } on Object {
        // Proceed with clearing if reading isn't available.
      }
    }
    try {
      await _writer('', false);
    } on Object {
      // Platform clipboard unavailable (for example in headless tests).
    }
  }

  static Future<void> _defaultWrite(String text, bool sensitive) async {
    if (sensitive && Platform.isAndroid) {
      try {
        await _channel.invokeMethod<void>('copySensitive', {'text': text});
        return;
      } on Object {
        // Fall through to Flutter's standard clipboard API.
      }
    }
    await Clipboard.setData(ClipboardData(text: text));
  }

  static Future<String?> _defaultRead() async =>
      (await Clipboard.getData(Clipboard.kTextPlain))?.text;
}
