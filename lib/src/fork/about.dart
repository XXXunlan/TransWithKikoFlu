import 'package:flutter/material.dart';
import '../widgets/settings_section.dart';
import 'info.dart';

class ForkAbout extends StatelessWidget {
  const ForkAbout({super.key, required this.version, required this.openUrl});
  final String version;
  final ValueChanged<String> openUrl;

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionCard(
          child: SettingsListTile(
            icon: Icons.source_outlined,
            iconColor: primaryColor,
            title: ForkInfo.name,
            subtitle: 'KikoFlu fork · 2027-01-01 · iOS',
            trailing: const Icon(Icons.open_in_new),
            onTap: () => openUrl(ForkInfo.source),
          ),
        ),
        const SizedBox(height: 16),
        SettingsSectionCard(
          child: SettingsListTile(
            icon: Icons.description_outlined,
            iconColor: primaryColor,
            title: MaterialLocalizations.of(context).licensesPageTitle,
            subtitle: 'Flutter · whisper.cpp · ASMR Segmenter · ChickenRice',
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => showLicensePage(
              context: context,
              applicationName: ForkInfo.name,
              applicationVersion: version,
            ),
          ),
        ),
      ],
    );
  }
}
