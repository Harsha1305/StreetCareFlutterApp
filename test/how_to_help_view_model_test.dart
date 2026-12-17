import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/core/result/result.dart';
import 'package:streetcare/features/how_to_help/content.dart';
import 'package:streetcare/features/how_to_help/how_to_help_view_model.dart';

class _FakeContent implements ContentRepository {
  final calls = <bool>[];
  final pending = <bool, Completer<Result<HomeBanner?>>>{};

  @override
  Future<Result<HomeBanner?>> banner({required bool spanish}) {
    calls.add(spanish);
    return (pending[spanish] = Completer()).future;
  }
}

HomeBanner _banner(String body) => HomeBanner(header: '', subHeader: '', body: body);

void main() {
  test('loads once per language', () async {
    final repo = _FakeContent();
    final vm = HowToHelpViewModel(repo);
    final f = vm.load(languageCode: 'en');
    vm.load(languageCode: 'en');
    repo.pending[false]!.complete(Success(_banner('hi')));
    await f;
    await vm.load(languageCode: 'en');
    expect(repo.calls, [false]);
    expect(vm.state.banner?.body, 'hi');
  });

  test('an older language response does not overwrite a newer one', () async {
    final repo = _FakeContent();
    final vm = HowToHelpViewModel(repo);
    final en = vm.load(languageCode: 'en');
    final es = vm.load(languageCode: 'es');
    repo.pending[true]!.complete(Success(_banner('hola')));
    await es;
    repo.pending[false]!.complete(Success(_banner('hi')));
    await en;
    expect(vm.state.banner?.body, 'hola');
  });

  test('a failure hides the banner and allows a retry', () async {
    final repo = _FakeContent();
    final vm = HowToHelpViewModel(repo);
    final f = vm.load(languageCode: 'en');
    repo.pending[false]!.complete(const Failure(AppFailure(FailureKind.network)));
    await f;
    expect(vm.state.banner, isNull);
    vm.load(languageCode: 'en');
    expect(repo.calls, [false, false]);
  });
}
