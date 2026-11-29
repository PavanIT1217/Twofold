// Walks through every main screen with a realistic family vault and prints
// `SHOT:<name>` when each one is ready, so scripts/screenshot_tour.sh can
// capture simulator screenshots (design reviews and App Store images).
//
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/screenshot_tour_test.dart -d <device>
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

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
import 'package:twofold/sync/pairing.dart';

class _SilentReminders extends ReminderScheduler {
  @override
  Future<void> requestPermission() async {}
}

/// Only these shots are taken when `--dart-define=ONLY=a,b` is given.
const _only = String.fromEnvironment('ONLY');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('screenshot tour', (tester) async {
    final only = _only.isEmpty ? null : _only.split(',').toSet();

    Future<void> settle([int ms = 400]) async {
      final end = DateTime.now().add(Duration(milliseconds: ms));
      while (DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 32));
        await Future<void>.delayed(const Duration(milliseconds: 16));
      }
    }

    Future<void> shot(String name) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(700);
      if (only != null && !only.contains(name)) return;
      // ignore: avoid_print
      print('SHOT:$name');
      await settle(2600);
    }

    Future<bool> tap(Finder f) async {
      if (f.evaluate().isEmpty) return false;
      await tester.ensureVisible(f.first);
      await settle(200);
      await tester.tap(f.first, warnIfMissed: false);
      await settle(600);
      return true;
    }

    Future<void> back() async {
      // Pop the innermost navigator that has somewhere to go back to (on
      // iPad the vault column has its own).
      final navs = find
          .byType(Navigator)
          .evaluate()
          .map((e) => (e as StatefulElement).state as NavigatorState)
          .where((n) => n.canPop())
          .toList();
      if (navs.isNotEmpty) await navs.last.maybePop();
      await settle(600);
    }

    Future<void> scroll(double dy) async {
      final scrollables = find.byType(Scrollable);
      if (scrollables.evaluate().isEmpty) return;
      await tester.drag(scrollables.first, Offset(0, -dy));
      await settle(500);
    }

    final crypto = await TwofoldCrypto.init();
    final support = await getApplicationSupportDirectory();
    final store = VaultStore(Directory(p.join(support.path, 'twofold_tour')));
    await store.deleteAll();
    final c = AppController(
      crypto: crypto,
      store: store,
      reminders: _SilentReminders(),
      enableLan: false,
    );
    await c.init();
    await tester.pumpWidget(TwofoldApp(controller: c));
    await settle(1200);

    await shot('01_welcome');
    await tap(find.text('Create a family vault'));
    await shot('02_create_vault');

    await c.createVault(
      name: 'Ravi',
      vaultName: 'Sharma Family',
      password: 'correct horse battery',
    );
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .popUntil((r) => r.isFirst);
    await settle(1200);
    await shot('03_recovery_kit');
    c.recoveryKitSaved();
    await settle(1200);
    await shot('04_vault_empty');

    final v = c.vault!;
    String d(int days) =>
        formatFieldDate(DateTime.now().add(Duration(days: days)));
    final seeds = [
      v
          .draft('read_first')
          .copyWith(
            title: 'Read this first',
            notes:
                'If something happens to us, call Anil uncle first. The property '
                'papers are in the SBI locker; the key is in the steel almirah.',
            pinned: true,
          ),
      v
          .draft('health_insurance')
          .copyWith(
            title: 'Star Health Family Floater',
            fields: {
              'insurer': 'Star Health',
              'policy_no': 'P/181/2024/00123',
              'insured': 'Ravi, Priya, Aarav',
              'next_due': d(5),
              'claim_helpline': '+91 1800 425 2255',
            },
            whatToDo:
                'Call the claim helpline before admission. The cashless card is '
                'in the documents below.',
          ),
      v
          .draft('life_insurance')
          .copyWith(
            title: 'LIC Jeevan Anand',
            fields: {
              'insurer': 'LIC',
              'policy_no': '874512369',
              'nominee': 'Priya',
              'next_due': d(22),
            },
          ),
      v
          .draft('vehicle_insurance')
          .copyWith(
            title: 'Creta car insurance',
            fields: {
              'insurer': 'ICICI Lombard',
              'vehicle': 'TS09 AB 1234',
              'expiry': d(40),
            },
          ),
      v
          .draft('bank_account')
          .copyWith(
            title: 'HDFC Savings',
            fields: {
              'bank': 'HDFC Bank',
              'account_no': '50100123456789',
              'ifsc': 'HDFC0001234',
              'nominee': 'Priya',
            },
          ),
      v
          .draft('locker')
          .copyWith(
            title: 'SBI Locker 214',
            fields: {
              'bank': 'SBI Jubilee Hills',
              'locker_no': '214',
              'key_at': 'Steel almirah, top shelf',
            },
          ),
      v
          .draft('property')
          .copyWith(
            title: 'Flat 4B, Green Meadows',
            fields: {
              'address': 'Flat 4B, Green Meadows, Hyderabad',
              'owners': 'Ravi, Priya',
            },
          ),
      v
          .draft('deposit')
          .copyWith(
            title: 'Axis Bank FD',
            fields: {
              'bank': 'Axis Bank',
              'amount': '5,00,000',
              'maturity': d(120),
            },
          ),
      v
          .draft('login')
          .copyWith(
            title: 'Gmail (family)',
            fields: {
              'website': 'mail.google.com',
              'username': 'sharma.family',
              'password': 'Tr0ub4dor&3-mango-river',
            },
          ),
      v
          .draft('contact')
          .copyWith(
            title: 'Anil uncle',
            fields: {
              'name': 'Anil Sharma',
              'role': 'Family lawyer',
              'phone': '+91 98480 12345',
            },
          ),
    ];
    for (final s in seeds) {
      await c.saveItem(s);
    }
    if (const bool.fromEnvironment('STORE')) {
      // A second family phone, so store shots show a real family. Any 32
      // bytes are a valid X25519 public key.
      final rnd = Random.secure();
      await c.addMember(
        PairingCode(
          memberId: 'store-priya',
          name: 'Priya',
          publicKey: Uint8List.fromList(
            List.generate(32, (_) => rnd.nextInt(256)),
          ),
        ),
        Role.editor,
      );
    }
    await settle(1200);
    await shot('05_vault');
    await scroll(520);
    await shot('06_vault_scrolled');
    await scroll(-2000);

    if (await tap(find.byTooltip('Add'))) {
      await shot('07_add_sheet');
      await back();
    }

    await tap(find.text('Star Health Family Floater'));
    await shot('08_item_detail');
    await scroll(500);
    await shot('09_item_detail_scrolled');
    await back();

    await tap(find.text('All items'));
    await tap(find.text('Gmail (family)'));
    await shot('10_login_detail');
    if (await tap(find.text('Edit'))) {
      await shot('11_item_edit');
      await back();
    }
    await back();
    await back();

    if (await tap(find.text('Insurance'))) {
      await shot('12_category');
      await back();
    }

    await tap(find.text('Family'));
    await shot('13_family');
    if (await tap(find.text('Add a family member'))) {
      await shot('13b_add_member');
      await back();
    }

    await tap(find.text('Settings'));
    await shot('14_settings');
    await scroll(700);
    await shot('15_settings_scrolled');
    await scroll(1400);
    await shot('16_settings_bottom');
    if (await tap(find.text('Trash'))) {
      await shot('17_trash');
      await back();
    }
    await scroll(-3000);
    if (await tap(find.text('Auto-lock'))) {
      await shot('18_auto_lock');
      await back();
    }

    await tap(find.text('Vault'));
    c.lock();
    await settle(1000);
    await shot('19_unlock');

    if (!const bool.fromEnvironment('KEEP')) {
      await c.deleteEverything();
      await settle(500);
    }
  });
}
