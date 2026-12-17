import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/feature_flags/feature_flag_repository.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/ui/login_screen.dart';
import '../../features/auth/ui/login_view_model.dart';
import '../../features/community/domain/community.dart';
import '../../features/community/ui/community_screen.dart';
import '../../features/community/ui/community_view_model.dart';
import '../../features/how_to_help/content.dart';
import '../../features/how_to_help/how_to_help_screen.dart';
import '../../features/how_to_help/how_to_help_view_model.dart';
import '../../features/how_to_help/static_guides.dart';
import '../../features/interaction_log/domain/log_repositories.dart';
import '../../features/interaction_log/domain/log_step.dart';
import '../../features/interaction_log/ui/consent/log_consent_screen.dart';
import '../../features/interaction_log/ui/consent/log_consent_view_model.dart';
import '../../features/interaction_log/ui/log_form/log_form_screen.dart';
import '../../features/interaction_log/ui/log_form/log_form_view_model.dart';
import '../../features/interaction_log/ui/my_logs/my_logs_screen.dart';
import '../../features/interaction_log/ui/my_logs/my_logs_view_model.dart';
import '../../features/interaction_log/ui/people/people_list_screen.dart';
import '../../features/interaction_log/ui/people/people_list_view_model.dart';
import '../../features/interaction_log/ui/people/person_interaction_screen.dart';
import '../../features/interaction_log/ui/people/person_interaction_view_model.dart';
import '../../features/interaction_log/ui/public_logs/public_logs_screen.dart';
import '../../features/interaction_log/ui/public_logs/public_logs_view_model.dart';
import '../../features/interaction_log/ui/submitted/log_submitted_screen.dart';
import '../../features/profile/profile_screens.dart';
import '../../features/profile/profile_view_models.dart';
import '../../features/session/ui/session_view_model.dart';
import '../../features/videos/how_to_videos_screen.dart';
import '../../features/videos/videos.dart';
import '../shell/app_shell.dart';
import 'routes.dart';

/// go_router setup: 4 tabs in a StatefulShellRoute.indexedStack, full-screen
/// Interaction Log flow above it, and sign-in redirects driven by [SessionViewModel].
///
/// Each screen ViewModel is created by a ChangeNotifierProvider in its route
/// builder, so it lives exactly as long as its page.
class AppRouter {
  const AppRouter._();

  static final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  static GoRouter create(SessionViewModel session, LogDraftRepository drafts) {
    // Shorthand: a page with its own ViewModel.
    Widget withVm<T extends ChangeNotifier>(T Function(BuildContext c) create, Widget child) =>
        ChangeNotifierProvider<T>(create: create, child: child);

    return GoRouter(
      navigatorKey: _rootKey,
      initialLocation: Routes.help,
      refreshListenable: session,
      redirect: (context, state) {
        final path = state.uri.path;
        if (session.isLoading) return null; // re-evaluated when the session resolves
        if (!session.isSignedIn && Routes.needsSignIn(path)) return Routes.loginFrom(state.uri.toString());
        if (session.isSignedIn && path == Routes.login) {
          return state.uri.queryParameters['from'] ?? Routes.profile;
        }
        // People / person / consent need an open flow; deep links start at the form.
        final inFlow = path.startsWith(Routes.logPeople) || path == Routes.logConsent;
        if (inFlow && drafts.current == null) return Routes.logNew;
        return null;
      },
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(shell: shell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(
                path: Routes.help,
                builder: (_, __) => withVm((c) => HowToHelpViewModel(c.read<ContentRepository>()), const HowToHelpScreen()),
                routes: [
                  GoRoute(path: 'start-now', builder: (_, __) => const StartNowScreen()),
                  GoRoute(path: 'what-to-give', builder: (_, __) => const WhatToGiveScreen()),
                  GoRoute(
                    path: 'videos',
                    builder: (_, __) =>
                        withVm((c) => HowToVideosViewModel(c.read<VideoRepository>()), const HowToVideosScreen()),
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: Routes.logs,
                builder: (_, __) => withVm(
                  (c) => PublicLogsViewModel(c.read<PublicLogRepository>(), () => session.user),
                  const PublicLogsScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'mine',
                    builder: (_, __) => withVm(
                      (c) => MyLogsViewModel(c.read<MyLogRepository>(), () => session.user),
                      const MyLogsScreen(),
                    ),
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: Routes.community,
                builder: (_, __) => withVm(
                  (c) => CommunityViewModel(
                    c.read<EventRepository>(),
                    c.read<HelpRequestRepository>(),
                    c.read<CommunityStatsRepository>(),
                  ),
                  const CommunityScreen(),
                ),
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, __) => withVm(
                  (c) => ProfileViewModel(
                    session,
                    c.read<UserRepository>(),
                    c.read<MyLogRepository>(),
                    c.read<AuthRepository>(),
                    c.read<LogDraftRepository>(),
                  ),
                  const ProfileScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, __) => withVm(
                      (c) => EditProfileViewModel(session, c.read<UserRepository>()),
                      const EditProfileScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'password',
                    builder: (_, __) => withVm(
                      (c) => ChangePasswordViewModel(c.read<AuthRepository>()),
                      const ChangePasswordScreen(),
                    ),
                  ),
                  GoRoute(path: 'badges', builder: (_, __) => const BadgesScreen()),
                ],
              ),
            ]),
          ],
        ),

