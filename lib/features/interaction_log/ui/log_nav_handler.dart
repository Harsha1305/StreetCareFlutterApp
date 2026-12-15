import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/routes.dart';
import '../domain/log_nav.dart';

/// Maps a [LogNav] value returned by a form ViewModel to a go_router call.
/// The only place in the Interaction Log flow that turns navigation intent into routes.
void handleLogNav(BuildContext context, LogNav nav) {
  if (!context.mounted) return;
  switch (nav) {
    case StayOnStep():
      return;
    case ShowStep(:final step):
      context.go(Routes.logStep(step.number));
    case OpenPeopleList():
      context.go(Routes.logPeople);
    case OpenPersonForm(:final index):
      context.go(Routes.logPerson(index));
    case OpenConsent():
      context.go(Routes.logConsent);
    case ExitForm():
      context.go(Routes.logs);
  }
}
