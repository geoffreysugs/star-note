import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/astro/types.dart' show Body;
import '../../core/content/target_photos.dart';
import '../../core/plan/tonight_plan.dart';
import '../../core/update/external_link.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../tonight/tonight_format.dart';

/// Author, licence and source page of every bundled reference photo.
class PhotoCreditsPage extends StatefulWidget {
  const PhotoCreditsPage({
    super.key,
    this.linkOpener = const ExternalLinkOpener(),
  });

  final ExternalLinkOpener linkOpener;

  @override
  State<PhotoCreditsPage> createState() => _PhotoCreditsPageState();
}

class _PhotoCreditsPageState extends State<PhotoCreditsPage> {
  late final Future<Map<String, TargetPhoto>> _photos = TargetPhotos.load();

  Future<void> _open(String url) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String failed = AppLocalizations.of(context).aboutLinkFailed(url);
    if (!await widget.linkOpener.openHttpsUrl(Uri.parse(url))) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  String _name(String id) {
    for (final Body b in <Body>[Body.moon, ...Body.planets]) {
      if (b.name == id) {
        return TonightFormat.displayName(
          CatalogCandidate.fromBody(b),
          AppLocalizations.of(context),
          Localizations.localeOf(context),
        );
      }
    }
    return TargetPhoto.designationFor(id);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    Widget link(String url) => TextButton(
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
      ),
      onPressed: () => unawaited(_open(url)),
      child: Text(url),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.photoCreditsTitle)),
      body: FutureBuilder<Map<String, TargetPhoto>>(
        future: _photos,
        builder: (BuildContext context, snapshot) {
          final List<TargetPhoto> photos =
              snapshot.data?.values.toList() ?? const <TargetPhoto>[];
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            itemCount: photos.length + 1,
            itemBuilder: (BuildContext context, int index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(l10n.photoCreditsIntro, style: text.bodySmall),
                );
              }
              final TargetPhoto photo = photos[index - 1];
              return Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: p.rule)),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(_name(photo.id), style: text.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      l10n.targetPhotoCredit(photo.author, photo.licence),
                      style: text.bodySmall,
                    ),
                    link(photo.source),
                    if (photo.licenceUrl != null) link(photo.licenceUrl!),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
