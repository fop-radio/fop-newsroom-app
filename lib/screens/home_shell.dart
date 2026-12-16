import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models.dart';
import '../providers.dart';
import 'account_screen.dart';
import 'splash_admin_screen.dart';
import 'story_list.dart';
import 'story_screen.dart';
import 'ticker_admin_screen.dart';

class _Tab {
  const _Tab(this.label, this.icon, this.selectedIcon, this.body, {this.badge = 0, this.newStory = false});
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget body;
  final int badge;
  final bool newStory;
}

/// Main screen. The tabs depend on the staff member's role.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  List<_Tab> _tabs(Staff staff, Summary summary) {
    if (staff.isDj) {
      return const [
        _Tab('Pop-ups', Icons.campaign_outlined, Icons.campaign, SplashAdminScreen()),
        _Tab('Ticker', Icons.view_headline_outlined, Icons.view_headline, TickerAdminScreen()),
        _Tab('Account', Icons.person_outline, Icons.person, AccountScreen()),
      ];
    }
    return [
      if (staff.isEditor) ...[
        _Tab('Review', Icons.fact_check_outlined, Icons.fact_check, const StoryList(view: 'review'),
            badge: summary.reviewQueue, newStory: true),
        _Tab('My desks', Icons.dashboard_outlined, Icons.dashboard, const StoryList(view: 'desk'), newStory: true),
      ],
      _Tab('My stories', Icons.edit_note_outlined, Icons.edit_note, const StoryList(view: 'mine'),
          badge: summary.changesRequested, newStory: true),
      const _Tab('Account', Icons.person_outline, Icons.person, AccountScreen()),
    ];
  }

  String _title(Staff staff, _Tab tab) => switch (tab.label) {
        'Review' => 'Waiting for review',
        'My desks' => staff.categories.isEmpty ? 'My desks' : staff.categories.join(' · '),
        'Pop-ups' => 'Splash pop-ups',
        'Ticker' => 'News ticker',
        _ => tab.label,
      };

  @override
  Widget build(BuildContext context) {
    final staff = ref.watch(sessionProvider).value!.staff;
    final summary = staff.writesNews ? (ref.watch(summaryProvider).value ?? const Summary()) : const Summary();
    final tabs = _tabs(staff, summary);
    final index = _index.clamp(0, tabs.length - 1);
    final tab = tabs[index];

    return Scaffold(
      appBar: AppBar(title: Text(_title(staff, tab))),
      body: IndexedStack(index: index, children: [for (final t in tabs) t.body]),
      floatingActionButton: tab.newStory
          ? FloatingActionButton.extended(
              onPressed: () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const StoryScreen()));
                if (mounted) refreshStories(ref);
              },
              icon: const Icon(Icons.add),
              label: const Text('New story'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          if (staff.writesNews) ref.invalidate(summaryProvider);
        },
        destinations: [
          for (final t in tabs)
            NavigationDestination(
              icon: Badge(isLabelVisible: t.badge > 0, label: Text('${t.badge}'), child: Icon(t.icon)),
              selectedIcon: Badge(isLabelVisible: t.badge > 0, label: Text('${t.badge}'), child: Icon(t.selectedIcon)),
              label: t.label,
            ),
        ],
      ),
    );
  }
}
