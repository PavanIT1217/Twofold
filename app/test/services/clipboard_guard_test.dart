import 'package:flutter_test/flutter_test.dart';
import 'package:twofold/services/clipboard_guard.dart';

void main() {
  test('clears clipboard only if it still holds the copied value', () async {
    String? clip;
    var lastSensitive = false;
    final guard = ClipboardGuard(
      clearAfter: const Duration(hours: 1),
      writer: (text, sensitive) async {
        clip = text;
        lastSensitive = sensitive;
      },
      reader: () async => clip,
    );

    await guard.copy('my-secret', sensitive: true);
    expect(clip, 'my-secret');
    expect(lastSensitive, isTrue);

    // If the user copied something else, clearing must not overwrite it.
    clip = 'something-else';
    await guard.clear();
    expect(clip, 'something-else');

    // If Twofold's value is still there, clearing wipes it.
    await guard.copy('another-secret', sensitive: true);
    await guard.clear();
    expect(clip, '');
  });

  test('clearIfExpired clears after background suspension', () async {
    var now = DateTime(2027, 1, 1, 12, 0, 0);
    String? clip;
    final guard = ClipboardGuard(
      clearAfter: const Duration(seconds: 30),
      clock: () => now,
      writer: (text, _) async => clip = text,
      reader: () async => clip,
    );

    await guard.copy('temp-pin', sensitive: true);
    now = now.add(const Duration(seconds: 20));
    await guard.clearIfExpired();
    expect(clip, 'temp-pin');

    now = now.add(const Duration(seconds: 15));
    await guard.clearIfExpired();
    expect(clip, '');
  });
}
