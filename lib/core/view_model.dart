import 'package:flutter/foundation.dart';

/// Base class for every ViewModel: a ChangeNotifier that exposes one immutable
/// UiState. Screens read `state` with `context.watch` and call public methods
/// for user actions. Navigation and dialogs are returned as values (for example
/// `LogNav`), so ViewModels stay free of BuildContext and are easy to unit test.
abstract class ViewModel<S> extends ChangeNotifier {
  ViewModel(this._state);

  S _state;
  bool _disposed = false;

  S get state => _state;

  @protected
  set state(S value) {
    _state = value;
    if (!_disposed) notifyListeners();
  }

  bool get isDisposed => _disposed;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