        // ---- Interaction Log flow (full screen, above the bottom bar)
        GoRoute(
          parentNavigatorKey: _rootKey,
          path: Routes.logNew,
          builder: (_, state) => withVm(
            (c) => LogFormViewModel(c.read<LogDraftRepository>(), c.read<FeatureFlagRepository>(), () => session.user),
            LogFormScreen(requestedStep: _stepFrom(state.uri.queryParameters['step'])),
          ),
          routes: [
            GoRoute(
              parentNavigatorKey: _rootKey,
              path: 'people',
              builder: (_, __) =>
                  withVm((c) => PeopleListViewModel(c.read<LogDraftRepository>()), const PeopleListScreen()),
              routes: [
                GoRoute(
                  parentNavigatorKey: _rootKey,
                  path: ':index',
                  builder: (_, state) {
                    final index = int.tryParse(state.pathParameters['index'] ?? ''); // 'new' -> null
                    return withVm(
                      (c) => PersonInteractionViewModel(c.read<LogDraftRepository>(), index),
                      PersonInteractionScreen(key: ValueKey('person-${index ?? 'new'}')),
                    );
                  },
                ),
              ],
            ),
            GoRoute(
              parentNavigatorKey: _rootKey,
              path: 'consent',
              builder: (_, __) => withVm(
                (c) => LogConsentViewModel(
                  c.read<LogDraftRepository>(),
                  c.read<InteractionLogRepository>(),
                  () => session.user,
                ),
                const LogConsentScreen(),
              ),
            ),
          ],
        ),
        GoRoute(
          parentNavigatorKey: _rootKey,
          path: Routes.logSubmitted,
          builder: (_, state) => LogSubmittedScreen(queued: state.uri.queryParameters['queued'] == '1'),
        ),
        GoRoute(
          parentNavigatorKey: _rootKey,
          path: Routes.login,
          builder: (_, state) => withVm(
            (c) => LoginViewModel(c.read<AuthRepository>(), c.read<UserRepository>()),
            LoginScreen(
              from: state.uri.queryParameters['from'],
              startInSignUp: state.uri.queryParameters['mode'] == 'signup',
            ),
          ),
        ),
      ],
    );
  }

  static LogStep? _stepFrom(String? raw) {
    final n = int.tryParse(raw ?? '');
    return n == null ? null : LogStep.fromNumber(n);
  }
}
