import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'ai_writer_screen.dart';

/// Write, edit, review and discuss one story. [articleId] null = new story.
class StoryScreen extends ConsumerStatefulWidget {
  const StoryScreen({super.key, this.articleId});
  final int? articleId;

  @override
  ConsumerState<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends ConsumerState<StoryScreen> {
  int? _id;
  Article? _a;
  List<Note> _notes = const [];
  bool _loading = false;
  Object? _loadError;
  bool _busy = false;
  bool _dirty = false;
  int _formGen = 0;

  final _title = TextEditingController();
  final _subtitle = TextEditingController();
  final _location = TextEditingController();
  final _body = TextEditingController();
  final _sources = TextEditingController();
  final _note = TextEditingController();
  String? _desk;
  String? _style;
  String? _image;
  DateTime? _embargo;
  String? _aiProvider;
  String? _aiModel;

  @override
  void initState() {
    super.initState();
    _id = widget.articleId;
    for (final c in [_title, _subtitle, _location, _body, _sources]) {
      c.addListener(_markDirty);
    }
    if (_id != null) {
      _load();
    } else {
      final staff = ref.read(sessionProvider).value?.staff;
      if (staff != null && staff.categories.length == 1) _desk = staff.categories.first;
      _style = 'hard_news';
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _subtitle, _location, _body, _sources, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _filling = false;
  void _markDirty() {
    if (!_filling && !_dirty && mounted) setState(() => _dirty = true);
  }

  bool get _editable => _id == null || (_a?.canEdit ?? false);

  Future<void> _load() async {
    setState(() {
      _loading = _a == null;
      _loadError = null;
    });
    try {
      final j = await ref.read(apiProvider).get('/articles/$_id') as Map<String, dynamic>;
      final a = Article.fromJson(j['article'] as Map<String, dynamic>);
      final notes = (j['notes'] as List? ?? const []).map((e) => Note.fromJson(e as Map<String, dynamic>)).toList();
      if (!mounted) return;
      setState(() {
        _a = a;
        _notes = notes;
        _fill(a);
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fill(Article a) {
    _filling = true;
    _title.text = a.title == '(no headline)' ? '' : a.title;
    _subtitle.text = a.subtitle ?? '';
    _location.text = a.location ?? '';
    _body.text = a.bodyText;
    _sources.text = a.sourcesInternal ?? '';
    _desk = a.deskCategory;
    _style = a.writingStyle;
    _image = a.featuredImage;
    _embargo = a.embargoUntil;
    _filling = false;
    _dirty = false;
    _formGen++;
  }

  Map<String, dynamic> _payload() => {
        'title': _title.text.trim(),
        'subtitle': _subtitle.text.trim(),
        'desk_category': _desk,
        'location': _location.text.trim(),
        'writing_style': _style,
        'body_text': _body.text.trim(),
        'featured_image': _image,
        'embargo_until': _embargo?.toUtc().toIso8601String(),
        'sources_internal': _sources.text.trim(),
        if (_aiProvider != null) 'ai_provider': _aiProvider,
        if (_aiModel != null) 'ai_model': _aiModel,
      };

  /// Saves the form. Returns false (and shows why) if it could not.
  Future<bool> _save({bool quiet = false}) async {
    if (_title.text.trim().isEmpty) {
      showMessage(context, 'Add a headline first.');
      return false;
    }
    if (_desk == null) {
      showMessage(context, 'Choose a category.');
      return false;
    }
    final api = ref.read(apiProvider);
    try {
      if (_id == null) {
        final r = await api.post('/articles', _payload()) as Map<String, dynamic>;
        _id = Article.fromJson(r['article'] as Map<String, dynamic>).id;
      } else {
        // Leave the desk out when unchanged, so an editor can still save a story
        // a reporter filed (moving desks is checked separately on the server).
        final body = _payload();
        if (_a != null && _a!.deskCategory == _desk) body.remove('desk_category');
        await api.patch('/articles/$_id', body);
      }
      _aiProvider = null;
      _aiModel = null;
      await _load();
      if (!quiet && mounted) showMessage(context, 'Saved.');
      return true;
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
      return false;
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() => _run(() async {
        if (_editable && (_dirty || _id == null)) {
          if (!await _save(quiet: true)) return;
        }
        if (_body.text.trim().isEmpty) {
          if (mounted) showMessage(context, 'Write the story before submitting it.');
          return;
        }
        try {
          await ref.read(apiProvider).post('/articles/$_id/submit');
          await _load();
          if (mounted) showMessage(context, 'Sent to the $_desk editors for review.');
        } catch (e) {
          if (mounted) showMessage(context, errorText(e));
        }
      });

  Future<void> _publish() => _run(() async {
        final ok = await confirm(
          context,
          'Publish this story?',
          'It will appear in the FOP Radio app News section straight away.',
          ok: 'Publish',
        );
        if (!ok || !mounted) return;
        if (_editable && _dirty) {
          if (!await _save(quiet: true)) return;
        }
        try {
          await ref.read(apiProvider).post('/articles/$_id/publish');
          await _load();
          if (mounted) showMessage(context, 'Published.');
        } catch (e) {
          if (mounted) showMessage(context, errorText(e));
        }
      });

  Future<void> _sendBack() => _run(() async {
        final msg = await showDialog<String>(context: context, builder: (_) => const _SendBackDialog());
        if (msg == null || msg.trim().isEmpty || !mounted) return;
        if (_editable && _dirty) {
          if (!await _save(quiet: true)) return;
        }
        try {
          await ref.read(apiProvider).post('/articles/$_id/request-changes', {'message': msg.trim()});
          await _load();
          if (mounted) showMessage(context, 'Sent back to the reporter.');
        } catch (e) {
          if (mounted) showMessage(context, errorText(e));
        }
      });

  Future<void> _addNote() => _run(() async {
        final text = _note.text.trim();
        if (text.isEmpty || _id == null) return;
        try {
          await ref.read(apiProvider).post('/articles/$_id/notes', {'message': text});
          _note.clear();
          await _load();
        } catch (e) {
          if (mounted) showMessage(context, errorText(e));
        }
      });

  Future<void> _openAi() async {
    final draft = await Navigator.of(context).push<AiDraft>(MaterialPageRoute(
      builder: (_) => AiWriterScreen(style: _style, desk: _desk, location: _location.text.trim()),
    ));
    if (draft == null || !mounted) return;
    if (_body.text.trim().isNotEmpty) {
      final ok = await confirm(context, 'Replace your text?', 'The AI draft will replace the headline, standfirst and story text.', ok: 'Replace');
      if (!ok || !mounted) return;
    }
    setState(() {
      _dirty = true; // first, so the text listeners don't call setState again
      if (draft.title.isNotEmpty) _title.text = draft.title;
      if (draft.subtitle.isNotEmpty) _subtitle.text = draft.subtitle;
      _body.text = draft.bodyText;
      _aiProvider = draft.provider;
      _aiModel = draft.model;
    });
    showMessage(context, 'AI draft added. Check every fact before you submit.');
  }

  Future<void> _pickImage() async {
    final id = await pickAndUploadImage(context, ref.read(apiProvider));
    if (id != null && mounted) {
      setState(() {
        _image = id;
        _dirty = true;
      });
    }
  }

  Future<void> _pickEmbargo() async {
    final now = DateTime.now();
    final start = _embargo ?? now.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: start.isBefore(now) ? now : start,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Hold until (date)',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(start), helpText: 'Hold until (time)');
    if (time == null) return;
    setState(() {
      _embargo = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      _dirty = true;
    });
  }

  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final config = ref.watch(configProvider).value ?? NewsroomConfig.fallback;
    final title = _id == null ? 'New story' : (_editable ? 'Edit story' : 'Story');

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_loadError != null && _a == null) {
      body = ErrorView(error: _loadError!, onRetry: _load);
    } else {
      body = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              ..._statusBanner(),
              if (_editable) ..._form(config) else ..._readOnly(config),
              if (_id != null) ..._notesSection(),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await confirm(context, 'Discard changes?', 'You have changes that are not saved.', ok: 'Discard', danger: true);
        if (leave && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [if (_a != null) Padding(padding: const EdgeInsets.only(right: 12), child: Center(child: StatusChip(_a!.status)))],
        ),
        body: body,
        bottomNavigationBar: (_loading || (_a == null && _id != null)) ? null : _actionBar(),
      ),
    );
  }

  List<Widget> _statusBanner() {
    final a = _a;
    if (a == null) return const [];
    String? text;
    Color bg = AppColors.navyTint;
    Color fg = AppColors.navy;
    IconData icon = Icons.info_outline;
    if (a.status == 'changes_requested') {
      final req = _notes.lastWhere((n) => n.type == 'change_request', orElse: () => Note(id: 0, authorName: '', type: '', message: ''));
      text = req.message.isEmpty ? 'The editor asked for changes.' : '${req.authorName} asked for changes:\n${req.message}';
      bg = AppColors.orangeTint;
      fg = AppColors.orangeText;
      icon = Icons.reply;
    } else if (a.status == 'in_review') {
      text = a.canPublish ? 'Ready for your review.' : 'Waiting for a ${a.deskCategory ?? ''} editor to review.';
      icon = Icons.hourglass_top;
    } else if (a.status == 'published') {
      text = 'Published ${fmtDate(a.publishedAt)}';
      bg = const Color(0xFFE6F4EA);
      fg = const Color(0xFF1E6B34);
      icon = Icons.check_circle_outline;
    }
    if (text == null) return const [];
    return [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: fg, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w600))),
          ],
        ),
      ),
      const SizedBox(height: 14),
    ];
  }

