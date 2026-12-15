/// The 7 questions of the Interaction Log form, in order.
enum LogStep {
  when,
  contact,
  location,
  support,
  people,
  careItems,
  perPersonDetails;

  /// 1-based number shown as "Question n/7".
  int get number => index + 1;

  static const count = 7;

  static LogStep fromNumber(int n) => LogStep.values[(n.clamp(1, count)) - 1];

  LogStep? get next => index + 1 < values.length ? values[index + 1] : null;
  LogStep? get previous => index > 0 ? values[index - 1] : null;
}

enum StepStatus { empty, touched, valid, skipped }
