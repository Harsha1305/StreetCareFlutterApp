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

  Future<void> load({required String languageCode}) async {
    final r = await _content.banner(spanish: languageCode == 'es');
    if (r case Success(:final value)) state = HowToHelpUiState(banner: value);
  }
}
