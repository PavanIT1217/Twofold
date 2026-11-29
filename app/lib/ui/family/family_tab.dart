import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ios_primitives.dart';
import 'add_member_screen.dart';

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

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Family',
                              style: displaySerif(context, size: 30),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${members.length} of 6 phones paired',
                              style: TextStyle(
                                color: tf.inkSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (canAdd)
                        HeaderPillButton(
                          icon: CupertinoIcons.person_add_solid,
                          label: 'Add member',
                          onPressed: () => Navigator.push(
                            context,
                            appRoute<void>(const AddMemberScreen()),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 112),
                sliver: SliverList.list(
                  children: [
                    // Live Home Wi-Fi Sync Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: tf.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: nearby.isNotEmpty
                              ? tf.ok.withValues(alpha: 0.4)
                              : tf.hairline,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: tf.shadow,
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              IconBadge(
                                icon: CupertinoIcons.wifi,
                                backgroundColor: nearby.isNotEmpty
                                    ? tf.okSoft
                                    : tf.accentSoft,
                                iconColor: nearby.isNotEmpty
                                    ? tf.ok
                                    : tf.accent,
                                size: 42,
                                iconSize: 20,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      app.syncing
                                          ? 'Syncing…'
                                          : 'Home Wi-Fi sync',
                                      style: TextStyle(
                                        color: tf.inkPrimary,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      [
                                        if (app.lastSyncAt != null)
                                          'Last synced ${timeAgo(app.lastSyncAt!)}'
                                        else
                                          'Not synced yet',
                                        if (nearby.isNotEmpty)
                                          '${nearby.length} nearby',
                                      ].join(' · '),
                                      style: TextStyle(
                                        color: tf.inkSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(74, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                ),
                                onPressed: app.syncing
                                    ? null
                                    : () {
                                        HapticFeedback.lightImpact();
                                        app.syncNow();
                                      },
                                child: app.syncing
                                    ? SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: tf.accentFg,
                                        ),
                                      )
                                    : const Text('Sync'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Divider(height: 1, color: tf.hairline),
                          const SizedBox(height: 4),
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                if (nearby.isNotEmpty)
                                  StatusPill(
                                    label: '${nearby.length} phone nearby',
                                    color: tf.ok,
                                    backgroundColor: tf.okSoft,
                                  )
                                else
                                  Text(
                                    'Direct local sync · No cloud',
                                    style: TextStyle(
                                      color: tf.inkTertiary,
                                      fontSize: 12,
                                    ),
                                  ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  onPressed: app.syncing
                                      ? null
                                      : () => _manualSync(context),
                                  icon: const Icon(
                                    CupertinoIcons.link,
                                    size: 15,
                                  ),
                                  label: const Text('Connect by address'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (app.lastSyncError != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: tf.dangerSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          app.lastSyncError!,
                          style: TextStyle(color: tf.danger, fontSize: 13),
                        ),
                      ),
                    ],
                    const SectionHeader('Members'),
                    InsetGroup(
                      dividerIndent: 70,
                      children: [
                        for (final m in members)
                          _MemberRow(
                            member: m,
                            isMe: m.id == app.memberId,
                            isNearby: nearby.contains(m.id),
                            canManage: isOwner && m.id != app.memberId,
                            onTap: isOwner && m.id != app.memberId
                                ? () => _manage(context, m)
                                : null,
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        isOwner
                            ? 'Owners add and remove members. Each phone is a member, so someone with two phones is added twice. Up to six members.'
                            : 'Only owners can add or remove members.',
                        style: TextStyle(
                          color: tf.inkSecondary,
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _manage(BuildContext context, Member m) async {
    HapticFeedback.selectionClick();
    final app = AppScope.read(context);
    final tf = context.tf;
    final choice = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.name, style: displaySerif(context, size: 24)),
              const SizedBox(height: 4),
              Text(
                'Choose what this phone can do in the vault.',
                style: TextStyle(color: tf.inkSecondary, fontSize: 13.5),
              ),
              const SizedBox(height: 16),
              InsetGroup(
                dividerIndent: 16,
                children: [
                  RadioGroup<Role>(
                    groupValue: m.role,
                    onChanged: (r) => Navigator.pop(context, r),
                    child: Column(
                      children: [
                        for (final role in Role.values)
                          RadioListTile<Role>(
                            value: role,
                            title: Text(role.label),
                            subtitle: Text(role.description),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              InsetGroup(
                children: [
                  ListTile(
                    leading: Icon(
                      CupertinoIcons.person_badge_minus,
                      color: tf.danger,
                    ),
                    title: Text(
                      'Remove from vault',
                      style: TextStyle(
                        color: tf.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => Navigator.pop(context, 'remove'),
                  ),
                ],
              ),
            ],
          ),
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
    HapticFeedback.selectionClick();
    final app = AppScope.read(context);
    final addresses = await app.myLocalAddresses();
    final port = app.lanPort;
    if (!context.mounted) return;
    final myEndpoint = addresses.isNotEmpty && port != null
        ? '${addresses.first}:$port'
        : 'Unavailable';
    final endpoint = await showDialog<String>(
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

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.isMe,
    required this.isNearby,
    required this.canManage,
    this.onTap,
  });

  final Member member;
  final bool isMe;
  final bool isNearby;
  final bool canManage;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tf = context.tf;
    final initial = member.name.isEmpty
        ? '?'
        : member.name.characters.first.toUpperCase();
    final roleColor = switch (member.role) {
      Role.owner => tf.gold,
      Role.editor => tf.accent,
      Role.viewer => tf.inkSecondary,
    };
    final roleBg = switch (member.role) {
      Role.owner => tf.goldSoft,
      Role.editor => tf.accentSoft,
      Role.viewer => tf.surfaceSubtle,
    };

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isMe ? Brand.gold : Brand.navy,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: TextStyle(
                      color: isMe ? Brand.ink : Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (isNearby)
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: tf.ok,
                        shape: BoxShape.circle,
                        border: Border.all(color: tf.surface, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isMe ? '${member.name} (this phone)' : member.name,
                    style: TextStyle(
                      color: tf.inkPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: roleBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          member.role.label,
                          style: TextStyle(
                            color: roleColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (isNearby) ...[
                        const SizedBox(width: 8),
                        Text(
                          'Nearby',
                          style: TextStyle(
                            color: tf.ok,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (canManage)
              Icon(
                CupertinoIcons.chevron_right,
                size: 16,
                color: tf.inkTertiary,
              ),
          ],
        ),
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
    final tf = context.tf;
    return AlertDialog(
      title: const Text('Sync by Wi-Fi address'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'If your router blocks automatic discovery, open Twofold on both '
            'phones and enter the other phone\'s address.',
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tf.surfaceSubtle,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'This phone: ${widget.myEndpoint}',
              style: monoStyle(context, size: 12.5, color: tf.inkPrimary),
            ),
          ),
          const SizedBox(height: 12),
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
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Sync'),
        ),
      ],
    );
  }
}
