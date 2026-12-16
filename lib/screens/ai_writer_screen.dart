import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class _Quote {
  final speaker = TextEditingController();
  final text = TextEditingController();
  void dispose() {
    speaker.dispose();
    text.dispose();
  }
}

/// Reporter fills in the facts; a free AI model turns them into a draft.
/// Pops with an [AiDraft] when the reporter chooses "Use this draft".
class AiWriterScreen extends ConsumerStatefulWidget {
  const AiWriterScreen({super.key, this.style, this.desk, this.location});
  final String? style;
  final String? desk;
  final String? location;

  @override
  ConsumerState<AiWriterScreen> createState() => _AiWriterScreenState();
}

class _AiWriterScreenState extends ConsumerState<AiWriterScreen> {
  final _what = TextEditingController();
  final _who = TextEditingController();
  final _when = TextEditingController();
  final _where = TextEditingController();
  final _why = TextEditingController();
  final _facts = TextEditingController();
  final _notes = TextEditingController();
  final List<_Quote> _quotes = [_Quote()];
  late String _style = widget.style ?? 'hard_news';
  String _length = 'medium';
  String _mode = 'fast';
  bool _busy = false;
  AiDraft? _draft;
  String? _error;

  @override
  void initState() {
    super.initState();
    _where.text = widget.location ?? '';
  }

  @override
  void dispose() {
    for (final c in [_what, _who, _when, _where, _why, _facts, _notes]) {
      c.dispose();
    }
    for (final q in _quotes) {
      q.dispose();
    }
    super.dispose();
  }

  Future<void> _generate() async {
    if (_what.text.trim().isEmpty) {
      setState(() => _error = 'Fill in "What happened" first.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _draft = null;
    });
    final body = {
      'what': _what.text.trim(),
      'who': _who.text.trim(),
      'when': _when.text.trim(),
      'where': _where.text.trim(),
      'why': _why.text.trim(),
      'facts': _facts.text.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
      'quotes': [
        for (final q in _quotes)
          if (q.text.text.trim().isNotEmpty) {'speaker': q.speaker.text.trim(), 'text': q.text.text.trim()},
      ],
      'notes': _notes.text.trim(),
      'writing_style': _style,
      'length': _length,
      'mode': _mode,
      'desk_category': widget.desk,
      'location': _where.text.trim(),
    };
    try {
      final j = await ref.read(apiProvider).post('/ai/generate', body, const Duration(seconds: 150)) as Map<String, dynamic>;
      if (mounted) setState(() => _draft = AiDraft.fromJson(j));
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, {String? hint, int lines = 1, bool required = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines + 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: required ? '$label *' : label, hintText: hint, alignLabelWithHint: lines > 1),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(configProvider).value ?? NewsroomConfig.fallback;
    return Scaffold(
      appBar: AppBar(title: const Text('AI writer')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.navyTint, borderRadius: BorderRadius.circular(12)),
                child: const Text(
                  'The AI writes only from what you enter here, and keeps quotes word for word. '
                  'Your private sources are never sent. Always check the draft before you submit it.',
                  style: TextStyle(color: AppColors.navy),
                ),
              ),
              const SizedBox(height: 16),
              _field(_what, 'What happened', hint: 'The main news in a sentence or two', lines: 3, required: true),
              _field(_who, 'Who is involved', hint: 'Names and titles'),
              Row(
                children: [
                  Expanded(child: _field(_when, 'When', hint: 'e.g. Tuesday morning')),
                  const SizedBox(width: 12),
                  Expanded(child: _field(_where, 'Where', hint: 'e.g. Freetown')),
                ],
              ),
              _field(_why, 'Why it matters', lines: 2),
              _field(_facts, 'Key facts and figures', hint: 'One per line', lines: 3),
              const Text('Quotes', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
              const SizedBox(height: 8),
              for (var i = 0; i < _quotes.length; i++)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 4, 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              TextField(
                                controller: _quotes[i].speaker,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(labelText: 'Speaker', hintText: 'Name, title'),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _quotes[i].text,
                                minLines: 2,
                                maxLines: 5,
                                decoration: const InputDecoration(labelText: 'Exact words'),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove quote',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() {
                            final q = _quotes.removeAt(i);
                            q.dispose();
                            if (_quotes.isEmpty) _quotes.add(_Quote());
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _quotes.add(_Quote())),
                  icon: const Icon(Icons.add),
                  label: const Text('Add another quote'),
                ),
              ),
              const SizedBox(height: 8),
              _field(_notes, 'Anything else the writer should know', lines: 2),
              DropdownButtonFormField<String>(
                initialValue: config.styles.any((s) => s.value == _style) ? _style : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Writing style'),
                items: [for (final s in config.styles) DropdownMenuItem(value: s.value, child: Text(s.label))],
                onChanged: (v) => setState(() => _style = v ?? 'hard_news'),
              ),
              const SizedBox(height: 14),
              const Text('Length', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'short', label: Text('Short')),
                  ButtonSegment(value: 'medium', label: Text('Medium')),
                  ButtonSegment(value: 'long', label: Text('Long')),
                ],
                selected: {_length},
                onSelectionChanged: (s) => setState(() => _length = s.first),
              ),
              const SizedBox(height: 14),
              const Text('AI model', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'fast', label: Text('Fast'), icon: Icon(Icons.bolt)),
                  ButtonSegment(value: 'accurate', label: Text('Most accurate'), icon: Icon(Icons.verified_outlined)),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _generate,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                icon: _busy
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Icon(Icons.auto_awesome),
                label: Text(_busy ? 'Writing… (up to a minute)' : (_draft == null ? 'Write draft' : 'Write again')),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppColors.live, fontWeight: FontWeight.w600)),
              ],
              if (_draft != null) ..._preview(_draft!),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _preview(AiDraft d) => [
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('Draft', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
            const Spacer(),
            Text(d.provider, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                if (d.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(d.subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 15)),
                ],
                const SizedBox(height: 12),
                SelectableText(d.bodyText, style: const TextStyle(fontSize: 15, height: 1.5)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(d),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), backgroundColor: AppColors.orange, foregroundColor: AppColors.navy),
          icon: const Icon(Icons.check),
          label: const Text('Use this draft'),
        ),
      ];
}
