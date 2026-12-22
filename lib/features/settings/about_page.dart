import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/update/app_version.dart';
import '../../core/update/external_link.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'credits.dart';
import 'photo_credits_page.dart';

/// Licence files for what is bundled outside the pub packages, which Flutter's
/// licence page cannot find on its own.
const Map<String, String> kBundledLicenceAssets = <String, String>{
  'Astronomy Engine': 'native/astronomy/LICENSE',
  'Fraunces': 'assets/fonts/OFL-Fraunces.txt',
  'IBM Plex Mono': 'assets/fonts/OFL-IBMPlexMono.txt',
  'IBM Plex Sans': 'assets/fonts/OFL-IBMPlexSans.txt',
  'Noto Serif TC': 'assets/fonts/OFL-NotoSerifTC.txt',
};

bool _licencesRegistered = false;

/// Adds [kBundledLicenceAssets] to Flutter's [LicenseRegistry], once.
void registerBundledLicences() {
  if (_licencesRegistered) return;
  _licencesRegistered = true;
  LicenseRegistry.addLicense(bundledLicences);
}

Stream<LicenseEntry> bundledLicences() async* {
  for (final MapEntry<String, String> e in kBundledLicenceAssets.entries) {
    yield LicenseEntryWithLineBreaks(<String>[
      e.key,
    ], await rootBundle.loadString(e.value));
  }
}

/// App version and the credits for every data source, online service and
/// library, with a way into the full licence texts.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key, this.linkOpener = const ExternalLinkOpener()});

  final ExternalLinkOpener linkOpener;

  Future<void> _open(BuildContext context, String url) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String failed = AppLocalizations.of(context).aboutLinkFailed(url);
    if (!await linkOpener.openHttpsUrl(Uri.parse(url))) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle? muted = text.bodySmall?.copyWith(color: p.muted);
    final String version = AppVersion.current.displayString;

    Widget link(String label, String url) => TextButton(
      key: ValueKey<String>('credit-link-$label'),
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
      ),
      onPressed: () => unawaited(_open(context, url)),
      child: Text(label),
    );

    Widget credit(Credit c) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(c.name, style: text.titleSmall),
          const SizedBox(height: 2),
          Text(c.note(l10n), style: text.bodySmall),
          const SizedBox(height: 2),
          Text(
            c.licence == null
                ? l10n.aboutLicenceNotStated
                : l10n.aboutLicence(c.licence!),
            style: muted,
          ),
          for (final String url in c.urls) link(url, url),
          if (c.licenceUrl != null && !c.urls.contains(c.licenceUrl))
            link(c.licenceUrl!, c.licenceUrl!),
        ],
      ),
    );

    List<Widget> section(CreditGroup group, String title) => <Widget>[
      const SizedBox(height: 16),
      Text(title, style: text.titleMedium),
      const SizedBox(height: 4),
      for (final Credit c in kCredits.where(
        (Credit c) => c.group == group,
      )) ...<Widget>[
        Divider(color: p.rule, height: 1, thickness: AppTheme.hairline),
        credit(c),
      ],
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l10n.appTitle, style: text.titleLarge),
                const SizedBox(height: 2),
                Text(
                  l10n.aboutVersion(version),
                  key: const ValueKey<String>('aboutVersion'),
                  style: sn.figures(),
                ),
                const SizedBox(height: 8),
                Text(l10n.aboutIntro, style: muted),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const ValueKey<String>('aboutPackageLicences'),
                  onPressed: () {
                    registerBundledLicences();
                    showLicensePage(
                      context: context,
                      applicationName: l10n.appTitle,
                      applicationVersion: version,
                    );
                  },
                  child: Text(l10n.aboutPackageLicences),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const ValueKey<String>('aboutPhotoCredits'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext _) =>
                          PhotoCreditsPage(linkOpener: linkOpener),
                    ),
                  ),
                  child: Text(l10n.photoCreditsTitle),
                ),
                ...section(CreditGroup.data, l10n.aboutDataHeading),
                ...section(CreditGroup.online, l10n.aboutOnlineHeading),
                ...section(CreditGroup.software, l10n.aboutSoftwareHeading),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
