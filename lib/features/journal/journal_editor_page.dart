import 'dart:async' show unawaited;
import 'dart:io' show File, FileSystemException;
import 'dart:typed_data' show Uint8List;

import 'package:material_ui/material_ui.dart';

import '../../core/ai/ai.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/journal/journal.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/theme/red_light_filter.dart';
import '../ai/ai_controller.dart';
import '../ai/ai_settings_page.dart';
import '../ai/journal_tidy_page.dart';
import '../equipment/equipment_controller.dart';
import 'journal_controller.dart';
import 'journal_format.dart';
import 'journal_media.dart';
import 'journal_sketch_page.dart';

/// Edits one journal entry: time, seeing/transparency ratings, sky
/// brightness (advanced), notes and local photos. The recorded snapshot
/// (site, equipment, Moon, weather) is shown read-only.
class JournalEditorPage extends StatefulWidget {
  const JournalEditorPage({required this.entryId, super.key});

  final String entryId;

  @override
  State<JournalEditorPage> createState() => _JournalEditorPageState();
}

class _JournalEditorPageState extends State<JournalEditorPage> {
  JournalController? _journal;
  JournalEntry? _original;

  late DateTime _observedAtUtc;
  int? _seeing;
  int? _transparency;
  final TextEditingController _notes = TextEditingController();
  final TextEditingController _sky = TextEditingController();
  List<JournalAttachment> _attachments = <JournalAttachment>[];

  /// Photos imported in this editing session and not yet saved; deleted
  /// again if the edit is discarded.
  final Set<String> _addedPaths = <String>{};

