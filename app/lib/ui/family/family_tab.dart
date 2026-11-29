import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';
import 'add_member_screen.dart';
import 'pairing_widgets.dart';

class FamilyTab extends StatelessWidget {
  const FamilyTab({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tf = context.tf;
    final vault = app.vault;
    if (vault == null) return const SizedBox.shrink();
    final isOwner = vault.myRole == Role.owner;
    final members = vault.roster.active.toList()
      ..sort((a, b) => a.addedAt.compareTo(b.addedAt));
    final nearby = {for (final p in app.nearby) p.memberId};
    final canAdd = isOwner && members.length < 6;
    final alone = members.length == 1;

    void addMember() => Navigator.push(
      context,
      appRoute<void>(const AddMemberScreen(), modal: true),
    );

    final syncSubtitle = [
      if (app.syncing)
        'Syncing now…'
      else if (app.lastSyncAt != null)
        'Synced ${timeAgo(app.lastSyncAt!)}'
      else
        'Not synced yet',
      if (nearby.isNotEmpty)
        '${nearby.length} ${nearby.length == 1 ? 'phone' : 'phones'} nearby',
    ].join(' · ');

    return TfPage(
      title: 'Family',
      isTabRoot: true,
      bottomPadding: 110,
      onRefresh: alone || app.syncing ? null : app.syncNow,
      actions: [
        if (canAdd && !alone)
          TfNavButton(
            icon: CupertinoIcons.person_badge_plus_fill,
            label: 'Add a family member',
            prominent: true,
            onPressed: addMember,
          ),
      ],
      slivers: [
        SliverResponsive(
          sliver: SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: alone
                    ? _InviteCard(canAdd: canAdd, onAdd: addMember)
                    : _FoldCard(members: members, nearby: nearby),
              ),
              if (!alone)
                TfSection(
                  header: 'Home Wi-Fi sync',
                  footer:
                      'Phones sync directly with each other when they are on '
                      'the same Wi-Fi. Nothing goes through a server. Pull '
                      'down to sync now.',
                  children: [
                    TfRow(
                      leading: TfIconTile(
                        icon: CupertinoIcons.wifi,
                        color: nearby.isNotEmpty
                            ? TfTint.green(context)
                            : TfTint.gray(context),
                      ),
                      title: nearby.isNotEmpty
                          ? 'Family phone nearby'
                          : 'Waiting for family phones',
                      subtitle: syncSubtitle,
                      accessory: TfAccessory.none,
                      trailing: app.syncing
                          ? const CupertinoActivityIndicator()
                          : CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              minimumSize: const Size(0, 34),
                              color: tf.accentSoft,
                              borderRadius: BorderRadius.circular(999),
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                app.syncNow();
                              },
                              child: Text(
                                'Sync',
                                style: context.type.subhead.copyWith(
                                  color: tf.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                    ),
                    if (app.lastSyncError != null)
                      TfRow(
                        leading: TfIconTile(
                          icon: CupertinoIcons.exclamationmark_triangle_fill,
                          color: TfTint.orange(context),
                        ),
                        title: 'Last sync didn\'t finish',
                        subtitle: app.lastSyncError,
                        accessory: TfAccessory.none,
                      ),
                  ],
                ),
              TfSection(
                header: 'Members',
                footer: isOwner
                    ? 'Each phone is a member, so someone with two phones is '
                          'added twice. Up to six members.'
                    : 'Only owners can add or remove members.',
                children: [
                  for (final m in members)
                    TfRow(
                      leading: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          MemberAvatar(name: m.name, size: 36),
                          if (nearby.contains(m.id))
                            Positioned(
                              right: -1,
                              bottom: -1,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: tf.ok,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: tf.surface,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      title: m.name,
                      subtitle: m.id == app.memberId
                          ? 'This phone'
                          : nearby.contains(m.id)
                          ? 'Nearby on Wi-Fi'
                          : null,
                      value: m.role.label,
                      accessory: isOwner && m.id != app.memberId
                          ? TfAccessory.chevron
                          : TfAccessory.none,
                      onTap: isOwner && m.id != app.memberId
                          ? () => _manage(context, m)
                          : null,
                    ),
                  if (canAdd)
                    TfRow(
                      leading: Icon(
                        CupertinoIcons.plus_circle_fill,
                        size: 30,
                        color: TfTint.green(context),
                      ),
                      title: 'Add a family member',
                      tinted: true,
                      accessory: TfAccessory.none,
                      onTap: addMember,
                    ),
                ],
              ),
              TfSection(
                header: 'Trouble syncing?',
                footer:
                    'Some routers block phones from finding each other. You '
                    'can connect by typing the other phone\'s address instead.',
                children: [
                  TfRow(
                    leading: TfIconTile(
                      icon: CupertinoIcons.link,
                      color: TfTint.gray(context),
                    ),
                    title: 'Connect by address',
                    onTap: app.syncing ? null : () => _manualSync(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _manage(BuildContext context, Member m) async {
    final app = AppScope.read(context);
    final choice = await showCupertinoModalPopup<Object>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(m.name),
        message: const Text('Choose what this phone can do in the vault.'),
        actions: [
          for (final role in Role.values)
            CupertinoActionSheetAction(
              isDefaultAction: role == m.role,
              onPressed: () => Navigator.pop(context, role),
              child: Text(
                role == m.role
                    ? '${role.label} (current)'
                    : '${role.label}: ${role.description.toLowerCase()}',
                textAlign: TextAlign.center,
              ),
            ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, 'remove'),
            child: const Text('Remove from vault'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
    if (!context.mounted || choice == null) return;
    try {
      if (choice is Role && choice != m.role) {
        await app.changeRole(m.id, choice);
      } else if (choice == 'remove') {
        final ok = await confirm(
          context,
          title: 'Remove ${m.name}?',
          message:
              'Their phone keeps what it already has, but can\'t open anything '
              'added or changed from now on. The vault moves to a new key.',
          action: 'Remove',
          destructive: true,
        );
        if (ok) await app.removeMember(m.id);
      }
    } on Object catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _manualSync(BuildContext context) async {
    final app = AppScope.read(context);
    final addresses = await app.myLocalAddresses();
    final port = app.lanPort;
    if (!context.mounted) return;
    final myEndpoint = addresses.isNotEmpty && port != null
        ? '${addresses.first}:$port'
        : 'Unavailable';
    final endpoint = await showAdaptiveDialog<String>(
      context: context,
      builder: (_) => _ManualSyncDialog(myEndpoint: myEndpoint),
    );
    if (endpoint == null || endpoint.isEmpty || !context.mounted) return;
    final parts = endpoint.split(':');
    final parsedPort = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (parts.length != 2 ||
        parts[0].trim().isEmpty ||
        parsedPort == null ||
        parsedPort <= 0 ||
        parsedPort > 65535) {
      showMessage(context, 'Enter an address like 192.168.1.42:54321.');
      return;
    }
    try {
      await app.syncWithAddress(parts[0], parsedPort);
      if (context.mounted) showMessage(context, 'Synced.');
    } on Object catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

/// The family, folded together: overlapping avatars and their names.
class _FoldCard extends StatelessWidget {
  const _FoldCard({required this.members, required this.nearby});

  final List<Member> members;
  final Set<String> nearby;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final names = members.map((m) => m.name).toList();
    final title = names.length == 2
        ? '${names[0]} & ${names[1]}'
        : names.length <= 3
        ? '${names.sublist(0, names.length - 1).join(', ')} & ${names.last}'
        : '${names.take(2).join(', ')} & ${names.length - 2} more';
    const size = 52.0;
    const overlap = 16.0;
    return Container(
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tf.heroStart, tf.heroEnd],
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: size,
            width: size + (members.length - 1) * (size - overlap),
            child: Stack(
              children: [
                for (final (i, m) in members.indexed)
                  Positioned(
                    left: i * (size - overlap),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: tf.heroEnd, width: 2.5),
                      ),
                      child: MemberAvatar(name: m.name, size: size - 5),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(title, style: displaySerif(context, size: 26, color: tf.heroFg)),
          const SizedBox(height: 4),
          Text(
            '${members.length} phones share this vault'
            '${nearby.isEmpty ? '' : ' · ${nearby.length} nearby now'}',
            style: context.type.subhead.copyWith(color: tf.heroMuted),
          ),
        ],
      ),
    );
  }
}

/// Shown while this phone is the only member: the reason Twofold exists.
class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.canAdd, required this.onAdd});

  final bool canAdd;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return TfCard(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        children: [
          const TwoPhones(height: 120),
          const SizedBox(height: 18),
          Text(
            'Fold in your partner',
            textAlign: TextAlign.center,
            style: displaySerif(context, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            'Pair their phone in person by scanning each other\'s codes. '
            'From then on, both phones hold the same vault and keep it in '
            'sync over your home Wi-Fi.',
            textAlign: TextAlign.center,
            style: context.type.subheadSecondary,
          ),
          if (canAdd) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onAdd,
                child: const Text('Add a family member'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ManualSyncDialog extends StatefulWidget {
  const _ManualSyncDialog({required this.myEndpoint});

  final String myEndpoint;

  @override
  State<_ManualSyncDialog> createState() => _ManualSyncDialogState();
}

class _ManualSyncDialogState extends State<_ManualSyncDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const title = Text('Sync by Wi-Fi address');
    final message =
        'Open Twofold on both phones and type the other phone\'s address.\n\n'
        'This phone: ${widget.myEndpoint}';
    if (isApple(context)) {
      return CupertinoAlertDialog(
        title: title,
        content: Column(
          children: [
            const SizedBox(height: 4),
            Text(message),
            const SizedBox(height: 12),
            CupertinoTextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.url,
              placeholder: '192.168.1.42:54321',
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context, _controller.text.trim()),
            child: const Text('Sync'),
          ),
        ],
      );
    }
    return AlertDialog(
      title: title,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Other phone (IP:port)',
              hintText: '192.168.1.42:54321',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Sync'),
        ),
      ],
    );
  }
}
