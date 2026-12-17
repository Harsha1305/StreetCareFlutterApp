import '../../core/result/result.dart';
import '../../core/view_model.dart';
import 'content.dart';

class HowToHelpUiState {
  const HowToHelpUiState({this.banner});
  final HomeBanner? banner;
}

class HowToHelpViewModel extends ViewModel<HowToHelpUiState> {
  HowToHelpViewModel(this._content) : super(const HowToHelpUiState());
  final ContentRepository _content;

  /// Language of the banner that is shown or being loaded.
  String? _languageCode;

  /// Loads the banner for [languageCode]. Safe to call on every rebuild:
  /// it does nothing if that language is already loaded or loading.
  Future<void> load({required String languageCode}) async {
    if (languageCode == _languageCode) return;
    _languageCode = languageCode;

    final result = await _content.banner(spanish: languageCode == 'es');
    if (languageCode != _languageCode) return; // the language changed while loading

    switch (result) {
      case Success(:final value):
        state = HowToHelpUiState(banner: value);
      case Failure():
        // The banner is optional: hide it, and let the next call try again.
        _languageCode = null;
        state = const HowToHelpUiState();
    }
  }
}
