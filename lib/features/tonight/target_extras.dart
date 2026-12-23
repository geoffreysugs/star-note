import 'package:material_ui/material_ui.dart';

import '../../core/content/target_notes.dart';
import '../../core/content/target_photos.dart';
import '../../core/content/tutorial.dart' show ContentLang;
import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/content/target_notes_scope.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/theme/red_light_filter.dart';

/// The story and the reference photo of a target, when it has them.
class TargetExtras extends StatelessWidget {
  const TargetExtras({required this.candidate, this.note, super.key});

  final CatalogCandidate candidate;
  final TargetNote? note;

  @override
  Widget build(BuildContext context) {
    final ContentLang lang = contentLangForLocale(
      Localizations.localeOf(context),
    );
    final String? story = note?.story?[lang];
    final String? photoKey = TargetPhoto.keyFor(
      messierNumber: candidate.messierNumber,
      bodyName: candidate.solarSystemBody?.name,
      catalogId: candidate.id,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (story != null) _Story(story),
        if (photoKey != null)
          _Photo(photoKey: photoKey, solarSystem: candidate.isSolarSystem),
      ],
    );
  }
}

class _Story extends StatelessWidget {
  const _Story(this.story);

  final String story;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      key: const ValueKey<String>('target-detail-story'),
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            AppLocalizations.of(context).targetStoryHeading,
            style: text.titleSmall?.copyWith(color: p.text),
          ),
          const SizedBox(height: 4),
          Text(story, style: text.bodyMedium?.copyWith(color: p.text)),
        ],
      ),
    );
  }
}

class _Photo extends StatefulWidget {
  const _Photo({required this.photoKey, required this.solarSystem});

  final String photoKey;
  final bool solarSystem;

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  Future<Map<String, TargetPhoto>>? _loading;

  @override
  void initState() {
    super.initState();
    if (TargetPhotos.cached == null) _loading = TargetPhotos.load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, TargetPhoto>>(
    future: _loading,
    initialData: TargetPhotos.cached,
    builder: (BuildContext context, snapshot) {
      final TargetPhoto? photo = snapshot.data?[widget.photoKey];
      if (photo == null) return const SizedBox.shrink();
      final AppLocalizations l10n = AppLocalizations.of(context);
      final Palette p = StarNoteTheme.of(context).palette;
      final TextStyle? muted = Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: p.muted);
      return Padding(
        key: const ValueKey<String>('target-detail-photo'),
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: p.rule),
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              padding: const EdgeInsets.all(1),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: AspectRatio(
                  aspectRatio: photo.width / photo.height,
                  child: RedLightFilter(
                    child: Image.asset(
                      photo.assetPath,
                      fit: BoxFit.contain,
                      semanticLabel: l10n.targetPhotoLabel,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.solarSystem
                  ? l10n.targetPhotoSolarCaveat
                  : l10n.targetPhotoDeepSkyCaveat,
              style: muted,
            ),
            const SizedBox(height: 2),
            Text(
              l10n.targetPhotoCredit(photo.author, photo.licence),
              key: const ValueKey<String>('target-detail-photo-credit'),
              style: muted,
            ),
          ],
        ),
      );
    },
  );
}
