import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/theme/sc_theme.dart';
import '../features/interaction_log/domain/log_repositories.dart';
import '../features/session/ui/session_view_model.dart';
import 'di.dart';
import 'router/app_router.dart';

class StreetCareApp extends StatelessWidget {
  const StreetCareApp({super.key});

  @override
  Widget build(BuildContext context) => withAppProviders(child: const _RouterHost());
}

/// Creates the GoRouter once, after the providers exist.
class _RouterHost extends StatefulWidget {
  const _RouterHost();

  @override
  State<_RouterHost> createState() => _RouterHostState();
}

class _RouterHostState extends State<_RouterHost> {
  late final GoRouter _router =
      AppRouter.create(context.read<SessionViewModel>(), context.read<LogDraftRepository>());

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'StreetCare',
      debugShowCheckedModeBanner: false,
      theme: ScTheme.dark,
      darkTheme: ScTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: _router,
      supportedLocales: const [Locale('en'), Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
