import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../core/feature_flags/feature_flag_repository.dart';
import '../firebase_options.dart';
import '../features/auth/data/auth_data_sources.dart';
import '../features/auth/data/auth_repository_impl.dart';
import '../features/auth/data/user_repository_impl.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/community/data/community_repositories_impl.dart';
import '../features/community/domain/community.dart';
import '../features/how_to_help/content.dart';
import '../features/interaction_log/data/interaction_log_data_sources.dart';
import '../features/interaction_log/data/interaction_log_repositories_impl.dart';
import '../features/interaction_log/domain/log_repositories.dart';
import '../features/session/ui/session_view_model.dart';
import '../features/videos/videos.dart';

/// App-wide dependency graph (MultiProvider). Data sources and repositories are
/// plain `Provider`s (one instance each); the only app-wide ChangeNotifier is
/// [SessionViewModel]. Screen ViewModels are created per route in app_router.dart.
///
/// Tests replace any repository by overriding its Provider.
List<SingleChildWidget> appProviders() {
  final db = FirebaseFirestore.instance;
  return [
    // ---- core
    Provider<FeatureFlagRepository>(
      lazy: false,
      create: (_) => FeatureFlagRepositoryImpl(RemoteConfigDS(FirebaseRemoteConfig.instance))..refresh(),
    ),

    // ---- auth
    Provider<AuthRepository>(
      create: (_) => AuthRepositoryImpl(
        FirebaseAuthDS(FirebaseAuth.instance),
        GoogleSignInDS(GoogleSignIn(scopes: const ['email'], serverClientId: DefaultFirebaseOptions.googleServerClientId)),
      ),
    ),
    Provider<UserRepository>(create: (_) => UserRepositoryImpl(FirestoreUserDS(db))),

    // ---- interaction log
    Provider<LogDraftRepository>(
      create: (c) {
        final auth = c.read<AuthRepository>();
        return LogDraftRepositoryImpl(
          SecureDraftDS(const FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true))),
          () => auth.currentUser?.uid, // the draft is keyed by this uid: il_draft_json_<uid>
        );
      },
    ),
    Provider<InteractionLogRepository>(
      create: (_) => InteractionLogRepositoryImpl(FirestoreInteractionLogDS(db)),
    ),
    Provider<PublicLogRepository>(
      create: (c) => PublicLogRepositoryImpl(FirestorePublicLogDS(db), c.read<UserRepository>()),
    ),
    Provider<MyLogRepository>(create: (_) => MyLogRepositoryImpl(FirestoreMyLogDS(db))),

    // ---- how to help, videos, community
    Provider<ContentRepository>(create: (_) => ContentRepositoryImpl(FirestoreContentDS(db))),
    Provider<VideoRepository>(
      create: (_) => VideoRepositoryImpl(YouTubeApiService(Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
      )))),
    ),
    Provider<FirestoreCommunityDS>(create: (_) => FirestoreCommunityDS(db)),
    Provider<EventRepository>(create: (c) => EventRepositoryImpl(c.read<FirestoreCommunityDS>())),
    Provider<HelpRequestRepository>(create: (c) => HelpRequestRepositoryImpl(c.read<FirestoreCommunityDS>())),
    Provider<CommunityStatsRepository>(
      create: (c) => CommunityStatsRepositoryImpl(c.read<FirestoreCommunityDS>()),
    ),

    // ---- session (router refreshListenable)
    ChangeNotifierProvider<SessionViewModel>(
      lazy: false,
      create: (c) => SessionViewModel(
        c.read<AuthRepository>(),
        c.read<UserRepository>(),
        c.read<LogDraftRepository>(),
      ),
    ),
  ];
}

/// Wraps [child] in every app-wide provider.
Widget withAppProviders({required Widget child}) => MultiProvider(providers: appProviders(), child: child);
