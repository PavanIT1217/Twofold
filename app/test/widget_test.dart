import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twofold/app/app_controller.dart';
import 'package:twofold/core/crypto/twofold_crypto.dart';
import 'package:twofold/data/vault_store.dart';
import 'package:twofold/main.dart';
import 'package:twofold/services/reminders.dart';

class _NoReminders extends ReminderScheduler {
  @override
  Future<void> reschedule(Iterable items) async {}

  @override
  Future<void> requestPermission() async {}

  @override
  Future<bool> checkLaunchedFromNotification() async => false;
}

void main() {
  late TwofoldCrypto crypto;
  late Directory tmp;
  var n = 0;

  setUpAll(() async => crypto = await TwofoldCrypto.init());
  setUp(() async => tmp = await Directory.systemTemp.createTemp('twofold'));
  tearDown(() async => tmp.delete(recursive: true));

  AppController makeController() => AppController(
    crypto: crypto,
    store: VaultStore(Directory('${tmp.path}/phone_${n++}')),
    reminders: _NoReminders(),
    enableLan: false,
  );

  /// Pumps both FakeAsync timers/microtasks and real `dart:io` filesystem hops
  /// until [until] becomes true (or [maxRounds] elapse), then settles animations.
  Future<void> pumpRealAsync(
    WidgetTester tester, {
    bool Function()? until,
    int maxRounds = 40,
  }) async {
    for (var i = 0; i < maxRounds; i++) {
      await tester.pump(const Duration(milliseconds: 25));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      if (until != null && until()) break;
    }
    await tester.pumpAndSettle();
  }

  testWidgets('a fresh install shows the welcome screen', (tester) async {
    final controller = makeController();
    await tester.runAsync(controller.init);
    await tester.pumpWidget(TwofoldApp(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Fold it away.'), findsOneWidget);
    expect(find.text('Create a family vault'), findsOneWidget);
    expect(find.text('Join my family\'s vault'), findsOneWidget);
  });

  testWidgets('onboarding shows strength meter and verifies recovery kit', (
    tester,
  ) async {
    final controller = makeController();
    await tester.runAsync(controller.init);
    await tester.pumpWidget(TwofoldApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Create a family vault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create a family vault'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Your name'),
      'Ravi',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Vault name'),
      'Our Family',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Master password'),
      'correct horse battery',
    );
    await tester.pump();
    expect(find.text('Strong'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Repeat master password'),
      'correct horse battery',
    );

    await tester.runAsync(() async {
      await controller.createVault(
        name: 'Ravi',
        vaultName: 'Our Family',
        password: 'correct horse battery',
      );
    });
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .popUntil((r) => r.isFirst);
    await tester.pumpAndSettle();

    expect(find.text('Your recovery kit'), findsWidgets);
    final saveButton = find.widgetWithText(
      FilledButton,
      'I\'ve saved my recovery kit',
    );
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);

    final lastGroup = controller.pendingRecoveryKey!.split('-').last;
    await tester.scrollUntilVisible(
      find.widgetWithText(TextField, 'Type the last group of your key'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Type the last group of your key'),
      lastGroup,
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);

    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Our Family'), findsWidgets);
    expect(find.text('Your vault is empty'), findsOneWidget);
  });

  testWidgets(
    'add login with generated password, search excludes secret, and detail shows Open action',
    (tester) async {
      final controller = makeController();
      await tester.runAsync(() async {
        await controller.init();
        await controller.createVault(
          name: 'Ravi',
          vaultName: 'Family Vault',
          password: 'correct horse battery',
        );
        controller.recoveryKitSaved();
      });

      await tester.pumpWidget(TwofoldApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Add'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Login / password'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Login / password'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'HDFC Netbanking',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Website or app'),
        'netbanking.hdfc.example',
      );
      await tester.ensureVisible(find.byTooltip('Generate strong password'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Generate strong password'));
      await tester.pump();

      await tester.tap(find.text('Save'));
      await pumpRealAsync(tester);

      final saved = controller.vault!.items.single;
      final generatedPassword = saved.fields['password']!;
      expect(generatedPassword.length, 20);

      // Search finds the title, but never matches the secret password.
      await tester.enterText(
        find.byType(CupertinoSearchTextField),
        generatedPassword,
      );
      await tester.pumpAndSettle();
      expect(find.text('Nothing matches.'), findsOneWidget);

      await tester.enterText(find.byType(CupertinoSearchTextField), 'HDFC');
      await tester.pumpAndSettle();
      expect(find.text('HDFC Netbanking'), findsOneWidget);

      await tester.tap(find.text('HDFC Netbanking'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Open'), findsOneWidget);
      expect(find.text('••••••••••'), findsOneWidget);
    },
  );

  testWidgets(
    'upcoming renewal shows Mark renewed (+1 yr) chip and bumps date',
    (tester) async {
      final controller = makeController();
      final soon = DateTime.now().add(const Duration(days: 5));
      final soonStr = formatFieldDate(soon);
      final nextYearStr = formatFieldDate(addOneYear(soon));

      await tester.runAsync(() async {
        await controller.init();
        await controller.createVault(
          name: 'Ravi',
          vaultName: 'Family Vault',
          password: 'correct horse battery',
        );
        controller.recoveryKitSaved();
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
      });

      await tester.pumpWidget(TwofoldApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Family Floater').first);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Call'), findsOneWidget);
      expect(find.text('Mark renewed (+1 yr)'), findsOneWidget);

      await tester.tap(find.text('Mark renewed (+1 yr)'));
      await pumpRealAsync(tester);

      expect(controller.vault!.items.single.fields['next_due'], nextYearStr);
      expect(find.text('Mark renewed (+1 yr)'), findsNothing);
    },
  );

  testWidgets(
    'lock, recovery-key unlock, Settings self-test, and Family manual sync UI',
    (tester) async {
      final controller = makeController();
      late String recoveryKey;
      await tester.runAsync(() async {
        await controller.init();
        await controller.createVault(
          name: 'Ravi',
          vaultName: 'Family Vault',
          password: 'correct horse battery',
        );
        recoveryKey = controller.pendingRecoveryKey!;
        controller.recoveryKitSaved();
      });

      await tester.pumpWidget(TwofoldApp(controller: controller));
      await tester.pumpAndSettle();

      // Lock from the top bar and unlock using the recovery key.
      await tester.tap(find.byTooltip('Lock'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back, Ravi'), findsOneWidget);

      await tester.tap(find.text('Forgot password? Use recovery key'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Recovery key'),
        recoveryKey,
      );
      await tester.tap(find.text('Unlock'));
      await pumpRealAsync(
        tester,
        until: () => controller.stage == AppStage.open,
      );
      expect(find.text('Family Vault'), findsWidgets);

      // Family tab exposes manual Wi-Fi sync fallback.
      await tester.tap(find.text('Family'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Connect by address'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Connect by address'), findsOneWidget);

      // Settings tab exposes recovery key self-test, About links, and diagnostics.
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test my recovery key'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Recovery key'),
        recoveryKey,
      );
      await tester.tap(find.text('Verify'));
      await tester.pumpAndSettle();
      expect(find.text('Your recovery key works.'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Copy diagnostics'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Privacy policy'), findsOneWidget);
      expect(find.text('Support & FAQ'), findsOneWidget);
      expect(find.text('Copy diagnostics'), findsOneWidget);
    },
  );
}
