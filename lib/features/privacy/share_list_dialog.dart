import 'dart:async' show unawaited;
import 'dart:io' show FileSystemException, Platform;
import 'dart:typed_data';

import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, PlatformException;
import 'package:material_ui/material_ui.dart';

import '../../core/export/export.dart';
import '../../core/geo/observing_site.dart';
import '../../core/privacy/privacy.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'privacy_controller.dart';
import 'privacy_page.dart';
import 'share_list_picker.dart';

/// Which file(s) to generate when sharing an observing list.
enum ShareFileMode {
  /// Write both a Star Note JSON file and a readable CSV file.
  both,

  /// Write only the Star Note JSON file.
  jsonOnly,

  /// Write only the readable CSV file.
  csvOnly,
}

/// Result of creating one or more shared list files.
class ShareWriteOutcome {
  const ShareWriteOutcome({required this.files, required this.targetCount});

  final List<ExportWriteResult> files;
  final int targetCount;
}

/// Opens the privacy-aware "Share observing list" dialog.
Future<ShareWriteOutcome?> showShareObservingListDialog(
  BuildContext context, {
  required ObservingSite site,
  required String eveningDateIso,
  required ObservingSheetData Function(ExportScope scope) buildSheet,
  required int scheduledCount,
  required int currentCount,
  required int allVisibleCount,
  required ExportWriter writer,
}) {
  final PrivacyController? privacy = PrivacyScope.maybeOf(context);
  final ShareLocationPrivacy initialPrivacy =
      privacy?.settings.shareLocationPrivacy ?? ShareLocationPrivacy.omit;
  return showDialog<ShareWriteOutcome>(
    context: context,
    builder: (BuildContext dialogContext) => _ShareObservingListDialog(
      site: site,
      eveningDateIso: eveningDateIso,
      buildSheet: buildSheet,
      scheduledCount: scheduledCount,
      currentCount: currentCount,
      allVisibleCount: allVisibleCount,
      writer: writer,
      initialLocationPrivacy: initialPrivacy,
    ),
  );
}

class _ShareObservingListDialog extends StatefulWidget {
  const _ShareObservingListDialog({
    required this.site,
    required this.eveningDateIso,
    required this.buildSheet,
    required this.scheduledCount,
    required this.currentCount,
    required this.allVisibleCount,
    required this.writer,
    required this.initialLocationPrivacy,
  });

  final ObservingSite site;
  final String eveningDateIso;
  final ObservingSheetData Function(ExportScope scope) buildSheet;
  final int scheduledCount;
  final int currentCount;
  final int allVisibleCount;
  final ExportWriter writer;
  final ShareLocationPrivacy initialLocationPrivacy;

  @override
  State<_ShareObservingListDialog> createState() =>
      _ShareObservingListDialogState();
}

class _ShareObservingListDialogState extends State<_ShareObservingListDialog> {
  late ShareFileMode _fileMode = widget.writer.picksDestinationAtSave
      ? ShareFileMode.jsonOnly
      : ShareFileMode.both;
  late ExportScope _scope = widget.scheduledCount > 0
      ? ExportScope.scheduledOnly
      : ExportScope.currentList;
  late ShareLocationPrivacy _locationPrivacy = widget.initialLocationPrivacy;

  late final TextEditingController _folderController = TextEditingController();
  late final TextEditingController _stemController = TextEditingController(
    text: 'star-note_share_${widget.eveningDateIso}',
  );
  late final TextEditingController _noteController = TextEditingController();

  bool _saving = false;
  String? _error;
  ShareWriteOutcome? _saved;
  bool _copied = false;

  bool get _picksAtSave => widget.writer.picksDestinationAtSave;

  @override
  void initState() {
    super.initState();
    if (!_picksAtSave) {
      unawaited(_loadDefaultFolder());
    }
  }

