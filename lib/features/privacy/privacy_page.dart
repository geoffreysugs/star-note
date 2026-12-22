import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/privacy/privacy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../account/account_controller.dart';
import 'privacy_controller.dart';
import 'share_list_dialog.dart';
import 'share_list_picker.dart';

/// Privacy settings, plain-language privacy notice, and imported shared lists.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key, this.fileReader, this.filePicker});

  /// Optional file reader override for testing list import.
  final SharedListFileReader? fileReader;

  /// Optional native file picker override for testing list import.
  final SharedListFilePicker? filePicker;

  static const double _maxColumnWidth = 680;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PrivacyController controller = PrivacyScope.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        final PrivacySettings settings = controller.settings;
        final List<ImportedSharedList> imported = controller.importedLists;
        final FuzzedCoordinates sample = CoordinateFuzzer.fuzz(
          latitudeDeg: 25.0330,
          longitudeDeg: 121.5654,
          elevationM: 42,
          precision: settings.effectiveSyncPrecision,
        );
        final String sampleFrom = formatPrivacyCoordinates(
          25.0330,
          121.5654,
          CoordinatePrecision.exact,
        );
        final String sampleTo = formatPrivacyCoordinates(
          sample.latitudeDeg,
          sample.longitudeDeg,
          sample.precision,
        );

        final bool showSync = AccountScope.showsEntries(context);
        return Scaffold(
          appBar: AppBar(title: Text(l10n.privacyTitle)),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxColumnWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Section 1: Location privacy & coordinate fuzzing
                    _SectionHeading(label: l10n.privacyLocationHeading),
                    const SizedBox(height: 8),
                    Container(
                      key: const ValueKey<String>('privacy-sync-section'),
                      decoration: BoxDecoration(
                        color: p.surface,
                        border: Border.all(color: p.rule),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppTheme.radius),
                        ),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (showSync) ...<Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    l10n.privacySyncFuzzTitle,
                                    style: tt.titleSmall,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Switch(
                                  key: const ValueKey<String>(
                                    'privacy-sync-fuzz-switch',
                                  ),
                                  value: settings.fuzzSyncCoordinates,
                                  onChanged: (bool value) => unawaited(
                                    controller.setFuzzSyncCoordinates(value),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(l10n.privacySyncFuzzDesc, style: tt.bodySmall),
                            if (settings.fuzzSyncCoordinates) ...<Widget>[
                              const SizedBox(height: 12),
                              Text(
                                l10n.privacySyncPrecisionLabel,
                                style: tt.labelMedium?.copyWith(color: p.muted),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: <Widget>[
                                  for (final CoordinatePrecision precision
                                      in const <CoordinatePrecision>[
                                        CoordinatePrecision.approx50km,
                                        CoordinatePrecision.approx10km,
                                        CoordinatePrecision.approx1km,
                                        CoordinatePrecision.exact,
                                      ])
                                    _ChoiceChip(
                                      key: ValueKey<String>(
                                        'privacy-sync-precision-${precision.name}',
                                      ),
                                      label: precisionLabel(precision, l10n),
                                      selected:
                                          settings.syncCoordinatePrecision ==
                                          precision,
                                      onTap: () => unawaited(
                                        controller.setSyncCoordinatePrecision(
                                          precision,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                l10n.privacySyncPrecisionReuploadHint,
                                key: const ValueKey<String>(
                                  'privacy-reupload-hint',
                                ),
                                style: tt.bodySmall?.copyWith(color: p.muted),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Text(
                              l10n.privacyFuzzPreviewLabel(
                                sampleFrom,
                                sampleTo,
                              ),
                              key: const ValueKey<String>(
                                'privacy-fuzz-preview',
                              ),
                              style: sn.figures(size: 12, muted: true),
                            ),
                            const SizedBox(height: 14),
                            Divider(height: 1, thickness: 1, color: p.rule),
                            const SizedBox(height: 14),
                          ],
                          Text(
                            l10n.privacyShareDefaultLabel,
                            style: tt.labelMedium?.copyWith(color: p.muted),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              for (final ShareLocationPrivacy mode
                                  in ShareLocationPrivacy.values)
                                _ChoiceChip(
                                  key: ValueKey<String>(
                                    'privacy-share-default-${mode.name}',
                                  ),
                                  label: sharePrivacyLabel(mode, l10n),
                                  selected:
                                      settings.shareLocationPrivacy == mode,
                                  onTap: () => unawaited(
                                    controller.setShareLocationPrivacy(mode),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Section 2: Plain-language privacy notice
                    _SectionHeading(label: l10n.privacyNoticeHeading),
                    const SizedBox(height: 8),
                    Container(
                      key: const ValueKey<String>('privacy-notice-section'),
                      decoration: BoxDecoration(
                        color: p.surface,
                        border: Border.all(color: p.rule),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppTheme.radius),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _NoticeRow(
                            title: l10n.privacyNoticeLocalTitle,
                            body: l10n.privacyNoticeLocalBody,
                          ),
                          Divider(height: 1, thickness: 1, color: p.rule),
                          _NoticeRow(
                            title: l10n.privacyNoticeSitesTitle,
                            body: showSync
                                ? l10n.privacyNoticeSitesBody
                                : l10n.privacyNoticeSitesBodyLocal,
                          ),
                          Divider(height: 1, thickness: 1, color: p.rule),
                          _NoticeRow(
                            title: l10n.privacyNoticePhotosTitle,
                            body: showSync
                                ? l10n.privacyNoticePhotosBody
                                : l10n.privacyNoticePhotosBodyLocal,
                          ),
                          Divider(height: 1, thickness: 1, color: p.rule),
                          _NoticeRow(
                            title: l10n.privacyNoticeNetworkTitle,
                            body: showSync
                                ? l10n.privacyNoticeNetworkBody
                                : l10n.privacyNoticeNetworkBodyLocal,
                          ),
                          Divider(height: 1, thickness: 1, color: p.rule),
                          _NoticeRow(
                            title: showSync
                                ? l10n.privacyNoticeKeysTitle
                                : l10n.privacyNoticeKeysTitleLocal,
                            body: showSync
                                ? l10n.privacyNoticeKeysBody
                                : l10n.privacyNoticeKeysBodyLocal,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Section 3: Imported shared lists
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        _SectionHeading(label: l10n.privacyImportedHeading),
                        OutlinedButton(
                          key: const ValueKey<String>('privacy-import-button'),
                          onPressed: () => unawaited(
                            showImportSharedListDialog(
                              context,
                              fileReader: fileReader,
                              filePicker: filePicker,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: p.rule),
                            foregroundColor: p.text,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: const Size(0, 36),
                          ),
                          child: Text(l10n.importListButton),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (imported.isEmpty)
                      Container(
                        decoration: BoxDecoration(
                          color: p.surface,
                          border: Border.all(color: p.rule),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(AppTheme.radius),
                          ),
                        ),
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          l10n.privacyImportedEmpty,
                          style: tt.bodySmall,
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: p.surface,
                          border: Border.all(color: p.rule),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(AppTheme.radius),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            for (
                              int i = 0;
                              i < imported.length;
                              i++
                            ) ...<Widget>[
                              if (i > 0)
                                Divider(height: 1, thickness: 1, color: p.rule),
                              _ImportedListRow(
                                entry: imported[i],
                                onOpen: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (BuildContext _) =>
                                        SharedListDetailPage(
                                          entry: imported[i],
                                        ),
                                  ),
                                ),
                                onDelete: () => unawaited(
                                  controller.removeImportedList(imported[i].id),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Formats decimal coordinates for display with appropriate decimal places.
String formatPrivacyCoordinates(
  double latitudeDeg,
  double longitudeDeg,
  CoordinatePrecision precision,
) {
  final int decimals = precision.decimals;
  final String ns = latitudeDeg >= 0 ? 'N' : 'S';
  final String ew = longitudeDeg >= 0 ? 'E' : 'W';
  final String lat = latitudeDeg.abs().toStringAsFixed(decimals);
  final String lon = longitudeDeg.abs().toStringAsFixed(decimals);
  return '$lat°$ns, $lon°$ew';
}

/// Localized label for a [CoordinatePrecision].
String precisionLabel(CoordinatePrecision precision, AppLocalizations l10n) =>
    switch (precision) {
      CoordinatePrecision.exact => l10n.privacyPrecisionExact,
      CoordinatePrecision.approx1km => l10n.privacyPrecisionApprox1km,
      CoordinatePrecision.approx10km => l10n.privacyPrecisionApprox10km,
      CoordinatePrecision.approx50km => l10n.privacyPrecisionApprox50km,
    };

/// Localized label for a [ShareLocationPrivacy].
String sharePrivacyLabel(ShareLocationPrivacy mode, AppLocalizations l10n) =>
    switch (mode) {
      ShareLocationPrivacy.omit => l10n.privacyShareOmit,
      ShareLocationPrivacy.approx50km => l10n.privacyPrecisionApprox50km,
      ShareLocationPrivacy.approx10km => l10n.privacyPrecisionApprox10km,
      ShareLocationPrivacy.approx1km => l10n.privacyPrecisionApprox1km,
      ShareLocationPrivacy.exact => l10n.privacyPrecisionExact,
    };

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    final Palette p = StarNoteTheme.of(context).palette;
    return Text(label, style: tt.labelLarge?.copyWith(color: p.muted));
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? p.accent.withValues(alpha: 0.14) : p.background,
          border: Border.all(color: selected ? p.accent : p.rule),
          borderRadius: const BorderRadius.all(
            Radius.circular(AppTheme.radius),
          ),
        ),
        child: Text(
          label,
          style: tt.labelMedium?.copyWith(color: selected ? p.accent : p.text),
        ),
      ),
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: tt.titleSmall),
          const SizedBox(height: 4),
          Text(body, style: tt.bodySmall),
        ],
      ),
    );
  }
}

class _ImportedListRow extends StatelessWidget {
  const _ImportedListRow({
    required this.entry,
    required this.onOpen,
    required this.onDelete,
  });

  final ImportedSharedList entry;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final SharedObservingList list = entry.list;

    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(list.title, style: tt.titleSmall),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 10,
                    runSpacing: 2,
                    children: <Widget>[
                      Text(
                        l10n.privacyImportedCount(list.items.length),
                        style: sn.figures(size: 12, muted: true),
                      ),
                      if (list.eveningDateIso != null)
                        Text(
                          list.eveningDateIso!,
                          style: sn.figures(size: 12, muted: true),
                        ),
                      Text(
                        sharePrivacyLabel(list.locationPrivacy, l10n),
                        style: tt.bodySmall?.copyWith(color: p.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              key: ValueKey<String>('privacy-delete-${entry.id}'),
              tooltip: l10n.privacyDeleteImportedTooltip,
              onPressed: onDelete,
              icon: Icon(Icons.close, size: 18, color: p.muted),
            ),
          ],
        ),
      ),
    );
  }
}
