import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router/routes.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/sc_colors.dart';
import 'how_to_help_view_model.dart';

/// `/help`: banner plus 5 cards. Card 4 "Log Your Interaction" opens the form.
class HowToHelpScreen extends StatefulWidget {
  const HowToHelpScreen({super.key});

  @override
  State<HowToHelpScreen> createState() => _HowToHelpScreenState();
}

class _HowToHelpScreenState extends State<HowToHelpScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HowToHelpViewModel>().load(languageCode: Localizations.localeOf(context).languageCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    final banner = context.watch<HowToHelpViewModel>().state.banner;
    final cards = <(IconData, String, String, VoidCallback)>[
      (Icons.flag_outlined, 'Start Now', 'What to know before your first outreach.', () => context.go(Routes.startNow)),
      (Icons.backpack_outlined, 'What to Give', 'Items that help most, by season.', () => context.go(Routes.whatToGive)),
      (Icons.play_circle_outline, 'How-to Videos', 'Short videos on outreach and safety.', () => context.go(Routes.videos)),
      (Icons.edit_note, 'Log Your Interaction', 'Record who you helped in about 2 minutes.', () => context.go(Routes.logNew)),
      (Icons.favorite_border, 'Donate', 'Support StreetCare.', () => launchUrl(Uri.parse(AppConfig.donateUrl))),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('How to Help')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (banner != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: ScColors.yellow, borderRadius: BorderRadius.circular(16)),
              child: DefaultTextStyle(
                style: const TextStyle(color: Colors.black),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (banner.header.isNotEmpty)
                    Text(banner.header, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  if (banner.subHeader.isNotEmpty)
                    Text(banner.subHeader, style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(banner.body),
                ]),
              ),
            ),
          for (final (icon, title, body, onTap) in cards)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Icon(icon, color: ScColors.yellow, size: 30),
                title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(body),
                trailing: const Icon(Icons.chevron_right),
                onTap: onTap,
              ),
            ),
        ],
      ),
    );
  }
}
