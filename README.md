# StreetCare v2 (Flutter)

The StreetCare app for **Android and iOS**, rebuilt in Flutter for the v2.0 yellow-and-black design.
It follows `StreetCare_Architecture_Review.docx` and `StreetCareAndroid/docs/architecture/mvvm-v2.md`:

- **MVVM with Provider + ChangeNotifier**: Screen → ViewModel → repository interface → data source (DS) → Firebase.
- **go_router**: 4 tabs in a `StatefulShellRoute.indexedStack`, plus the full-screen Interaction Log flow.
- **Firebase**: the same project (`streetcare-d0f33`) and the same collections and field names as the Kotlin app.

## Status

| Area | State |
|---|---|
| App shell, 4 tabs, routes, sign-in redirects, theme | done |
| Interaction Log: `LogFormScreen` (7 step widgets), people list, person form (4 steps), consent, submit, submitted | done |
| Per-user draft in secure storage (`il_draft_json_<uid>`), resume dialog, cleared on submit / sign-out | done |
| Public logs (new + legacy collections, role badges, search, flag, paging), My Logs | done |
| Profile: Your Impact, edit name, change password, badges, sign out, delete account | done |
| Login (Google + email), How to Help, How-to videos (YouTube API via dio), Community | basic |
| Profile photo upload, Places autocomplete, notifications (FCM), l10n strings | TODO |

**Not compiled yet.** The code was written on a machine without the Flutter SDK.
A static script confirmed that every import resolves and every project type is imported.
Expect a few small fixes on the first `flutter analyze`.

## First-time setup

```bash
# 1. Generate the android/ and ios/ platform folders (keeps lib/ as is)
flutter create --org com.app --project-name streetcare --platforms=android,ios .

# 2. Connect the existing Firebase project (replaces the placeholder lib/firebase_options.dart
#    and adds google-services.json and GoogleService-Info.plist)
dart pub global activate flutterfire_cli
flutterfire configure --project=streetcare-d0f33

# 3. Dependencies, checks, tests
flutter pub get
flutter analyze
flutter test
```

Platform steps:

- **Android**:
  - Add the SHA-1 of the debug and release signing keys to the Firebase Android app, then download `google-services.json` again.
  - Set `minSdkVersion 23` (`flutter_secure_storage` and Google Sign-In need it).
- **iOS**:
  - Add the `REVERSED_CLIENT_ID` from `GoogleService-Info.plist` as a URL scheme in `ios/Runner/Info.plist`.
  - Set the deployment target to 13.0 or higher.
- **Font**: the theme uses **Inter**. Add it under `fonts:` in `pubspec.yaml`; without it, the system font is used.

## Running

Dev collections are the default, so a developer cannot write to prod by accident.

```bash
flutter run                                   # dev
flutter run --dart-define=INTERACTION_LOG_COLLECTION=InteractionLog \
            --dart-define=HELP_REQUEST_COLLECTION=HelpRequest \
            --dart-define=OUTREACH_COLLECTION=outreachEvents   # prod
```

| `--dart-define` | Default | Meaning |
|---|---|---|
| `INTERACTION_LOG_COLLECTION` | `InteractionLogDev` | Where new logs are written |
| `HELP_REQUEST_COLLECTION` | `HelpRequestDev` | One doc per person helped |
| `OUTREACH_COLLECTION` | `outreachEventsDev` | Community outreaches |
| `WRITE_PROPOSED_FIELDS` | `false` | Also write `timezone`, `locationDescription`, `otherSupport` and `createdAt`. Turn on only after `firestore.rules` allows them, or every submit is rejected. |
| `AUTO_APPROVE_LEADER_LOGS` | `false` | Chapter and Hub Leader logs are saved as `approved` |
| `YOUTUBE_API_KEY` | empty | How-to videos. Never commit the key. |

Remote Config keys (same as the Kotlin app):

- `clearFormOnWorkflowExit`: leaving the form discards the draft instead of saving it.
- `showILDraftResumeDialog`: show "Resume previous session?" when a saved draft exists.

## Layout

