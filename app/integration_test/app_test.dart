import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:twofold/app/app_controller.dart';
import 'package:twofold/core/crypto/twofold_crypto.dart';
import 'package:twofold/data/models.dart';
import 'package:twofold/data/vault_store.dart';
import 'package:twofold/main.dart';
import 'package:twofold/services/reminders.dart';
import 'package:twofold/services/screen_guard.dart';
import 'package:twofold/sync/lan_sync.dart';

/// Avoids blocking on the OS notification permission popup during automated
/// simulator runs while still exercising the rest of the production stack.
class _SilentReminders extends ReminderScheduler {
  @override
  Future<void> requestPermission() async {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Dismisses the on-screen keyboard so buttons aren't covered on real phones.
  Future<void> hideKeyboard(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  Finder verticalScrollable() => find
      .byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical)
      .last;

  /// Scrolls [finder] into view (if off-screen behind a keyboard) before typing.
  Future<void> enterInto(
    WidgetTester tester,
    Finder finder,
    String text,
  ) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: verticalScrollable(),
      );
    } else {
      await tester.ensureVisible(finder);
    }
    await tester.pumpAndSettle();
    // Clear any prior text explicitly on real iOS/Android text input.
    final tfFinder = find.descendant(
      of: finder,
      matching: find.byType(TextField),
    );
    if (tfFinder.evaluate().length == 1) {
      tester.widget<TextField>(tfFinder).controller?.clear();
      await tester.pump();
    }
    await tester.enterText(finder, text);
    await tester.pump();
    // On iOS/Android integration tests, ensure obscured TextField controllers
    // reflect the entered text even when a SnackBar or previous focus existed.
    if (tfFinder.evaluate().length == 1) {
      final ctrl = tester.widget<TextField>(tfFinder).controller;
      if (ctrl != null && ctrl.text != text) {
        ctrl.text = text;
        await tester.pump();
      }
    }
  }

  /// Scrolls [finder] into view and taps it.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await hideKeyboard(tester);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: verticalScrollable(),
      );
    } else {
      await tester.ensureVisible(finder);
    }
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Scrolls [finder] well into the visible viewport (clear of bottom nav bars)
  /// and taps it.
  Future<void> scrollAndTap(
    WidgetTester tester,
    Finder finder, {
    double delta = 250,
  }) async {
    await hideKeyboard(tester);
    final scrollable = verticalScrollable();
    await tester.scrollUntilVisible(finder, delta, scrollable: scrollable);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    // Nudge slightly further if the widget sits right behind the bottom bar.
    final box = tester.getRect(finder);
    final viewHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    if (box.bottom > viewHeight - 96) {
      await tester.drag(scrollable, const Offset(0, -180));
      await tester.pumpAndSettle();
    }
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Waits for an asynchronous UI transition (for example off-isolate Argon2id
  /// key derivation) until [condition] holds or [timeout] expires.
  Future<void> waitUntil(
    WidgetTester tester,
    bool Function() condition, {
    Duration timeout = const Duration(seconds: 25),
    String? label,
  }) async {
    final deadline = DateTime.now().add(timeout);
    final seenSnackbars = <String>{};
    while (!condition()) {
      for (final e in find.byType(SnackBar).evaluate()) {
        final content = (e.widget as SnackBar).content;
        if (content is Text && content.data != null) {
          seenSnackbars.add(content.data!);
        }
      }
      if (DateTime.now().isAfter(deadline)) {
        final texts = find
            .byType(Text)
            .evaluate()
            .map((e) => (e.widget as Text).data)
            .whereType<String>()
            .toList();
        fail(
          'Timed out waiting for ${label ?? 'condition'}. '
          'Seen snackbars: $seenSnackbars. Visible texts: $texts',
        );
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  testWidgets(
    'full simulator E2E: onboarding, vault CRUD, renewal, trash, lock/unlock, settings, wipe',
    (tester) async {
      await ScreenGuard().enable();
      final crypto = await TwofoldCrypto.init();
      final support = await getApplicationSupportDirectory();
      final store = VaultStore(Directory(p.join(support.path, 'twofold_e2e')));
      await store.deleteAll();

      final controller = AppController(
        crypto: crypto,
        store: store,
        reminders: _SilentReminders(),
        enableLan: false,
      );
      await controller.init();

      await tester.pumpWidget(TwofoldApp(controller: controller));
      await tester.pumpAndSettle();

      // 1. Fresh install lands on Welcome screen.
      expect(find.text('Fold it away.'), findsOneWidget);
      await tapVisible(tester, find.text('Create a family vault'));
      await tester.pumpAndSettle();

      // 2. Onboarding with live strength meter & real off-isolate Argon2id.
      await enterInto(
        tester,
        find.widgetWithText(TextFormField, 'Your name'),
        'Ravi',
      );
      await enterInto(
        tester,
        find.widgetWithText(TextFormField, 'Vault name'),
        'E2E Family',
      );
      await enterInto(
        tester,
        find.widgetWithText(TextFormField, 'Master password'),
        'correct horse battery',
      );
      expect(find.text('Strong'), findsOneWidget);

      await hideKeyboard(tester);
      await enterInto(
        tester,
        find.widgetWithText(TextFormField, 'Repeat master password'),
        'correct horse battery',
      );
      await tapVisible(tester, find.text('Create vault'));
      await waitUntil(tester, () => controller.pendingRecoveryKey != null);

      // 3. Recovery kit verification.
      expect(find.text('Your recovery kit'), findsWidgets);
      final recoveryKey = controller.pendingRecoveryKey!;
      final lastGroup = recoveryKey.split('-').last;
      await enterInto(
        tester,
        find.widgetWithText(TextField, 'Type the last group of your key'),
        lastGroup,
      );
      await tapVisible(tester, find.text('I\'ve saved my recovery kit'));

      expect(find.text('E2E Family'), findsWidgets);
      expect(find.text('Your vault is empty'), findsOneWidget);

      // 4. Add a Login item using the libsodium CSPRNG password generator.
      await tester.tap(find.byTooltip('Add'));
      await tester.pumpAndSettle();
      await scrollAndTap(tester, find.text('Login / password'), delta: 200);

      await enterInto(
        tester,
        find.widgetWithText(TextFormField, 'Title'),
        'HDFC Netbanking',
      );
      await enterInto(
        tester,
        find.widgetWithText(TextFormField, 'Website or app'),
        'netbanking.hdfc.example',
      );
      await tapVisible(tester, find.byTooltip('Generate strong password'));

      await tester.tap(find.text('Save'));
      await waitUntil(tester, () => controller.vault!.items.length == 1);

      final generatedPassword =
          controller.vault!.items.single.fields['password']!;
      expect(generatedPassword.length, 20);

      // 5. Search excludes secret password, matches title; detail shows Open + Copy.
      await enterInto(
        tester,
        find.byType(CupertinoSearchTextField),
        generatedPassword,
      );
      await tester.pumpAndSettle();
      expect(find.text('Nothing matches.'), findsOneWidget);

      await enterInto(tester, find.byType(CupertinoSearchTextField), 'HDFC');
      await hideKeyboard(tester);
      expect(find.text('HDFC Netbanking'), findsOneWidget);

      await tester.tap(find.text('HDFC Netbanking'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Open'), findsOneWidget);
      expect(find.text('••••••••••'), findsOneWidget);

      // Exercises native Android 13+ sensitive clipboard MethodChannel / iOS clipboard.
      await tester.tap(find.text('••••••••••'));
      await tester.pumpAndSettle();

      // Navigate back to Vault tab and clear search.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(CupertinoIcons.xmark_circle_fill));
      await tester.pumpAndSettle();

      // 6. Add an upcoming health insurance policy and exercise Call + Mark renewed (+1 yr).
      final soon = DateTime.now().add(const Duration(days: 5));
      final soonStr = formatFieldDate(soon);
      final nextYearStr = formatFieldDate(addOneYear(soon));
      await controller.saveItem(
        controller.vault!
            .draft('health_insurance')
            .copyWith(
              title: 'Family Floater',
              fields: {
                'next_due': soonStr,
                'claim_helpline': '+91 1800 123 456',
              },
            ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Family Floater').first);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Call'), findsOneWidget);
      expect(find.text('Mark renewed (+1 yr)'), findsOneWidget);

      await tester.tap(find.text('Mark renewed (+1 yr)'));
      await waitUntil(
        tester,
        () =>
            controller.vault!.items
                .firstWhere((i) => i.title == 'Family Floater')
                .fields['next_due'] ==
            nextYearStr,
      );
      expect(find.text('Mark renewed (+1 yr)'), findsNothing);

      // 7. Trash item, verify in Settings → Trash, then restore it.
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move to trash'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move to trash').last);
      await waitUntil(tester, () => controller.vault!.trash.length == 1);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await scrollAndTap(tester, find.text('Trash'));
      expect(find.text('Family Floater'), findsOneWidget);

      await tester.tap(find.text('Family Floater'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await waitUntil(tester, () => controller.vault!.trash.isEmpty);
      expect(find.text('The trash is empty.'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // 8. Settings: Test recovery key self-test & copy sanitized diagnostics.
      await scrollAndTap(
        tester,
        find.text('Test my recovery key'),
        delta: -250,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Recovery key'),
        recoveryKey,
      );
      await hideKeyboard(tester);
      await tester.tap(find.text('Verify'));
      await tester.pumpAndSettle();
      expect(find.text('Your recovery key works.'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      await scrollAndTap(tester, find.text('Copy diagnostics'));
      expect(
        find.text('Copied sanitized diagnostics (no vault data or keys).'),
        findsOneWidget,
      );

      // 9. Family tab: open and close manual address sync dialog cleanly.
      await tester.tap(find.text('Family'));
      await tester.pumpAndSettle();
      await scrollAndTap(tester, find.text('Connect by address'));
      await tester.pumpAndSettle();
      expect(find.text('Sync by Wi-Fi address'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // 10. Lock → wrong password fails → master password unlocks → lock → recovery key unlocks.
      await tester.tap(find.text('Vault'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Lock'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back, Ravi'), findsOneWidget);

      await enterInto(
        tester,
        find.widgetWithText(TextFormField, 'Master password'),
        'wrong password!!',
      );
      await hideKeyboard(tester);
      await tester.tap(find.text('Unlock'));
      await waitUntil(
        tester,
        () => find.text('Wrong master password.').evaluate().isNotEmpty,
        label: 'wrong password snackbar',
      );

      await enterInto(
        tester,
        find.widgetWithText(TextFormField, 'Master password'),
        'correct horse battery',
      );
      await hideKeyboard(tester);
      await tester.tap(find.text('Unlock'));
      await waitUntil(
        tester,
        () => controller.stage == AppStage.open,
        label: 'master password unlock',
      );
      expect(find.text('E2E Family'), findsWidgets);

      await tester.tap(find.byTooltip('Lock'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Forgot password? Use recovery key'));
      await enterInto(
        tester,
        find.widgetWithText(TextField, 'Recovery key'),
        recoveryKey,
      );
      await hideKeyboard(tester);
      await tester.tap(find.text('Unlock'));
      await waitUntil(
        tester,
        () => controller.stage == AppStage.open,
        label: 'recovery key unlock',
      );
      expect(find.text('E2E Family'), findsWidgets);

      // 11. Wipe everything and return cleanly to Welcome screen.
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await scrollAndTap(
        tester,
        find.text('Remove Twofold from this phone'),
        delta: 300,
      );
      await tester.tap(find.text('Remove everything').last);
      await waitUntil(tester, () => controller.stage == AppStage.welcome);
      expect(find.text('Fold it away.'), findsOneWidget);

      controller.dispose();
      await store.deleteAll();
    },
  );

  testWidgets(
    'on-device encrypted LAN socket sync works end-to-end on simulator',
    (tester) async {
      final crypto = await TwofoldCrypto.init();
      final support = await getApplicationSupportDirectory();
      final dirA = Directory(p.join(support.path, 'twofold_e2e_sync_a'));
      final dirB = Directory(p.join(support.path, 'twofold_e2e_sync_b'));
      final storeA = VaultStore(dirA);
      final storeB = VaultStore(dirB);
      await storeA.deleteAll();
      await storeB.deleteAll();

      final a = AppController(
        crypto: crypto,
        store: storeA,
        reminders: _SilentReminders(),
        enableLan: false,
      );
      final b = AppController(
        crypto: crypto,
        store: storeB,
        reminders: _SilentReminders(),
        enableLan: false,
      );
      await a.init();
      await b.init();
      await a.createVault(
        name: 'Ravi',
        vaultName: 'Sync Vault',
        password: 'correct horse battery',
      );
      await b.startJoining(name: 'Priya', password: 'second phone password');

      final doc = await a.addAttachment(
        Uint8List.fromList(List.generate(12000, (i) => i % 239)),
        'policy.pdf',
        'application/pdf',
      );
      await a.saveItem(
        a.vault!
            .draft('health_insurance')
            .copyWith(title: 'Synced Policy', attachments: [doc]),
      );

      final bCode = await b.myPairingCode();
      await a.addMember(bCode, Role.editor);

      // Run real OS loopback TCP sockets (discover: false avoids iOS local-network modal).
      final lanA = LanSync(
        crypto: crypto,
        store: storeA,
        identity: await crypto.identities.unlockWithPasswordAsync(
          a.identityRecord!.locked,
          'correct horse battery',
        ),
        memberId: a.memberId,
        vault: () => a.vault,
        onSynced: (_) {},
      );
      final lanB = LanSync(
        crypto: crypto,
        store: storeB,
        identity: await crypto.identities.unlockWithPasswordAsync(
          b.identityRecord!.locked,
          'second phone password',
        ),
        memberId: b.memberId,
        vault: () => b.vault,
        onSynced: (_) {},
      );
      try {
        await lanA.start(discover: false);
        await lanB.start(discover: false);
        await lanB.trust(a.memberId, a.identityRecord!.locked.publicKey);
        final result = await lanB.syncWith(
          InternetAddress.loopbackIPv4.address,
          lanA.port!,
          expectedPeer: a.memberId,
        );
        expect(result.filesReceived, 1);

        // Reopen B via password and confirm synced item & decrypted attachment.
        b.lock();
        await b.unlockWithPassword('second phone password');
        expect(b.stage, AppStage.open);
        expect(b.vault!.items.single.title, 'Synced Policy');
        expect(
          await b.readAttachment(b.vault!.items.single.attachments.single),
          List.generate(12000, (i) => i % 239),
        );
      } finally {
        await lanA.stop();
        await lanB.stop();
        a.dispose();
        b.dispose();
        await storeA.deleteAll();
        await storeB.deleteAll();
      }
    },
  );
}