  bool _busy = false;
  bool _closing = false;
  String? _saveError;
  String? _photoError;
  String? _sketchError;
  String? _skyError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_journal != null) {
      return;
    }
    final JournalController journal = JournalScope.of(context);
    _journal = journal;
    final JournalEntry? entry = journal.byId(widget.entryId);
    _original = entry;
    if (entry != null) {
      _observedAtUtc = entry.observedAtUtc;
      _seeing = entry.seeingRating;
      _transparency = entry.transparencyRating;
      _notes.text = entry.notes;
      _sky.text = entry.skyMpsas == null
          ? ''
          : entry.skyMpsas!.toStringAsFixed(2);
      _attachments = List<JournalAttachment>.of(entry.attachments);
    }
  }

  @override
  void dispose() {
    _notes.dispose();
    _sky.dispose();
    super.dispose();
  }

  /// The edited entry, or `null` when the sky field is invalid.
  JournalEntry? _build() {
    final JournalEntry original = _original!;
    final double? sky = JournalFormat.parseSky(_sky.text);
    if (sky != null && sky.isNaN) {
      return null;
    }
    // Keep the stored precision when the field still shows the same value.
    final double? keptSky =
        original.skyMpsas != null &&
            sky != null &&
            sky.toStringAsFixed(2) == original.skyMpsas!.toStringAsFixed(2)
        ? original.skyMpsas
        : sky;
    return original.copyWith(
      observedAtUtc: _observedAtUtc,
      seeingRating: _seeing,
      transparencyRating: _transparency,
      skyMpsas: keptSky,
      notes: _notes.text,
      attachments: _attachments,
    );
  }

  bool get _dirty {
    if (_original == null) {
      return false;
    }
    if (_addedPaths.isNotEmpty) {
      return true;
    }
    final JournalEntry? edited = _build();
    return edited == null || edited != _original;
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final JournalEntry? edited = _build();
    if (edited == null) {
      setState(() => _skyError = l10n.journalSkyFieldError);
      return;
    }
    setState(() {
      _busy = true;
      _skyError = null;
      _saveError = null;
    });
    final bool ok = await _journal!.save(edited);
    if (!mounted) {
      return;
    }
    if (!ok) {
      setState(() {
        _busy = false;
        _saveError = l10n.journalSaveFailed;
      });
      return;
    }
    _addedPaths.clear();
    _closing = true;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.journalDeleteConfirmTitle),
        content: Text(l10n.journalDeleteConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.journalCancel),
          ),
          TextButton(
            key: const ValueKey<String>('journal-delete-confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.journalDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _busy = true);
    final bool ok = await _journal!.delete(_original!.id);
    if (!mounted) {
      return;
    }
    if (!ok) {
      setState(() {
        _busy = false;
        _saveError = l10n.journalSaveFailed;
      });
      return;
    }
    await _journal!.discardMedia(_addedPaths);
    _addedPaths.clear();
    if (!mounted) {
      return;
    }
    _closing = true;
    Navigator.of(context).pop();
  }

  Future<void> _confirmDiscard() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? discard = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.journalDiscardTitle),
        content: Text(l10n.journalDiscardBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.journalKeepEditing),
          ),
          TextButton(
            key: const ValueKey<String>('journal-discard-confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.journalDiscard),
          ),
        ],
      ),
    );
    if (discard != true || !mounted) {
      return;
    }
    await _journal!.discardMedia(_addedPaths);
    _addedPaths.clear();
    if (!mounted) {
      return;
    }
    _closing = true;
    Navigator.of(context).pop();
  }

  /// What a tidy-up would send, from what is on screen now.
  JournalTidyInput _tidyInput() {
    final JournalEntry entry = _build() ?? _original!;
    final JournalWeatherSnapshot? w = entry.weather;
    final int moonPct = (entry.moon.illuminatedFraction * 100).round();
    return JournalTidyInput(
      note: _notes.text,
      targetName: JournalFormat.displayName(
        entry.target,
        AppLocalizations.of(context),
        Localizations.localeOf(context),
      ),
      conditions: <String>[
        'Moon illumination: $moonPct%',
        if (_seeing != null) 'Seeing rating: $_seeing of 5',
        if (_transparency != null) 'Transparency rating: $_transparency of 5',
        if (entry.skyMpsas != null)
          'Sky brightness: ${entry.skyMpsas!.toStringAsFixed(2)} mag/arcsec²',
        if (w != null) 'Cloud cover: ${w.cloudCoverPct.round()}%',
        if (w?.relativeHumidityPct != null)
          'Humidity: ${w!.relativeHumidityPct!.round()}%',
        if (w?.temperatureC != null)
          'Temperature: ${w!.temperatureC!.round()} °C',
        if (w?.windSpeedKmh != null) 'Wind: ${w!.windSpeedKmh!.round()} km/h',
      ],
    );
  }

  Future<void> _tidy(AiController ai) async {
    if (!ai.hasApiKey) {
      await _explainMissingKey();
      return;
    }
    final JournalTidyInput input = _tidyInput();
    final bool solar = AchievementMatcher.isSolar(_original!);
    if (!ai.tidyDisclosureAccepted) {
      final bool? send = await showDialog<bool>(
        context: context,
        builder: (BuildContext ctx) => JournalTidyDisclosure(input: input),
      );
      if (send != true || !mounted) {
        return;
      }
      ai.tidyDisclosureAccepted = true;
    }
    final String? tidied = await Navigator.of(context).push(
      MaterialPageRoute<String>(
        builder: (BuildContext _) =>
            JournalTidyPage(ai: ai, input: input, solar: solar),
      ),
    );
    if (tidied != null && mounted) {
      setState(() => _notes.text = tidied);
    }
  }

  Future<void> _explainMissingKey() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? open = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        scrollable: true,
        title: Text(l10n.journalTidyNoKeyTitle),
        content: Text(l10n.journalTidyNoKeyBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.journalCancel),
          ),
          TextButton(
            key: const ValueKey<String>('journal-tidy-open-settings'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.journalTidyOpenSettings),
          ),
        ],
      ),
    );
    if (open == true && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext _) => const AiSettingsPage(),
        ),
      );
    }
  }

  Future<void> _changeTime() async {
    final JournalEntry original = _original!;
    final DateTime local = JournalFormat.localDateTime(
      original.copyWith(observedAtUtc: _observedAtUtc),
    );
    final TimeOfDay initialTime = TimeOfDay(
      hour: local.hour,
      minute: local.minute,
    );
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (BuildContext ctx, Widget? child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || picked == initialTime || !mounted) {
      return;
    }
    setState(() {
      _observedAtUtc = JournalFormat.utcForNightClock(
        original.observingDate,
        picked.hour,
        picked.minute,
        original.site.timeZoneId,
        kind: original.target.observationKind,
        anchorUtc: original.observedAtUtc,
      );
    });
  }

  Future<void> _addPhoto() => _attach(
    JournalAttachmentKind.photo,
    () => _pick(JournalAttachmentKind.photo),
  );

  Future<void> _addSketchFile() => _attach(
    JournalAttachmentKind.sketch,
    () => _pick(JournalAttachmentKind.sketch),
  );

  Future<void> _drawSketch() => _attach(JournalAttachmentKind.sketch, () async {
    final Uint8List? png = await Navigator.of(context).push(
      MaterialPageRoute<Uint8List>(
        builder: (BuildContext _) => const JournalSketchPage(),
      ),
    );
    return png == null ? null : _journal!.saveDrawing(png);
  });

  Future<JournalAttachment?> _pick(JournalAttachmentKind kind) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return _journal!.pickPhoto(
      pickerTitle: kind == JournalAttachmentKind.sketch
          ? l10n.journalSketchPickerTitle
          : l10n.journalPickerTitle,
      filterLabel: l10n.journalPhotoFilterImages,
      kind: kind,
    );
  }

  Future<void> _attach(
    JournalAttachmentKind kind,
    Future<JournalAttachment?> Function() create,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _photoError = null;
      _sketchError = null;
      _busy = true;
    });
    String? error;
    try {
      final JournalAttachment? added = await create();
      if (added != null) {
        _addedPaths.add(added.localPath);
        _attachments = <JournalAttachment>[..._attachments, added];
      }
    } on JournalMediaException catch (e) {
      error = switch (e.error) {
        JournalMediaError.unavailable => l10n.journalPhotoUnavailable,
        JournalMediaError.unsupportedType => l10n.journalPhotoUnsupported,
        JournalMediaError.tooLarge => l10n.journalPhotoTooLarge,
        JournalMediaError.notFound => l10n.journalPhotoReadFailed,
        JournalMediaError.writeFailed => l10n.journalPhotoWriteFailed,
      };
    } on FileSystemException {
      error = l10n.journalPhotoWriteFailed;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      if (kind == JournalAttachmentKind.photo) {
        _photoError = error;
      } else {
        _sketchError = error;
      }
    });
  }

  Future<void> _removePhoto(JournalAttachment a) async {
    setState(() {
      _attachments = <JournalAttachment>[
        for (final JournalAttachment x in _attachments)
          if (x.id != a.id) x,
      ];
    });
    // A photo added in this session is not referenced anywhere else yet.
    if (_addedPaths.remove(a.localPath)) {
      await _journal!.discardMedia(<String>[a.localPath]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final JournalEntry? original = _original;
    final AiController? ai = AiScope.maybeOf(context);
    final ExperienceLevel level = EquipmentScope.of(context)
        .value
        .experienceLevel;

    if (original == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.journalEditorTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.journalEntryMissing),
          ),
        ),
      );
    }

    return PopScope<void>(
      canPop: _closing || !_dirty,
      onPopInvokedWithResult: (bool didPop, void _) {
        if (!didPop && !_busy) {
          unawaited(_confirmDiscard());
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.journalEditorTitle)),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: <Widget>[
                _TitleBlock(
                  entry: original,
                  observedAtUtc: _observedAtUtc,
                  onChangeTime: _busy ? null : () => unawaited(_changeTime()),
                ),
                const SizedBox(height: 16),
                _RatingField(
                  keyPrefix: 'journal-seeing',
                  label: l10n.journalSeeingLabel,
                  hint: level == ExperienceLevel.beginner
                      ? l10n.journalSeeingHint
                      : null,
                  value: _seeing,
                  onChanged: (int? v) => setState(() => _seeing = v),
                ),
                const SizedBox(height: 12),
                _RatingField(
                  keyPrefix: 'journal-transparency',
                  label: l10n.journalTransparencyLabel,
                  hint: level == ExperienceLevel.beginner
                      ? l10n.journalTransparencyHint
                      : null,
                  value: _transparency,
                  onChanged: (int? v) => setState(() => _transparency = v),
                ),
                if (level == ExperienceLevel.advanced) ...<Widget>[
                  const SizedBox(height: 16),
                  TextField(
                    key: const ValueKey<String>('journal-sky-field'),
                    controller: _sky,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: StarNoteTheme.of(context).figures(size: 14),
                    onChanged: (_) => setState(() => _skyError = null),
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: l10n.journalSkyFieldLabel,
                      helperText: l10n.journalSkyFieldHelp,
                      helperMaxLines: 3,
                      errorText: _skyError,
                      errorMaxLines: 3,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey<String>('journal-notes-field'),
                  controller: _notes,
                  minLines: 4,
                  maxLines: 12,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: l10n.journalNotesLabel,
                    hintText: l10n.journalNotesHint,
                    alignLabelWithHint: true,
                  ),
                ),
                if (ai != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const ValueKey<String>('journal-tidy'),
                      onPressed: _busy || _notes.text.trim().isEmpty
                          ? null
                          : () => unawaited(_tidy(ai)),
                      child: Text(l10n.journalTidyAction),
                    ),
                  ),
                const SizedBox(height: 20),
                _PhotosSection(
                  attachments: _attachments,
                  media: _journal!.media,
                  error: _photoError,
                  onAdd: _busy ? null : () => unawaited(_addPhoto()),
                  onRemove: (JournalAttachment a) => unawaited(_removePhoto(a)),
                ),
                const SizedBox(height: 20),
                _SketchesSection(
                  attachments: _attachments,
                  media: _journal!.media,
                  error: _sketchError,
                  onDraw: _busy ? null : () => unawaited(_drawSketch()),
                  onAddFile: _busy ? null : () => unawaited(_addSketchFile()),
                  onRemove: (JournalAttachment a) => unawaited(_removePhoto(a)),
                ),
                const SizedBox(height: 20),
                _SnapshotSection(entry: original, level: level),
                if (_saveError != null) ...<Widget>[
                  const SizedBox(height: 16),
                  Text(
                    _saveError!,
                    key: const ValueKey<String>('journal-save-error'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: StarNoteTheme.of(context).palette.signal,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: <Widget>[
                    TextButton(
                      key: const ValueKey<String>('journal-delete'),
                      onPressed: _busy ? null : () => unawaited(_delete()),
                      style: TextButton.styleFrom(
                        foregroundColor: StarNoteTheme.of(context)
                            .palette
                            .signal,
                      ),
                      child: Text(l10n.journalDelete),
                    ),
                    FilledButton(
                      key: const ValueKey<String>('journal-save'),
                      onPressed: _busy ? null : () => unawaited(_save()),
                      child: Text(l10n.journalSave),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({
    required this.entry,
    required this.observedAtUtc,
    required this.onChangeTime,
  });

  final JournalEntry entry;
  final DateTime observedAtUtc;
  final VoidCallback? onChangeTime;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final String name = JournalFormat.displayName(entry.target, l10n, locale);
    final JournalEntry timed = entry.copyWith(observedAtUtc: observedAtUtc);

    return Container(
      padding: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (name != entry.target.designation)
                Text(
                  entry.target.designation,
                  style: sn.figures(size: 14, muted: true),
                ),
              Text(name, style: text.headlineSmall),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                l10n.journalFieldTime,
                style: text.labelMedium?.copyWith(color: p.muted),
              ),
              Text(
                '${entry.observingDate.iso}  ${JournalFormat.localClock(timed)}',
                key: const ValueKey<String>('journal-time-value'),
                style: sn.figures(size: 14),
              ),
              TextButton(
                key: const ValueKey<String>('journal-change-time'),
                onPressed: onChangeTime,
                child: Text(l10n.journalChangeTime),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RatingField extends StatelessWidget {
  const _RatingField({
    required this.keyPrefix,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
  });

  final String keyPrefix;
  final String label;
  final String? hint;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(label, style: text.labelLarge),
            Text(
              value == null
                  ? l10n.journalRatingNone
                  : JournalFormat.ratingWord(value!, l10n),
              key: ValueKey<String>('$keyPrefix-word'),
              style: text.bodySmall?.copyWith(
                color: value == null ? p.muted : p.text,
              ),
            ),
          ],
        ),
        if (hint != null) ...<Widget>[
          const SizedBox(height: 2),
          Text(hint!, style: text.bodySmall?.copyWith(color: p.muted)),
        ],
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            for (
              int r = JournalEntry.minRating;
              r <= JournalEntry.maxRating;
              r++
            )
              Semantics(
                button: true,
                selected: value == r,
                label: l10n.journalRatingSemantics(label, r),
                child: InkWell(
                  key: ValueKey<String>('$keyPrefix-$r'),
                  onTap: () => onChanged(r),
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  child: ExcludeSemantics(
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: value == r ? p.accent : p.rule,
                          width: value == r ? 1.5 : 1,
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                      child: Text(
                        '$r',
                        style: sn
                            .figures(size: 14)
                            .copyWith(color: value == r ? p.accent : p.text),
                      ),
                    ),
                  ),
                ),
              ),
            if (value != null)
              TextButton(
                key: ValueKey<String>('$keyPrefix-clear'),
                onPressed: () => onChanged(null),
                child: Text(l10n.journalRatingClear),
              ),
          ],
        ),
      ],
    );
  }
}

