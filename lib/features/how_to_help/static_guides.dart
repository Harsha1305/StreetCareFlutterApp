import 'package:flutter/material.dart';

import '../../core/theme/sc_colors.dart';

/// Static guide pages. Text is a placeholder until it is moved to page_content
/// (the Kotlin Start Now "before" tab already reads page_content/start_now_before).
class _Guide extends StatelessWidget {
  const _Guide({required this.title, required this.sections});
  final String title;
  final List<(String, List<String>)> sections;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final (heading, points) in sections)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(heading,
                        style: const TextStyle(color: ScColors.yellow, fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    for (final p in points)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('•  '),
                          Expanded(child: Text(p)),
                        ]),
                      ),
                  ]),
                ),
              ),
          ],
        ),
      );
}

class StartNowScreen extends StatelessWidget {
  const StartNowScreen({super.key});

  @override
  Widget build(BuildContext context) => const _Guide(title: 'Start Now', sections: [
        ('Before', ['Pick a time and place; go with a friend if you can.', 'Pack water, snacks and hygiene items.']),
        ('During', ['Introduce yourself and ask before helping.', 'Respect privacy: no photos without consent.']),
        ('After', ['Log your interaction so others can follow up.', 'Note any further help people asked for.']),
      ]);
}

class WhatToGiveScreen extends StatelessWidget {
  const WhatToGiveScreen({super.key});

  @override
  Widget build(BuildContext context) => const _Guide(title: 'What to Give', sections: [
        ('Always useful', ['Water', 'Socks', 'Granola bars', 'Wet wipes']),
        ('Cold weather', ['Hand warmers', 'Gloves and hats', 'Blankets']),
        ('Hot weather', ['Electrolyte drinks', 'Sunscreen', 'Caps']),
      ]);
}