  Future<void> _loadDefaultFolder() async {
    final String? dir = await widget.writer.defaultDirectoryPath();
    if (!mounted || dir == null || _folderController.text.isNotEmpty) {
      return;
    }
    setState(() {
      _folderController.text = dir;
    });
  }

  @override
  void dispose() {
    _folderController.dispose();
    _stemController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  int get _selectedCount => switch (_scope) {
    ExportScope.scheduledOnly => widget.scheduledCount,
    ExportScope.currentList => widget.currentCount,
    ExportScope.allVisible => widget.allVisibleCount,
  };

  String _locationPreview(AppLocalizations l10n) {
    final CoordinatePrecision? precision = _locationPrivacy.coordinatePrecision;
    // The CSV has no location columns, whatever precision is chosen.
    if (precision == null || _fileMode == ShareFileMode.csvOnly) {
      return l10n.shareListLocationOmittedPreview;
    }
    final FuzzedCoordinates fuzzed = CoordinateFuzzer.fuzz(
      latitudeDeg: widget.site.latitudeDeg,
      longitudeDeg: widget.site.longitudeDeg,
      elevationM: widget.site.elevationM,
      precision: precision,
    );
    final String coords = formatPrivacyCoordinates(
      fuzzed.latitudeDeg,
      fuzzed.longitudeDeg,
      fuzzed.precision,
    );
    if (_locationPrivacy == ShareLocationPrivacy.exact) {
      return l10n.shareListLocationExactPreview(widget.site.name, coords);
    }
    return l10n.shareListLocationFuzzedPreview(coords);
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String folder = _folderController.text.trim();
    if (!_picksAtSave && folder.isEmpty) {
      setState(() => _error = l10n.exportErrorEmptyFolder);
      return;
    }
    final String rawStem = _stemController.text.trim();
    final String safeStem = ExportFileNamer.sanitizeSegment(
      rawStem.replaceAll(RegExp(r'\.(json|csv)$', caseSensitive: false), ''),
      maxLength: 80,
    );
    if (safeStem.isEmpty) {
      setState(() => _error = l10n.exportErrorInvalidFileName);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final ObservingSheetData sheet = widget.buildSheet(_scope);
      final SharedObservingList shared = SharedObservingList.fromSheetData(
        sheet,
        locationPrivacy: _locationPrivacy,
        note: _noteController.text,
      );

      final List<ExportWriteResult> written = <ExportWriteResult>[];
      if (_fileMode == ShareFileMode.both ||
          _fileMode == ShareFileMode.jsonOnly) {
        final Uint8List jsonBytes = SharedListJsonCodec.encodeBytes(shared);
        final ExportWriteResult? res = await widget.writer.write(
          directoryPath: folder,
          fileName: '$safeStem.json',
          bytes: jsonBytes,
          format: ExportFormat.json,
          targetCount: shared.items.length,
        );
        if (res != null) {
          written.add(res);
        }
      }
      if (_fileMode == ShareFileMode.both ||
          _fileMode == ShareFileMode.csvOnly) {
        final Uint8List csvBytes = SharedListCsvCodec.encodeBytes(shared);
        final ExportWriteResult? res = await widget.writer.write(
          directoryPath: folder,
          fileName: '$safeStem.csv',
          bytes: csvBytes,
          format: ExportFormat.csv,
          targetCount: shared.items.length,
        );
        if (res != null) {
          written.add(res);
        }
      }

      if (!mounted) {
        return;
      }
      if (written.isEmpty) {
        setState(() => _saving = false);
        return;
      }
      setState(() {
        _saving = false;
        _saved = ShareWriteOutcome(
          files: written,
          targetCount: shared.items.length,
        );
      });
    } on FileSystemException {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = l10n.exportErrorWriteFailedGeneric;
      });
    } on PlatformException {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = l10n.exportErrorWriteFailedGeneric;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = l10n.exportErrorWriteFailedGeneric;
      });
    }
  }

  Future<void> _copyPaths(List<ExportWriteResult> files) async {
    final String joined = files.map((ExportWriteResult f) => f.path).join('\n');
    await Clipboard.setData(ClipboardData(text: joined));
    if (!mounted) {
      return;
    }
    setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    if (_saved != null) {
      final ShareWriteOutcome saved = _saved!;
      return AlertDialog(
        title: Text(l10n.shareListSavedTitle),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  l10n.shareListSavedSummary(
                    saved.files.length,
                    saved.targetCount,
                  ),
                  style: tt.bodyMedium,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: p.background,
                    border: Border.all(color: p.rule),
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppTheme.radius),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (final ExportWriteResult f in saved.files)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: SelectableText(
                            f.path,
                            style: sn.figures(size: 12),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: <Widget>[
          // Android's save dialog only reports a file name, not a path.
          if (!Platform.isAndroid)
            TextButton(
              onPressed: () => unawaited(_copyPaths(saved.files)),
              child: Text(
                _copied ? l10n.exportPathCopied : l10n.exportCopyPath,
              ),
            ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(saved),
            child: Text(l10n.exportClose),
          ),
        ],
      );
    }

    return AlertDialog(
      title: Text(l10n.shareListDialogTitle),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.shareListFormatHeading,
                style: tt.labelMedium?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 8),
              if (!_picksAtSave) ...<Widget>[
                _RadioOptionCard(
                  key: const ValueKey<String>('share-format-both'),
                  title: l10n.shareListFormatBoth,
                  description: l10n.shareListFormatBothDesc,
                  selected: _fileMode == ShareFileMode.both,
                  onTap: _saving
                      ? null
                      : () => setState(() => _fileMode = ShareFileMode.both),
                ),
                const SizedBox(height: 8),
              ],
              _RadioOptionCard(
                key: const ValueKey<String>('share-format-json'),
                title: l10n.shareListFormatJson,
                description: l10n.shareListFormatJsonDesc,
                selected: _fileMode == ShareFileMode.jsonOnly,
                onTap: _saving
                    ? null
                    : () => setState(() => _fileMode = ShareFileMode.jsonOnly),
              ),
              const SizedBox(height: 8),
              _RadioOptionCard(
                key: const ValueKey<String>('share-format-csv'),
                title: l10n.shareListFormatCsv,
                description: l10n.shareListFormatCsvDesc,
                selected: _fileMode == ShareFileMode.csvOnly,
                onTap: _saving
                    ? null
                    : () => setState(() => _fileMode = ShareFileMode.csvOnly),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.exportScopeHeading,
                style: tt.labelMedium?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _SmallChoiceChip(
                    key: const ValueKey<String>('share-scope-scheduled'),
                    label: l10n.exportScopeScheduled(widget.scheduledCount),
                    selected: _scope == ExportScope.scheduledOnly,
                    enabled: !_saving && widget.scheduledCount > 0,
                    onTap: () =>
                        setState(() => _scope = ExportScope.scheduledOnly),
                  ),
                  _SmallChoiceChip(
                    key: const ValueKey<String>('share-scope-current'),
                    label: l10n.exportScopeCurrent(widget.currentCount),
                    selected: _scope == ExportScope.currentList,
                    enabled: !_saving,
                    onTap: () =>
                        setState(() => _scope = ExportScope.currentList),
                  ),
                  _SmallChoiceChip(
                    key: const ValueKey<String>('share-scope-all'),
                    label: l10n.exportScopeAllVisible(widget.allVisibleCount),
                    selected: _scope == ExportScope.allVisible,
                    enabled: !_saving,
                    onTap: () =>
                        setState(() => _scope = ExportScope.allVisible),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                l10n.shareListLocationHeading,
                style: tt.labelMedium?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final ShareLocationPrivacy mode
                      in ShareLocationPrivacy.values)
                    _SmallChoiceChip(
                      key: ValueKey<String>('share-privacy-${mode.name}'),
                      label: sharePrivacyLabel(mode, l10n),
                      selected: _locationPrivacy == mode,
                      enabled: !_saving,
                      onTap: () => setState(() => _locationPrivacy = mode),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _locationPreview(l10n),
                key: const ValueKey<String>('share-location-preview'),
                style: sn.figures(size: 12, muted: true),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey<String>('share-note-field'),
                controller: _noteController,
                enabled: !_saving,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: l10n.shareListNoteLabel,
                  hintText: l10n.shareListNoteHint,
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey<String>('share-filename-field'),
                controller: _stemController,
                enabled: !_saving,
                decoration: InputDecoration(
                  labelText: l10n.exportFileNameLabel,
                ),
                style: sn.figures(size: 13),
              ),
              if (!_picksAtSave) ...<Widget>[
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey<String>('share-folder-field'),
                  controller: _folderController,
                  enabled: !_saving,
                  decoration: InputDecoration(
                    labelText: l10n.exportFolderLabel,
                  ),
                  style: sn.figures(size: 12),
                ),
              ],
              if (_error != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(_error!, style: tt.bodySmall?.copyWith(color: p.signal)),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        if (PrivacyScope.maybeOf(context) != null)
          TextButton(
            onPressed: _saving
                ? null
                : () {
                    final NavigatorState nav = Navigator.of(context);
                    nav.pop();
                    unawaited(
                      nav.push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext _) => const PrivacyPage(),
                        ),
                      ),
                    );
                  },
            child: Text(l10n.shareListOpenPrivacy),
          ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.exportClose),
        ),
        FilledButton(
          key: const ValueKey<String>('share-confirm-button'),
          onPressed: (_saving || _selectedCount == 0) ? null : _save,
          child: Text(_saving ? l10n.exportWorking : l10n.shareListSaveAction),
        ),
      ],
    );
  }
}