class _PhotosSection extends StatelessWidget {
  const _PhotosSection({
    required this.attachments,
    required this.media,
    required this.error,
    required this.onAdd,
    required this.onRemove,
  });

  final List<JournalAttachment> attachments;
  final JournalMediaStore? media;
  final String? error;
  final VoidCallback? onAdd;
  final ValueChanged<JournalAttachment> onRemove;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    final List<JournalAttachment> photos = <JournalAttachment>[
      for (final JournalAttachment a in attachments)
        if (a.kind == JournalAttachmentKind.photo) a,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l10n.journalPhotosHeading, style: text.labelLarge),
        const SizedBox(height: 2),
        Text(
          l10n.journalPhotosLocalNote,
          style: text.bodySmall?.copyWith(color: p.muted),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: <Widget>[
            for (final JournalAttachment a in photos)
              _PhotoThumb(
                key: ValueKey<String>('journal-photo-${a.id}'),
                attachment: a,
                file: media?.resolve(a.localPath) ?? File(a.localPath),
                onRemove: () => onRemove(a),
              ),
            OutlinedButton(
              key: const ValueKey<String>('journal-add-photo'),
              onPressed: onAdd,
              child: Text(l10n.journalAddPhoto),
            ),
          ],
        ),
        if (error != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            error!,
            key: const ValueKey<String>('journal-photo-error'),
            style: text.bodySmall?.copyWith(color: p.signal),
          ),
        ],
      ],
    );
  }
}

