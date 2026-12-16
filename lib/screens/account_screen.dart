import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(sessionProvider).value!.staff;
    final what = switch (staff.role) {
      'editor' => 'You review and publish stories for your desks, and can write your own.',
      'dj' => 'You manage the splash pop-ups and the news ticker in the FOP Radio app.',
      _ => 'You write stories and submit them to the desk editors for review.',
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.navy,
                      child: Text(
                        staff.name.isEmpty ? '?' : staff.name.trim()[0].toUpperCase(),
                        style: const TextStyle(color: AppColors.orange, fontSize: 22, fontWeight: FontWeight.w900),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(staff.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          Text('${staff.roleLabel} · ${staff.staffNumber}', style: const TextStyle(color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(what),
                if (staff.isEditor) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: staff.categories.isEmpty
                        ? [const Text('No desks assigned yet. Ask the station admin.', style: TextStyle(color: AppColors.orangeText))]
                        : [for (final c in staff.categories) Chip(label: Text(c))],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.password),
                title: const Text('Change PIN'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showDialog<void>(context: context, builder: (_) => const _ChangePinDialog()),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout, color: AppColors.live),
                title: const Text('Sign out'),
                onTap: () async {
                  if (await confirm(context, 'Sign out?', 'You will need your staff number and PIN to sign in again.', ok: 'Sign out')) {
                    await ref.read(sessionProvider.notifier).signOut();
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChangePinDialog extends ConsumerStatefulWidget {
  const _ChangePinDialog();

  @override
  ConsumerState<_ChangePinDialog> createState() => _ChangePinDialogState();
}

class _ChangePinDialogState extends ConsumerState<_ChangePinDialog> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _again = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_new.text.length < 4) {
      setState(() => _error = 'The new PIN needs 4 to 8 digits.');
      return;
    }
    if (_new.text != _again.text) {
      setState(() => _error = 'The new PINs do not match.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(apiProvider).post('/me/pin', {'current_pin': _current.text, 'new_pin': _new.text});
      if (mounted) {
        Navigator.of(context).pop();
        showMessage(context, 'PIN changed.');
      }
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _pin(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          obscureText: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Change PIN'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _pin(_current, 'Current PIN'),
              _pin(_new, 'New PIN (4–8 digits)'),
              _pin(_again, 'New PIN again'),
              if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.live)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: _busy ? null : _save, child: const Text('Save')),
        ],
      );
}
