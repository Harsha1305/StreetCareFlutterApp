import 'log_step.dart';

/// Navigation result returned by the form ViewModels instead of calling
/// `context.go`. The screen maps each value to a go_router call, which keeps
/// the ViewModels unit-testable.
sealed class LogNav {
  const LogNav();
}

/// Validation failed; errors are in the state.
class StayOnStep extends LogNav {
  const StayOnStep();
}

class ShowStep extends LogNav {
  const ShowStep(this.step);
  final LogStep step;
}

class OpenPeopleList extends LogNav {
  const OpenPeopleList();
}

/// [index] null = add a new person.
class OpenPersonForm extends LogNav {
  const OpenPersonForm([this.index]);
  final int? index;
}

class OpenConsent extends LogNav {
  const OpenConsent();
}

class ExitForm extends LogNav {
  const ExitForm();
}