  List<Widget> _form(NewsroomConfig config) {
    const gap = SizedBox(height: 14);
    final words = RegExp(r'\S+').allMatches(_body.text).length;
    return [
      OutlinedButton.icon(
        onPressed: _busy ? null : _openAi,
        icon: const Icon(Icons.auto_awesome, color: AppColors.orange),
        label: const Text('Write with AI from my notes'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
      ),
      gap,
      TextField(
        controller: _title,
        textCapitalization: TextCapitalization.sentences,
        maxLength: 140,
        decoration: const InputDecoration(labelText: 'Headline *'),
      ),
      TextField(
        controller: _subtitle,
        textCapitalization: TextCapitalization.sentences,
        maxLines: 2,
        maxLength: 240,
        decoration: const InputDecoration(labelText: 'Standfirst (one-line summary)'),
      ),
      Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              key: ValueKey('desk$_formGen'),
              initialValue: config.desks.contains(_desk) ? _desk : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Category *'),
              items: [for (final d in config.desks) DropdownMenuItem(value: d, child: Text(d))],
              onChanged: (v) => setState(() {
                _desk = v;
                _dirty = true;
              }),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _location,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Location', hintText: 'e.g. Freetown'),
            ),
          ),
        ],
      ),
      gap,
      DropdownButtonFormField<String>(
        key: ValueKey('style$_formGen'),
        initialValue: config.styles.any((s) => s.value == _style) ? _style : null,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Writing style'),
        items: [for (final s in config.styles) DropdownMenuItem(value: s.value, child: Text(s.label))],
        onChanged: (v) => setState(() {
          _style = v;
          _dirty = true;
        }),
      ),
      gap,
      TextField(
        controller: _body,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        minLines: 12,
        maxLines: null,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: 'Story',
          alignLabelWithHint: true,
          helperText: 'Leave a blank line between paragraphs.  ·  $words words',
        ),
      ),
      gap,
      _photoBox(editable: true),
      gap,
      _embargoTile(editable: true),
      gap,
      TextField(
        controller: _sources,
        minLines: 2,
        maxLines: 6,
        decoration: const InputDecoration(
          labelText: 'Private sources & contacts',
          alignLabelWithHint: true,
          prefixIcon: Icon(Icons.lock_outline),
          helperText: 'Only you and your desk editors see this. Never published, never sent to the AI.',
          helperMaxLines: 2,
        ),
      ),
    ];
  }

  List<Widget> _readOnly(NewsroomConfig config) {
    final a = _a!;
    final meta = [
      if (a.deskCategory != null) a.deskCategory!,
      if (a.location != null) a.location!,
      if (a.authorName != null) 'By ${a.authorName}',
      if (a.writingStyle != null) config.styleLabel(a.writingStyle),
    ].join(' · ');
    return [
      Text(a.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.navy)),
      if (a.subtitle != null) ...[
        const SizedBox(height: 6),
        Text(a.subtitle!, style: const TextStyle(fontSize: 16, color: AppColors.textSecondary)),
      ],
      const SizedBox(height: 8),
      Text(meta, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
      const SizedBox(height: 12),
      if (_image != null) ...[CmsImage(_image!, height: 200), const SizedBox(height: 12)],
      _embargoTile(editable: false),
      SelectableText(a.bodyText, style: const TextStyle(fontSize: 16, height: 1.5)),
      if ((a.sourcesInternal ?? '').isNotEmpty) ...[
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Private sources'),
            subtitle: SelectableText(a.sourcesInternal!),
          ),
        ),
      ],
    ];
  }

  Widget _photoBox({required bool editable}) {
    if (_image == null) {
      return OutlinedButton.icon(
        onPressed: _busy ? null : _pickImage,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Add a photo'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CmsImage(_image!, height: 200),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(onPressed: _busy ? null : _pickImage, icon: const Icon(Icons.swap_horiz), label: const Text('Change photo')),
            TextButton.icon(
              onPressed: () => setState(() {
                _image = null;
                _dirty = true;
              }),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remove'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _embargoTile({required bool editable}) {
    final active = _embargo != null && _embargo!.isAfter(DateTime.now());
    if (!editable && _embargo == null) return const SizedBox.shrink();
    return Card(
      child: ListTile(
        leading: Icon(Icons.schedule, color: active ? AppColors.orangeText : AppColors.textMuted),
        title: Text(_embargo == null ? 'No embargo' : 'Embargoed until ${fmtDate(_embargo)}'),
        subtitle: editable ? const Text('Hold the story: it cannot be published before this time.') : null,
        onTap: editable ? _pickEmbargo : null,
        trailing: editable && _embargo != null
            ? IconButton(
                tooltip: 'Remove embargo',
                icon: const Icon(Icons.close),
                onPressed: () => setState(() {
                  _embargo = null;
                  _dirty = true;
                }),
              )
            : null,
      ),
    );
  }

  List<Widget> _notesSection() => [
        const SizedBox(height: 22),
        const Text('Notes', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
        const SizedBox(height: 4),
        const Text('Messages between the reporter and the editors.', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
        const SizedBox(height: 10),
        for (final n in _notes) _NoteTile(n),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _note,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Write a note…'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: _busy ? null : _addNote, icon: const Icon(Icons.send), tooltip: 'Send note'),
          ],
        ),
      ];

  Widget _actionBar() {
    final a = _a;
    final buttons = <Widget>[
      if (_editable)
        OutlinedButton(
          onPressed: _busy ? null : () => _run(() async => _save()),
          child: Text(_id == null ? 'Save draft' : 'Save'),
        ),
      if (_id == null || (a?.canSubmit ?? false))
        FilledButton(onPressed: _busy ? null : _submit, child: const Text('Submit for review')),
      if (a?.canRequestChanges ?? false)
        OutlinedButton.icon(onPressed: _busy ? null : _sendBack, icon: const Icon(Icons.reply), label: const Text('Send back')),
      if (a?.canPublish ?? false)
        FilledButton.icon(
          onPressed: _busy ? null : _publish,
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E6B34)),
          icon: const Icon(Icons.public),
          label: const Text('Publish'),
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.border))),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: [
            if (_busy) const Padding(padding: EdgeInsets.only(right: 10), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))),
            Expanded(
              child: Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: buttons),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteTile extends StatelessWidget {
  const _NoteTile(this.note);
  final Note note;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (note.type) {
      'change_request' => (Icons.reply, AppColors.orangeText),
      'system' => (Icons.info_outline, AppColors.textMuted),
      _ => (Icons.chat_bubble_outline, AppColors.navy),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: 18, color: color)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${note.authorName} · ${fmtAgo(note.createdAt)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(note.message, style: TextStyle(color: note.type == 'system' ? AppColors.textSecondary : AppColors.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Editor's "send back" message with quick reasons.
class _SendBackDialog extends StatefulWidget {
  const _SendBackDialog();

  @override
  State<_SendBackDialog> createState() => _SendBackDialogState();
}

class _SendBackDialogState extends State<_SendBackDialog> {
  final _text = TextEditingController();
  static const _quick = [
    'Please verify the facts and figures.',
    'Please upload more / better photos.',
    'Please edit for length and clarity.',
    'Please add a second source.',
    'Please check names and spellings.',
  ];

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _add(String s) {
    final t = _text.text.trim();
    _text.text = t.isEmpty ? s : '$t\n$s';
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Send back to reporter'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final q in _quick) ActionChip(label: Text(q), onPressed: () => _add(q))],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _text,
                  minLines: 3,
                  maxLines: 6,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(hintText: 'What needs to change?'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: _text.text.trim().isEmpty ? null : () => Navigator.pop(context, _text.text),
            child: const Text('Send back'),
          ),
        ],
      );
}