```text
lib/
  main.dart, firebase_options.dart (placeholder)
  app/
    app.dart                 MaterialApp.router; creates the GoRouter once
    di.dart                  MultiProvider: data sources, repositories, SessionViewModel
    router/routes.dart       every path
    router/app_router.dart   routes, redirects; each screen ViewModel is created in its route
    shell/app_shell.dart     bottom navigation (How to Help, Int. Log, Community, Profile)
  core/       view_model.dart (ViewModel<S> base), result/, config/, theme/, feature_flags/, firestore_parsing.dart
  shared/widgets/   ScQuestionScaffold + ScStepProgress, inputs, ScLogCard + role badges, dialogs
  features/
    auth/             domain (AppUser, UserRole, repositories) · data (GoogleSignInDS, FirebaseAuthDS, FirestoreUserDS)
                      · ui (LoginScreen, LoginViewModel)
    session/          SessionViewModel (signed-in user, role, router refresh, draft clean-up)
    interaction_log/
      domain/         InteractionLog, PersonInteraction, InteractionLogDraft, LogStep, LogStepRules, LogNav,
                      repository interfaces (InteractionLogRepository, LogDraftRepository, PublicLogRepository, MyLogRepository)
      data/           DTOs, FirestoreInteractionLogDS, FirestorePublicLogDS, FirestoreMyLogDS, SecureDraftDS, *RepositoryImpl
      ui/log_form/    LogFormScreen, LogFormViewModel, steps/ (WhenStep ... PerPersonStep)
      ui/people/      PeopleListScreen/ViewModel, PersonInteractionScreen/ViewModel
      ui/consent/     LogConsentScreen, LogConsentViewModel (submit)
      ui/submitted/   LogSubmittedScreen
      ui/public_logs/ PublicLogsScreen/ViewModel        ui/my_logs/ MyLogsScreen/ViewModel
    how_to_help/      ContentRepository, HowToHelpScreen/ViewModel, Start Now, What to Give
    videos/           YouTubeApiService (dio), VideoRepository, HowToVideosScreen/ViewModel
    community/        Event / HelpRequest / CommunityStats repositories, CommunityScreen/ViewModel
    profile/          ProfileScreen/ViewModel, Edit Profile, Change Password, Badges
test/         LogStepRules, draft JSON round trip, per-user draft key
firebase/     firestore.indexes.json, firestore.rules.proposed (NOT deployed)
```

## Routes

| Path | Screen |
|---|---|
| `/help`, `/help/start-now`, `/help/what-to-give`, `/help/videos` | How to Help tab |
| `/logs`, `/logs/mine` | Public logs, My Logs (signed in) |
| `/community` | Community tab |
| `/profile`, `/profile/edit`, `/profile/password`, `/profile/badges` | Profile tab |
| `/log/new?step=n` | `LogFormScreen`, question n of 7 (signed in) |
| `/log/new/people`, `/log/new/people/:index` (`new` or a number) | People list, person form |
| `/log/new/consent` | Share publicly + Submit |
| `/log/submitted` | "Completed!" |
| `/login?from=` | Sign in, then back to `from` |

Redirects: a signed-out user on `/log/new*`, `/logs/mine` or the profile edit pages goes to `/login?from=…`.
People, person and consent pages with no open draft go to `/log/new`.

## Rules of the architecture

- Widgets never import `cloud_firestore`, `firebase_auth` or `flutter_secure_storage`. Only `data/` does.
- A ViewModel depends on repository interfaces only. It exposes one immutable `state` and returns navigation as `LogNav` values; screens turn those into `context.go`.
- `LogDraftRepository` is the single owner of the in-progress log. The form, people, person and consent ViewModels all read and write it.
- **The draft belongs to one user.** It is stored under `il_draft_json_<uid>`, so another account on the same phone never sees it. It is:
  - saved on every Next / Skip / Previous / dot tap;
  - deleted on submit, Start Fresh, sign-out and account deletion;
  - released from memory when the account changes.
- `firestore.rules.proposed` is a proposal. Check it with the web team before deploying anything.
