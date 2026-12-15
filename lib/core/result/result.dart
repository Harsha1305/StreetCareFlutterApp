/// Result type returned by repositories, so ViewModels never catch Firebase exceptions.
sealed class Result<T> {
  const Result();
}

class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

class Failure<T> extends Result<T> {
  const Failure(this.failure);
  final AppFailure failure;
}

enum FailureKind { network, permission, notFound, cancelled, timeout, unknown }

class AppFailure {
  const AppFailure(this.kind, [this.message]);
  final FailureKind kind;
  final String? message;

  @override
  String toString() => 'AppFailure($kind, $message)';
}
