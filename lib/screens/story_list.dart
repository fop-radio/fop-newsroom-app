import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'story_screen.dart';

class StoryList extends ConsumerWidget {
  const StoryList({super.key, required this.view});

  /// 'mine', 'review' or 'desk'.
  final String view;

  String get _emptyText => switch (view) {
        'review' => 'Nothing waiting for review on your desks.',
        'desk' => 'No stories on your desks yet.',
        _ => 'You have no stories yet.\nTap "New story" to start one.',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(storiesProvider(view));
    Future<void> reload() async {
      refreshStories(ref);
      await ref.read(storiesProvider(view).future).catchError((_) => <Article>[]);
    }

    return RefreshIndicator(
      onRefresh: reload,
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(storiesProvider(view))),
        data: (items) => items.isEmpty
            ? EmptyView(icon: view == 'review' ? Icons.inbox_outlined : Icons.article_outlined, text: _emptyText)
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _StoryCard(
                  article: items[i],
                  showAuthor: view != 'mine',
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => StoryScreen(articleId: items[i].id)),
                    );
                    if (context.mounted) refreshStories(ref);
                  },
                ),
              ),
      ),
    );
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({required this.article, required this.showAuthor, required this.onTap});
  final Article article;
  final bool showAuthor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = article;
    final meta = [
      if (a.deskCategory != null) a.deskCategory!,
      if (a.location != null) a.location!,
      if (showAuthor && a.authorName != null) a.authorName!,
    ].join(' · ');
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusChip(a.status),
                  if (a.embargoUntil != null && a.embargoUntil!.isAfter(DateTime.now())) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.schedule, size: 16, color: AppColors.orangeText),
                  ],
                  const Spacer(),
                  Text(fmtAgo(a.dateUpdated), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 8),
              Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(meta, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
