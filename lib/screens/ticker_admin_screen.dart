import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// DJ tool: the scrolling news ticker in the FOP Radio app.
class TickerAdminScreen extends ConsumerStatefulWidget {
  const TickerAdminScreen({super.key});

  @override
  ConsumerState<TickerAdminScreen> createState() => _TickerAdminScreenState();
}

class _TickerAdminScreenState extends ConsumerState<TickerAdminScreen> {
  List<TickerItem>? _order; // local order while dragging

  Future<String?> _editText([String initial = '']) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(initial.isEmpty ? 'New ticker line' : 'Edit ticker line'),
        content: SizedBox(
          width: 460,
          child: TextField(
            controller: c,
            autofocus: true,
            maxLength: 280,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Short headline'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save')),
        ],
      ),
    );
  }

  Future<void> _act(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
    }
    if (mounted) {
      setState(() => _order = null);
      ref.invalidate(tickerProvider);
    }
  }

  Future<void> _add(List<TickerItem> items) async {
    final text = await _editText();
    if (text == null || text.isEmpty) return;
    final last = items.isEmpty ? 0 : items.map((e) => e.sortOrder ?? 0).reduce((a, b) => a > b ? a : b);
    await _act(() => ref.read(apiProvider).post('/ticker', {'headline_text': text, 'sort_order': last + 10, 'is_active': true}));
  }

  Future<void> _reorder(List<TickerItem> items, int oldIndex, int newIndex) async {
    final list = [...items];
    if (newIndex > oldIndex) newIndex -= 1;
    list.insert(newIndex, list.removeAt(oldIndex));
    setState(() => _order = list);
    await _act(() async {
      final api = ref.read(apiProvider);
      for (var i = 0; i < list.length; i++) {
        final want = (i + 1) * 10;
        if (list[i].sortOrder != want) await api.patch('/ticker/${list[i].id}', {'sort_order': want});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(tickerProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(async.value ?? const []),
        icon: const Icon(Icons.add),
        label: const Text('Add line'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(tickerProvider.future).catchError((_) => <TickerItem>[]),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(tickerProvider)),
          data: (fetched) {
            final items = _order ?? fetched;
            if (items.isEmpty) {
              return const EmptyView(icon: Icons.view_headline_outlined, text: 'The ticker is empty.\nTap "Add line" to add a headline.');
            }
            return ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
              header: const Padding(
                padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Text('Lines that are switched on scroll across the app. Drag to change the order.',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
              itemCount: items.length,
              onReorder: (o, n) => _reorder(items, o, n),
              itemBuilder: (_, i) {
                final t = items[i];
                return Card(
                  key: ValueKey(t.id),
                  child: ListTile(
                    contentPadding: const EdgeInsets.only(left: 12, right: 40),
                    title: Text(t.text, style: TextStyle(color: t.isActive ? AppColors.textPrimary : AppColors.textMuted)),
                    onTap: () async {
                      final text = await _editText(t.text);
                      if (text == null || text.isEmpty || text == t.text) return;
                      await _act(() => ref.read(apiProvider).patch('/ticker/${t.id}', {'headline_text': text}));
                    },
                    leading: Switch(
                      value: t.isActive,
                      onChanged: (v) => _act(() => ref.read(apiProvider).patch('/ticker/${t.id}', {'is_active': v})),
                    ),
                    trailing: IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (!await confirm(context, 'Delete this line?', t.text, ok: 'Delete', danger: true)) return;
                        await _act(() => ref.read(apiProvider).delete('/ticker/${t.id}'));
                      },
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