/// Drawings of the view, drawn here or attached from a file. Stored, removed
/// and kept on the device in the same way as photos.
class _SketchesSection extends StatelessWidget {
  const _SketchesSection({
    required this.attachments,
    required this.media,
    required this.error,
    required this.onDraw,
    required this.onAddFile,
    required this.onRemove,
  });

  final List<JournalAttachment> attachments;
  final JournalMediaStore? media;
  final String? error;
  final VoidCallback? onDraw;
  final VoidCallback? onAddFile;
  final ValueChanged<JournalAttachment> onRemove;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l10n.journalSketchesHeading, style: text.labelLarge),
        const SizedBox(height: 2),
        Text(
          l10n.journalSketchesLocalNote,
          style: text.bodySmall?.copyWith(color: p.muted),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: <Widget>[
            for (final JournalAttachment a in attachments)
              if (a.kind == JournalAttachmentKind.sketch)
                _PhotoThumb(
                  key: ValueKey<String>('journal-sketch-${a.id}'),
                  attachment: a,
                  file: media?.resolve(a.localPath) ?? File(a.localPath),
                  onRemove: () => onRemove(a),
                ),
            OutlinedButton(
              key: const ValueKey<String>('journal-draw-sketch'),
              onPressed: media == null ? null : onDraw,
              child: Text(l10n.journalDrawSketch),
            ),
            OutlinedButton(
              key: const ValueKey<String>('journal-add-sketch'),
              onPressed: onAddFile,
              child: Text(l10n.journalAddSketchImage),
            ),
          ],
        ),
        if (error != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            error!,
            key: const ValueKey<String>('journal-sketch-error'),
            style: text.bodySmall?.copyWith(color: p.signal),
          ),
        ],
      ],
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({
    required this.attachment,
    required this.file,
    required this.onRemove,
    super.key,
  });

  final JournalAttachment attachment;
  final File file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    final Widget placeholder = Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.all(6),
      color: p.surface,
      child: Text(
        l10n.journalPhotoMissing,
        textAlign: TextAlign.center,
        style: text.labelSmall?.copyWith(color: p.muted),
      ),
    );

    bool exists = false;
    try {
      exists = file.existsSync();
    } on FileSystemException {
      exists = false;
    }

    return Container(
      width: 128,
      height: 96,
      decoration: BoxDecoration(
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (exists)
            RedLightFilter(
              child: Image.file(
                file,
                fit: attachment.kind == JournalAttachmentKind.sketch
                    ? BoxFit.contain
                    : BoxFit.cover,
                cacheWidth: 256,
                errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
                    placeholder,
              ),
            )
          else
            placeholder,
          Positioned(
            top: 0,
            right: 0,
            child: Material(
              color: p.background.withValues(alpha: 0.85),
              child: IconButton(
                key: ValueKey<String>('journal-remove-photo-${attachment.id}'),
                tooltip: attachment.kind == JournalAttachmentKind.sketch
                    ? l10n.journalRemoveSketch
                    : l10n.journalRemovePhoto,
                onPressed: onRemove,
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close, size: 16, color: p.text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SnapshotSection extends StatelessWidget {
  const _SnapshotSection({required this.entry, required this.level});

  final JournalEntry entry;
  final ExperienceLevel level;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final bool advanced = level == ExperienceLevel.advanced;

    final List<(String, String, bool)> rows = <(String, String, bool)>[
      (
        l10n.journalFieldSite,
        advanced
            ? '${entry.site.name}  '
                  '${SkyFormat.latitude(entry.site.latitudeDeg)} '
                  '${SkyFormat.longitude(entry.site.longitudeDeg)}'
            : entry.site.name,
        false,
      ),
      (
        l10n.journalFieldEquipment,
        JournalFormat.equipmentLabel(entry.equipment, l10n),
        false,
      ),
      (l10n.journalFieldMoon, JournalFormat.moonLabel(entry.moon, l10n), true),
      if (advanced && entry.skyMpsas != null)
        (
          l10n.journalFieldSky,
          JournalFormat.skyLabel(entry.skyMpsas, l10n)!,
          true,
        ),
      (
        l10n.journalFieldWeather,
        JournalFormat.weatherLabel(entry.weather, l10n),
        false,
      ),
    ];

    return Column(
      key: const ValueKey<String>('journal-snapshot'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l10n.journalSnapshotHeading, style: text.labelLarge),
        const SizedBox(height: 6),
        for (final (String label, String value, bool mono) in rows)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: p.rule)),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 2,
              children: <Widget>[
                SizedBox(
                  width: 96,
                  child: Text(
                    label,
                    style: text.labelMedium?.copyWith(color: p.muted),
                  ),
                ),
                Text(
                  value,
                  style: mono
                      ? sn.figures(size: 13)
                      : text.bodySmall?.copyWith(color: p.text),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
