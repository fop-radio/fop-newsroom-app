import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _types = {
  'upcoming_show': 'Upcoming show',
  'special_event': 'Special event',
  'breaking_news': 'Breaking news',
};

/// DJ tool: splash pop-ups shown when listeners open the FOP Radio app.
class SplashAdminScreen extends ConsumerWidget {
  const SplashAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(splashProvider);
    Future<void> open([SplashItem? item]) async {
      final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => _SplashEditor(item: item)));
      if (changed == true && context.mounted) ref.invalidate(splashProvider);
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => open(),
        icon: const Icon(Icons.add),
        label: const Text('New pop-up'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(splashProvider.future).catchError((_) => <SplashItem>[]),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(splashProvider)),
          data: (items) => items.isEmpty
              ? const EmptyView(icon: Icons.campaign_outlined, text: 'No pop-ups yet.\nTap "New pop-up" to announce a show or event.')
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
                      child: Text('Switch a pop-up on to show it when listeners open the app.',
                          style: TextStyle(color: AppColors.textSecondary)),
                    ),
                    for (final s in items)
                      Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (s.bannerImage != null) CmsImage(s.bannerImage!, height: 110, width: 600),
                            SwitchListTile(
                              value: s.isActive,
                              title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                              subtitle: Text([
                                _types[s.type] ?? s.type,
                                if ((s.message ?? '').isNotEmpty) s.message!,
                              ].join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis),
                              onChanged: (v) async {
                                try {
                                  await ref.read(apiProvider).patch('/splash/${s.id}', {'is_active': v});
                                } catch (e) {
                                  if (context.mounted) showMessage(context, errorText(e));
                                }
                                if (context.mounted) ref.invalidate(splashProvider);
                              },
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(onPressed: () => open(s), icon: const Icon(Icons.edit_outlined), label: const Text('Edit')),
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
}

class _SplashEditor extends ConsumerStatefulWidget {
  const _SplashEditor({this.item});
  final SplashItem? item;

  @override
  ConsumerState<_SplashEditor> createState() => _SplashEditorState();
}

class _SplashEditorState extends ConsumerState<_SplashEditor> {
  late final _title = TextEditingController(text: widget.item?.title ?? '');
  late final _message = TextEditingController(text: widget.item?.message ?? '');
  late final _cta = TextEditingController(text: widget.item?.ctaText ?? '');
  late final _link = TextEditingController(text: widget.item?.targetRoute ?? '');
  late String _type = widget.item?.type ?? 'upcoming_show';
  late bool _active = widget.item?.isActive ?? false;
  late double _seconds = (widget.item?.autoDismissSeconds ?? 6).clamp(0, 30).toDouble();
  late String? _banner = widget.item?.bannerImage;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_title, _message, _cta, _link]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      showMessage(context, 'Add a title.');
      return;
    }
    final link = _link.text.trim();
    if (link.isNotEmpty && !(link.startsWith('/') || link.startsWith('https://'))) {
      showMessage(context, 'The link must start with / (a page in the app) or https://');
      return;
    }
    setState(() => _busy = true);
    final body = {
      'title': _title.text.trim(),
      'message': _message.text.trim(),
      'notification_type': _type,
      'is_active': _active,
      'cta_button_text': _cta.text.trim(),
      'target_route': link,
      'auto_dismiss_seconds': _seconds.round(),
      'banner_image': _banner,
    };
    try {
      final api = ref.read(apiProvider);
      if (widget.item == null) {
        await api.post('/splash', body);
      } else {
        await api.patch('/splash/${widget.item!.id}', body);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    if (!await confirm(context, 'Delete this pop-up?', 'It will be removed for good.', ok: 'Delete', danger: true)) return;
    try {
      await ref.read(apiProvider).delete('/splash/${widget.item!.id}');
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
    }
  }

  Future<void> _pickBanner() async {
    final id = await pickAndUploadImage(context, ref.read(apiProvider));
    if (id != null && mounted) setState(() => _banner = id);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item == null ? 'New pop-up' : 'Edit pop-up'),
        actions: [
          if (widget.item != null) IconButton(tooltip: 'Delete', onPressed: _busy ? null : _delete, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _active,
                title: const Text('Show to listeners now', style: TextStyle(fontWeight: FontWeight.w700)),
                onChanged: (v) => setState(() => _active = v),
              ),
              gap,
              DropdownButtonFormField<String>(
                initialValue: _types.containsKey(_type) ? _type : 'upcoming_show',
                decoration: const InputDecoration(labelText: 'Type'),
                items: [for (final e in _types.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                onChanged: (v) => setState(() => _type = v ?? 'upcoming_show'),
              ),
              gap,
              TextField(controller: _title, maxLength: 120, textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Title *')),
              TextField(controller: _message, maxLength: 600, minLines: 2, maxLines: 5, textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Message', alignLabelWithHint: true)),
              if (_banner != null) ...[
                CmsImage(_banner!, height: 150, width: 800),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(onPressed: () => setState(() => _banner = null), icon: const Icon(Icons.delete_outline), label: const Text('Remove picture')),
                ),
              ],
              OutlinedButton.icon(
                onPressed: _busy ? null : _pickBanner,
                icon: const Icon(Icons.image_outlined),
                label: Text(_banner == null ? 'Add a picture' : 'Change picture'),
              ),
              gap,
              Row(
                children: [
                  Expanded(
                    child: TextField(controller: _cta, maxLength: 40,
                        decoration: const InputDecoration(labelText: 'Button text', hintText: 'e.g. Listen live')),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _link,
                      keyboardType: TextInputType.url,
                      inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
                      decoration: const InputDecoration(labelText: 'Button opens', hintText: '/schedule or https://…'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(_seconds == 0 ? 'Stays until the listener closes it' : 'Closes by itself after ${_seconds.round()} seconds',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Slider(value: _seconds, min: 0, max: 30, divisions: 30, label: '${_seconds.round()} s', onChanged: (v) => setState(() => _seconds = v)),
              gap,
              FilledButton(
                onPressed: _busy ? null : _save,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                child: Text(_busy ? 'Saving…' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
