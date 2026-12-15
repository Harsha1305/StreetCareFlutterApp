import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/result/result.dart';
import '../../core/theme/sc_colors.dart';
import '../../core/view_model.dart';
import '../../shared/widgets/sc_dialogs.dart';
import 'videos.dart';

class HowToVideosUiState {
  const HowToVideosUiState({this.selected = 0, this.videos = const [], this.isLoading = false, this.error});
  final int selected;
  final List<Video> videos;
  final bool isLoading;
  final String? error;
}

class HowToVideosViewModel extends ViewModel<HowToVideosUiState> {
  HowToVideosViewModel(this._repo) : super(const HowToVideosUiState());
  final VideoRepository _repo;

  Future<void> select(int index) async {
    state = HowToVideosUiState(selected: index, isLoading: true);
    final r = await _repo.playlist(Playlist.all[index].id);
    if (state.selected != index) return; // user switched playlists meanwhile
    state = switch (r) {
      Success(:final value) => HowToVideosUiState(selected: index, videos: value),
      Failure() => HowToVideosUiState(selected: index, error: "Couldn't load videos."),
    };
  }
}

/// `/help/videos`: the 5 StreetCare playlists; tapping a video opens YouTube.
class HowToVideosScreen extends StatefulWidget {
  const HowToVideosScreen({super.key});

  @override
  State<HowToVideosScreen> createState() => _HowToVideosScreenState();
}

class _HowToVideosScreenState extends State<HowToVideosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<HowToVideosViewModel>().select(0));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HowToVideosViewModel>();
    final s = vm.state;
    return Scaffold(
      appBar: AppBar(title: const Text('How-to Videos')),
      body: Column(children: [
        SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: Playlist.all.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(Playlist.all[i].title),
              selected: s.selected == i,
              onSelected: (_) => vm.select(i),
            ),
          ),
        ),
        Expanded(
          child: s.isLoading
              ? const Center(child: CircularProgressIndicator())
              : s.error != null
                  ? ScEmptyState(message: s.error!, icon: Icons.wifi_off)
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        for (final v in s.videos)
                          Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => launchUrl(v.watchUrl, mode: LaunchMode.externalApplication),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                if (v.thumbnailUrl != null)
                                  AspectRatio(
                                    aspectRatio: 16 / 9,
                                    child: Image.network(v.thumbnailUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => const ColoredBox(color: ScColors.screen)),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(v.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                                ),
                              ]),
                            ),
                          ),
                      ],
                    ),
        ),
      ]),
    );
  }
}