/// Opens the "Import shared observing list" dialog (from native file picker,
/// file path fallback, or pasted JSON / CSV). On success, stores the list in
/// [PrivacyController] and opens [SharedListDetailPage].
Future<ImportedSharedList?> showImportSharedListDialog(
  BuildContext context, {
  SharedListFileReader? fileReader,
  SharedListFilePicker? filePicker,
  bool openDetailOnImport = true,
}) async {
  // When a caller injects a custom fileReader without a filePicker (e.g. unit
  // tests), keep the manual path field so existing callers continue to work.
  final SharedListFilePicker? resolvedPicker =
      filePicker ??
      (fileReader == null ? const NativeSharedListFilePicker() : null);
  final ImportedSharedList? imported = await showDialog<ImportedSharedList>(
    context: context,
    builder: (BuildContext dialogContext) => _ImportSharedListDialog(
      fileReader: fileReader ?? const LocalSharedListFileReader(),
      filePicker: (resolvedPicker != null && resolvedPicker.isSupported)
          ? resolvedPicker
          : null,
    ),
  );
  if (imported != null && openDetailOnImport && context.mounted) {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext _) => SharedListDetailPage(entry: imported),
        ),
      ),
    );
  }
  return imported;
}

enum _ImportInputMode { file, paste }

