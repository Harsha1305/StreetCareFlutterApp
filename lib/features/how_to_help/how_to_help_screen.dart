import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router/routes.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/sc_colors.dart';
import 'content.dart';
import 'how_to_help_view_model.dart';

/// `/help`: banner plus 5 cards. Card 4 "Log Your Interaction" opens the form.
class HowToHelpScreen extends StatefulWidget {
  const HowToHelpScreen({super.key});

  @override
  State<HowToHelpScreen> createState() => _HowToHelpScreenState();
}

class _HowToHelpScreenState extends State<HowToHelpScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs on first build and again when the app language changes.
    context.read<HowToHelpViewModel>().load(languageCode: Localizations.localeOf(context).languageCode);
  }

  Future<void> _openDonate() async {
    bool opened;
    try {
      opened = await launchUrl(Uri.parse(AppConfig.donateUrl), mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not open the donation page. Please try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final banner = context.watch<HowToHelpViewModel>().state.banner;
    return Scaffold(
      appBar: AppBar(title: const Text('How to Help')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (banner != null) _BannerCard(banner),
          _HelpCard(Icons.flag_outlined, 'Start Now', 'What to know before your first outreach.',
              () => context.go(Routes.startNow)),
          _HelpCard(Icons.backpack_outlined, 'What to Give', 'Items that help most, by season.',
              () => context.go(Routes.whatToGive)),
          _HelpCard(Icons.play_circle_outline, 'How-to Videos', 'Short videos on outreach and safety.',
              () => context.go(Routes.videos)),
          _HelpCard(Icons.edit_note, 'Log Your Interaction', 'Record who you helped in about 2 minutes.',
              () => context.go(Routes.logNew)),
          _HelpCard(Icons.favorite_border, 'Donate', 'Support StreetCare.', _openDonate),
        ],
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard(this.banner);
  final HomeBanner banner;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: ScColors.yellow, borderRadius: BorderRadius.circular(16)),
        child: DefaultTextStyle(
          style: const TextStyle(color: Colors.black),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (banner.header.isNotEmpty)
              Text(banner.header, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            if (banner.subHeader.isNotEmpty) Text(banner.subHeader, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(banner.body),
          ]),
        ),
      );
}

class _HelpCard extends StatelessWidget {
  const _HelpCard(this.icon, this.title, this.subtitle, this.onTap);
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Icon(icon, color: ScColors.yellow, size: 30),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}
