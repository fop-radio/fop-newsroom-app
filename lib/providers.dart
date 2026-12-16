import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'models.dart';

class Session {
  const Session(this.token, this.staff);
  final String token;
  final Staff staff;
}

const _kToken = 'newsroom.token';
const _kStaff = 'newsroom.staff';

/// Signed-in staff member (null = signed out). Restored from the device on start.
class SessionNotifier extends AsyncNotifier<Session?> {
  @override
  Future<Session?> build() async {
    Api.onUnauthorized = () {
      if (state.value != null) signOut();
    };
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kToken);
    if (token == null) return null;
    Staff? cached;
    try {
      cached = Staff.fromJson(jsonDecode(prefs.getString(_kStaff) ?? '{}') as Map<String, dynamic>);
    } catch (_) {}
    try {
      final me = await Api(token).get('/me') as Map<String, dynamic>;
      final staff = Staff.fromJson(me['staff'] as Map<String, dynamic>);
      await prefs.setString(_kStaff, jsonEncode(staff.toJson()));
      return Session(token, staff);
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 403) {
        await prefs.remove(_kToken);
        return null;
      }
      // Offline: keep the cached profile so the app still opens.
      return cached != null && cached.id != 0 ? Session(token, cached) : null;
    }
  }

  Future<void> signIn(String staffNumber, String pin) async {
    final r = await Api(null).post('/auth/login', {'staff_number': staffNumber.trim(), 'pin': pin.trim()}) as Map<String, dynamic>;
    final token = r['token'].toString();
    final staff = Staff.fromJson(r['staff'] as Map<String, dynamic>);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    await prefs.setString(_kStaff, jsonEncode(staff.toJson()));
    state = AsyncData(Session(token, staff));
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kStaff);
    state = const AsyncData(null);
  }
}

final sessionProvider = AsyncNotifierProvider<SessionNotifier, Session?>(SessionNotifier.new);

final apiProvider = Provider<Api>((ref) => Api(ref.watch(sessionProvider).value?.token));

final configProvider = FutureProvider<NewsroomConfig>((ref) async {
  try {
    final j = await Api(null).get('/config') as Map<String, dynamic>;
    return NewsroomConfig.fromJson(j);
  } catch (_) {
    return NewsroomConfig.fallback;
  }
});

final summaryProvider = FutureProvider<Summary>((ref) async {
  final j = await ref.watch(apiProvider).get('/summary') as Map<String, dynamic>;
  return Summary.fromJson(j);
});

/// Story lists: 'mine', 'review' (editor queue) or 'desk' (editor's desks).
final storiesProvider = FutureProvider.family<List<Article>, String>((ref, view) async {
  final j = await ref.watch(apiProvider).get('/articles', query: {'view': view}) as Map<String, dynamic>;
  return (j['items'] as List).map((e) => Article.fromJson(e as Map<String, dynamic>)).toList();
});

final splashProvider = FutureProvider<List<SplashItem>>((ref) async {
  final j = await ref.watch(apiProvider).get('/splash') as Map<String, dynamic>;
  return (j['items'] as List).map((e) => SplashItem.fromJson(e as Map<String, dynamic>)).toList();
});

final tickerProvider = FutureProvider<List<TickerItem>>((ref) async {
  final j = await ref.watch(apiProvider).get('/ticker') as Map<String, dynamic>;
  return (j['items'] as List).map((e) => TickerItem.fromJson(e as Map<String, dynamic>)).toList();
});

/// Refreshes every story list and the counters after a change.
void refreshStories(WidgetRef ref) {
  ref.invalidate(storiesProvider);
  ref.invalidate(summaryProvider);
}