class _ImportSharedListDialog extends StatefulWidget {
  const _ImportSharedListDialog({required this.fileReader, this.filePicker});

  final SharedListFileReader fileReader;
  final SharedListFilePicker? filePicker;

  @override
  State<_ImportSharedListDialog> createState() =>
      _ImportSharedListDialogState();
}

class _ImportSharedListDialogState extends State<_ImportSharedListDialog> {
  _ImportInputMode _mode = _ImportInputMode.file;
  final TextEditingController _pathController = TextEditingController();
  final TextEditingController _pasteController = TextEditingController();
  PickedSharedListFile? _pickedFile;
  bool _picking = false;
  bool _importing = false;
  String? _error;

  bool get _hasPicker => widget.filePicker != null;
  bool get _busy => _picking || _importing;

  @override
  void dispose() {
    _pathController.dispose();
    _pasteController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final SharedListFilePicker? picker = widget.filePicker;
    if (picker == null || _busy) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final PickedSharedListFile? picked = await picker.pickFile(
        title: l10n.importListDialogTitle,
        filterLabel: l10n.importListFilterLists,
        allFilesLabel: l10n.importListFilterAll,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _picking = false;
        if (picked != null) {
          _pickedFile = picked;
        }
      });
    } on SharedListPickException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _picking = false;
        _error = e.error == SharedListPickError.tooLarge
            ? l10n.importListErrorTooLarge
            : l10n.importListErrorNotFound;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _picking = false;
        _error = l10n.importListErrorNotFound;
      });
    }
  }

  Future<void> _import() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final PrivacyController? privacy = PrivacyScope.maybeOf(context);
    setState(() {
      _importing = true;
      _error = null;
    });

    try {
      final SharedObservingList parsed;
      String? sourceName;
      if (_mode == _ImportInputMode.file) {
        if (_hasPicker) {
          final PickedSharedListFile? picked = _pickedFile;
          if (picked == null) {
            setState(() {
              _importing = false;
              _error = l10n.importListErrorNoFileSelected;
            });
            return;
          }
          final Uint8List bytes;
          if (picked.bytes != null) {
            if (picked.bytes!.length > SharedObservingList.maxImportBytes) {
              setState(() {
                _importing = false;
                _error = l10n.importListErrorTooLarge;
              });
              return;
            }
            bytes = picked.bytes!;
          } else {
            final String path = picked.path?.trim() ?? '';
            if (path.isEmpty) {
              setState(() {
                _importing = false;
                _error = l10n.importListErrorNotFound;
              });
              return;
            }
            bytes = await widget.fileReader.readBytes(path);
          }
          sourceName = picked.displayName;
          parsed = SharedListCodec.decodeAutoBytes(
            bytes,
            fallbackTitle: sourceName.isEmpty
                ? l10n.sharedListDetailTitle
                : _stripExt(sourceName),
          );
        } else {
          final String path = _pathController.text.trim();
          if (path.isEmpty) {
            setState(() {
              _importing = false;
              _error = l10n.importListErrorEmpty;
            });
            return;
          }
          final Uint8List bytes = await widget.fileReader.readBytes(path);
          sourceName = _basename(path);
          parsed = SharedListCodec.decodeAutoBytes(
            bytes,
            fallbackTitle: _stripExt(sourceName),
          );
        }
      } else {
        final String raw = _pasteController.text.trim();
        if (raw.isEmpty) {
          setState(() {
            _importing = false;
            _error = l10n.importListErrorEmpty;
          });
          return;
        }
        parsed = SharedListCodec.decodeAutoString(
          raw,
          fallbackTitle: l10n.sharedListDetailTitle,
        );
      }

      final ImportedSharedList saved = privacy != null
          ? await privacy.importList(parsed, sourceName: sourceName)
          : ImportedSharedList(
              id: 'sl-temp-${DateTime.now().millisecondsSinceEpoch}',
              importedAtUtc: DateTime.now().toUtc(),
              sourceName: sourceName,
              list: parsed,
            );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(saved);
    } on FileSystemException {
      if (!mounted) {
        return;
      }
      setState(() {
        _importing = false;
        _error = l10n.importListErrorNotFound;
      });
    } on SharedListTooLargeException {
      if (!mounted) {
        return;
      }
      setState(() {
        _importing = false;
        _error = l10n.importListErrorTooLarge;
      });
    } on FormatException {
      if (!mounted) {
        return;
      }
      setState(() {
        _importing = false;
        _error = l10n.importListErrorFormat;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _importing = false;
        _error = l10n.importListErrorFormat;
      });
    }
  }

  static String _basename(String path) {
    final List<String> parts = path.split(RegExp(r'[/\\]'));
    for (int i = parts.length - 1; i >= 0; i--) {
      if (parts[i].isNotEmpty) {
        return parts[i];
      }
    }
    return path;
  }

  static String _stripExt(String name) {
    final int dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return AlertDialog(
      title: Text(l10n.importListDialogTitle),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _SmallChoiceChip(
                    key: const ValueKey<String>('import-mode-file'),
                    label: _hasPicker
                        ? l10n.importListModeFilePicker
                        : l10n.importListModeFile,
                    selected: _mode == _ImportInputMode.file,
                    enabled: !_busy,
                    onTap: () => setState(() {
                      _mode = _ImportInputMode.file;
                      _error = null;
                    }),
                  ),
                  _SmallChoiceChip(
                    key: const ValueKey<String>('import-mode-paste'),
                    label: l10n.importListModePaste,
                    selected: _mode == _ImportInputMode.paste,
                    enabled: !_busy,
                    onTap: () => setState(() {
                      _mode = _ImportInputMode.paste;
                      _error = null;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_mode == _ImportInputMode.file)
                if (_hasPicker)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      OutlinedButton(
                        key: const ValueKey<String>('import-pick-file-button'),
                        onPressed: _busy ? null : _pickFile,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: p.rule),
                          foregroundColor: p.text,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        child: Text(l10n.importListChooseFileButton),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _pickedFile != null &&
                                _pickedFile!.displayName.isNotEmpty
                            ? l10n.importListSelectedFile(
                                _pickedFile!.displayName,
                              )
                            : l10n.importListNoFileSelected,
                        key: const ValueKey<String>('import-selected-file'),
                        style: sn.figures(size: 12, muted: _pickedFile == null),
                      ),
                    ],
                  )
                else
                  TextField(
                    key: const ValueKey<String>('import-path-field'),
                    controller: _pathController,
                    enabled: !_busy,
                    decoration: InputDecoration(
                      labelText: l10n.importListPathLabel,
                      hintText: l10n.importListPathHint,
                    ),
                    style: sn.figures(size: 12),
                  )
              else
                TextField(
                  key: const ValueKey<String>('import-paste-field'),
                  controller: _pasteController,
                  enabled: !_busy,
                  maxLines: 6,
                  minLines: 4,
                  decoration: InputDecoration(
                    labelText: l10n.importListPasteLabel,
                    hintText: l10n.importListPasteHint,
                  ),
                  style: sn.figures(size: 12),
                ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  key: const ValueKey<String>('import-error-text'),
                  style: tt.bodySmall?.copyWith(color: p.signal),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.exportClose),
        ),
        FilledButton(
          key: const ValueKey<String>('import-confirm-button'),
          onPressed: _busy ? null : _import,
          child: Text(l10n.importListConfirmAction),
        ),
      ],
    );
  }
}

