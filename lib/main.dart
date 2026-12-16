import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'env.dart';
import 'providers.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: NewsroomApp()));
}

final _navigatorKey = GlobalKey<NavigatorState>();

class NewsroomApp extends ConsumerWidget {
  const NewsroomApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // On sign-out (or an expired sign-in) close any open story screens.
    ref.listen(sessionProvider, (prev, next) {
      if (prev?.value != null && next.value == null) {
        _navigatorKey.currentState?.popUntil((r) => r.isFirst);
      }
    });
    final session = ref.watch(sessionProvider);
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: Env.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: session.when(
        loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (_, _) => const LoginScreen(),
        // A key per staff member resets the whole UI when someone else signs in.
        data: (s) => s == null ? const LoginScreen() : HomeShell(key: ValueKey(s.staff.id)),
      ),
    );
  }
}
