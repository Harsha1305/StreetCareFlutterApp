import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streetcare/core/result/result.dart';
import 'package:streetcare/features/videos/how_to_videos_screen.dart';
import 'package:streetcare/features/videos/videos.dart';

class _Repo implements VideoRepository {
  final calls = <String, Completer<Result<List<Video>>>>{};
  int count = 0;

  @override
  Future<Result<List<Video>>> playlist(String playlistId) {
    count++;
    return (calls[playlistId] = Completer()).future;
  }
}

String _id(int i) => Playlist.all[i].id;

void main() {
  test('a slow older playlist does not replace the selected one', () async {
    final repo = _Repo();
    final vm = HowToVideosViewModel(repo);
    final first = vm.select(0);
    final second = vm.select(1);
    repo.calls[_id(1)]!.complete(const Success([Video(id: 'b', title: 'B')]));
    await second;
    repo.calls[_id(0)]!.complete(const Success([Video(id: 'a', title: 'A')]));
    await first;
    expect(vm.state.selected, 1);
    expect(vm.state.videos.single.id, 'b');
  });

  test('tapping the loaded playlist again does not reload it; after an error it does', () async {
    final repo = _Repo();
    final vm = HowToVideosViewModel(repo);
    var f = vm.select(0);
    repo.calls[_id(0)]!.complete(const Success([Video(id: 'a', title: 'A')]));
    await f;
    await vm.select(0);
    expect(repo.count, 1);

    f = vm.select(1);
    repo.calls[_id(1)]!.complete(const Failure(AppFailure(FailureKind.network)));
    await f;
    expect(vm.state.error, contains('connection'));
    vm.select(1);
    expect(repo.count, 3);
  });
}