/// Ledger view for inspecting an imported [SharedObservingList].
class SharedListDetailPage extends StatelessWidget {
  const SharedListDetailPage({required this.entry, super.key});

  final ImportedSharedList entry;

  static const double _maxColumnWidth = 760;

  String _locationBadge(AppLocalizations l10n) {
    final SharedObservingList list = entry.list;
    final SharedListSite? site = list.site;
    if (site == null || !list.locationPrivacy.includesLocation) {
      return l10n.sharedListLocationOmitted;
    }
    final String coords = formatPrivacyCoordinates(
      site.latitudeDeg,
      site.longitudeDeg,
      site.precision,
    );
    if (site.isFuzzed) {
      return l10n.sharedListLocationApprox(site.precision.approxKm, coords);
    }
    final String label = site.label != null
        ? '${site.label} · $coords'
        : coords;
    return l10n.sharedListLocationExact(label);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final SharedObservingList list = entry.list;

    return Scaffold(
      appBar: AppBar(title: Text(list.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxColumnWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    border: Border.all(color: p.rule),
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppTheme.radius),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: <Widget>[
                          Text(
                            l10n.privacyImportedCount(list.items.length),
                            style: sn
                                .figures(size: 13)
                                .copyWith(color: p.accent),
                          ),
                          if (list.eveningDateIso != null)
                            Text(
                              list.eveningDateIso!,
                              style: sn.figures(size: 13, muted: true),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _locationBadge(l10n),
                        key: const ValueKey<String>('shared-detail-location'),
                        style: sn.figures(size: 12, muted: true),
                      ),
                      if (list.equipmentSummary != null) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          list.equipmentSummary!,
                          style: tt.bodySmall?.copyWith(color: p.muted),
                        ),
                      ],
                      if (list.note != null) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(list.note!, style: tt.bodyMedium),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (list.items.isEmpty)
                  Text(l10n.sharedListEmptyItems, style: tt.bodyMedium)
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
                        for (int i = 0; i < list.items.length; i++) ...<Widget>[
                          if (i > 0)
                            Divider(height: 1, thickness: 1, color: p.rule),
                          _SharedTargetRow(item: list.items[i]),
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
  }
}

class _SharedTargetRow extends StatelessWidget {
  const _SharedTargetRow({required this.item});

  final SharedListItem item;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (item.order != null)
                Text(
                  '#${item.order}',
                  style: sn.figures(size: 12).copyWith(color: p.accent),
                ),
              Text(
                item.designation,
                style: sn
                    .figures(size: 13)
                    .copyWith(color: p.accent, fontWeight: FontWeight.w500),
              ),
              Text(item.name, style: tt.titleMedium),
              if (item.score != null)
                Text(
                  '${item.score}/100',
                  style: sn.figures(size: 12, muted: true),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 10,
            runSpacing: 2,
            children: <Widget>[
              if (item.objectType != null)
                Text(item.objectType!, style: tt.bodySmall),
              if (item.constellation != null)
                Text(
                  item.constellation!,
                  style: sn.figures(size: 12, muted: true),
                ),
              if (item.magnitude != null)
                Text(
                  'mag ${item.magnitude!.toStringAsFixed(1)}',
                  style: sn.figures(size: 12, muted: true),
                ),
              if (item.scheduledWindow != null)
                Text(
                  item.scheduledWindow!,
                  style: sn.figures(size: 12, muted: true),
                )
              else if (item.bestTime != null)
                Text(item.bestTime!, style: sn.figures(size: 12, muted: true)),
              if (item.raDeg != null && item.decDeg != null)
                Text(
                  '${SkyFormat.ra(item.raDeg! / 15.0)}  ${SkyFormat.dec(item.decDeg!)}',
                  style: sn.figures(size: 12, muted: true),
                ),
            ],
          ),
          if (item.note != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(item.note!, style: tt.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _RadioOptionCard extends StatelessWidget {
  const _RadioOptionCard({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? p.accent.withValues(alpha: 0.12) : p.background,
          border: Border.all(color: selected ? p.accent : p.rule),
          borderRadius: const BorderRadius.all(
            Radius.circular(AppTheme.radius),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: tt.titleSmall?.copyWith(
                color: selected ? p.accent : p.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(description, style: tt.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _SmallChoiceChip extends StatelessWidget {
  const _SmallChoiceChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      child: Container(
        constraints: const BoxConstraints(minHeight: 34),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? p.accent.withValues(alpha: 0.14) : p.background,
          border: Border.all(color: selected ? p.accent : p.rule),
          borderRadius: const BorderRadius.all(
            Radius.circular(AppTheme.radius),
          ),
        ),
        child: Text(
          label,
          style: tt.labelMedium?.copyWith(
            color: !enabled ? p.muted : (selected ? p.accent : p.text),
          ),
        ),
      ),
    );
  }
}
