import 'package:material_ui/material_ui.dart';

import '../../core/equipment/equipment_presets.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'equipment_controller.dart';
import 'equipment_presets_l10n.dart';

/// Fields of the equipment editor, for error placement and test keys.
enum EquipmentField {
  name,
  aperture,
  magnification,
  focalLength,
  eyepieces,
  camera,
}

/// Adds an equipment profile, or edits / deletes [profile].
class EquipmentEditorPage extends StatefulWidget {
  const EquipmentEditorPage({super.key, this.profile});

  final EquipmentProfile? profile;

  @override
  State<EquipmentEditorPage> createState() => _EquipmentEditorPageState();
}

class _EquipmentEditorPageState extends State<EquipmentEditorPage> {
  late final TextEditingController _name;
  late final TextEditingController _aperture;
  late final TextEditingController _magnification;
  late final TextEditingController _focalLength;
  late final TextEditingController _eyepieces;
  late final TextEditingController _sensorW;
  late final TextEditingController _sensorH;
  late final TextEditingController _pixelUm;

  late OpticsKind _kind;
  late double _lightLossMag;
  late bool _hasEqMount;
  late bool _hasGuider;
  late Set<ObservingFilter> _filters;
  late SpectrographKind _spectrograph;

  bool _showErrors = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final EquipmentProfile? p = widget.profile;
    _kind = p?.opticsKind ?? OpticsKind.telescope;
    _lightLossMag = p?.lightLossMag ?? EquipmentProfile.defaultLightLoss(_kind);
    _name = TextEditingController(text: p?.name ?? '');
    _aperture = TextEditingController(
      text: p?.apertureMm == null ? '' : _numText(p!.apertureMm!),
    );
    _magnification = TextEditingController(
      text: p?.magnification == null ? '' : _numText(p!.magnification!),
    );
    _focalLength = TextEditingController(
      text: p?.focalLengthMm == null ? '' : _numText(p!.focalLengthMm!),
    );
    _eyepieces = TextEditingController(
      text: p == null || p.eyepieceFocalLengthsMm.isEmpty
          ? ''
          : p.eyepieceFocalLengthsMm.map(_numText).join(', '),
    );
    _sensorW = TextEditingController(
      text: p?.camera == null ? '' : _numText(p!.camera!.sensorWidthMm),
    );
    _sensorH = TextEditingController(
      text: p?.camera == null ? '' : _numText(p!.camera!.sensorHeightMm),
    );
    _pixelUm = TextEditingController(
      text: p?.camera == null ? '' : _numText(p!.camera!.pixelSizeUm),
    );
    _hasEqMount = p?.hasEquatorialMount ?? false;
    _hasGuider = p?.hasGuider ?? false;
    _filters = Set<ObservingFilter>.of(p?.filters ?? const <ObservingFilter>{});
    _spectrograph = p?.spectrograph ?? SpectrographKind.none;
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _name,
      _aperture,
      _magnification,
      _focalLength,
      _eyepieces,
      _sensorW,
      _sensorH,
      _pixelUm,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _numText(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();

  static double? _parseDouble(String raw) {
    final String t = raw.trim();
    if (t.isEmpty) {
      return null;
    }
    return double.tryParse(t);
  }

  /// Parses comma- or whitespace-separated eyepiece focal lengths.
  /// Returns null when the input is non-empty and contains invalid numbers.
  List<double>? _parseEyepieces() {
    final String raw = _eyepieces.text.trim();
    if (raw.isEmpty) {
      return const <double>[];
    }
    final List<String> tokens = raw
        .split(RegExp(r'[,\s]+'))
        .where((String s) => s.isNotEmpty)
        .toList();
    final List<double> values = <double>[];
    for (final String token in tokens) {
      final double? v = double.tryParse(token);
      if (v == null ||
          !v.isFinite ||
          v < EquipmentProfile.minEyepieceMm ||
          v > EquipmentProfile.maxEyepieceMm) {
        return null;
      }
      values.add(v);
    }
    return values;
  }

  ({CameraSpec? camera, String? error}) _parseCamera(AppLocalizations l10n) {
    final String wRaw = _sensorW.text.trim();
    final String hRaw = _sensorH.text.trim();
    final String pxRaw = _pixelUm.text.trim();
    if (wRaw.isEmpty && hRaw.isEmpty && pxRaw.isEmpty) {
      return (camera: null, error: null);
    }
    if (wRaw.isEmpty || hRaw.isEmpty || pxRaw.isEmpty) {
      return (camera: null, error: l10n.equipmentErrorCameraIncomplete);
    }
    final double? w = double.tryParse(wRaw);
    final double? h = double.tryParse(hRaw);
    final double? px = double.tryParse(pxRaw);
    if (w == null || h == null || px == null) {
      return (camera: null, error: l10n.equipmentErrorCameraIncomplete);
    }
    final EquipmentProblem? problem = CameraSpec.validate(
      sensorWidthMm: w,
      sensorHeightMm: h,
      pixelSizeUm: px,
    );
    if (problem == EquipmentProblem.cameraSensor) {
      return (camera: null, error: l10n.equipmentErrorCameraSensor);
    }
    if (problem == EquipmentProblem.cameraPixel) {
      return (camera: null, error: l10n.equipmentErrorCameraPixel);
    }
    return (
      camera: CameraSpec(sensorWidthMm: w, sensorHeightMm: h, pixelSizeUm: px),
      error: null,
    );
  }

  Map<EquipmentField, String> _errors(AppLocalizations l10n) {
    final Map<EquipmentField, String> e = <EquipmentField, String>{};
    final String name = _name.text.trim();
    if (name.isEmpty) {
      e[EquipmentField.name] = l10n.equipmentErrorName;
    } else if (name.length > EquipmentProfile.maxNameLength) {
      e[EquipmentField.name] = l10n.equipmentErrorNameLong(
        EquipmentProfile.maxNameLength,
      );
    }
    if (_kind != OpticsKind.nakedEye) {
      final double? ap = _parseDouble(_aperture.text);
      if (ap == null ||
          !ap.isFinite ||
          ap < EquipmentProfile.minApertureMm ||
          ap > EquipmentProfile.maxApertureMm) {
        e[EquipmentField.aperture] = l10n.equipmentErrorAperture;
      }
    }
    if (_kind == OpticsKind.binoculars) {
      final double? mag = _parseDouble(_magnification.text);
      if (mag == null ||
          !mag.isFinite ||
          mag < EquipmentProfile.minMagnification ||
          mag > EquipmentProfile.maxMagnification) {
        e[EquipmentField.magnification] = l10n.equipmentErrorMagnification;
      }
    }
    if (_kind == OpticsKind.telescope) {
      final String flRaw = _focalLength.text.trim();
      if (flRaw.isNotEmpty) {
        final double? fl = double.tryParse(flRaw);
        if (fl == null ||
            !fl.isFinite ||
            fl < EquipmentProfile.minFocalLengthMm ||
            fl > EquipmentProfile.maxFocalLengthMm) {
          e[EquipmentField.focalLength] = l10n.equipmentErrorFocalLength;
        }
      }
      if (_parseEyepieces() == null) {
        e[EquipmentField.eyepieces] = l10n.equipmentErrorEyepieces;
      }
      final ({CameraSpec? camera, String? error}) cam = _parseCamera(l10n);
      if (cam.error != null) {
        e[EquipmentField.camera] = cam.error!;
      }
    }
    return e;
  }

  /// Builds a temporary profile for the live optical summary when the optical
  /// fields are currently valid.
  EquipmentProfile? _previewProfile(AppLocalizations l10n) {
    final double? ap = _kind == OpticsKind.nakedEye
        ? null
        : _parseDouble(_aperture.text);
    final double? mag = _kind == OpticsKind.binoculars
        ? _parseDouble(_magnification.text)
        : null;
    final double? fl = _kind == OpticsKind.telescope
        ? _parseDouble(_focalLength.text)
        : null;
    final List<double> eps = _kind == OpticsKind.telescope
        ? (_parseEyepieces() ?? const <double>[])
        : const <double>[];
    final CameraSpec? cam = _kind == OpticsKind.telescope
        ? _parseCamera(l10n).camera
        : null;
    if (EquipmentProfile.validate(
          name: 'preview',
          opticsKind: _kind,
          apertureMm: ap,
          magnification: mag,
          focalLengthMm: fl,
          lightLossMag: _lightLossMag,
          eyepieceFocalLengthsMm: eps,
          camera: cam,
        ) !=
        null) {
      return null;
    }
    return EquipmentProfile(
      id: 'preview',
      name: 'preview',
      opticsKind: _kind,
      apertureMm: ap,
      magnification: mag,
      focalLengthMm: fl,
      lightLossMag: _lightLossMag,
      eyepieceFocalLengthsMm: eps,
      camera: cam,
      hasEquatorialMount: _hasEqMount,
      hasGuider: _hasGuider,
      filters: _filters,
      spectrograph: _spectrograph,
    );
  }

  Future<void> _pickPreset() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final EquipmentPreset? chosen = await showModalBottomSheet<EquipmentPreset>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) => const _PresetPickerSheet(),
    );
    if (chosen == null || !mounted) {
      return;
    }
    setState(() {
      _kind = chosen.opticsKind;
      _lightLossMag =
          chosen.lightLossMag ?? EquipmentProfile.defaultLightLoss(_kind);
      _name.text = EquipmentFormat.presetName(chosen, l10n);
      _aperture.text = chosen.apertureMm == null
          ? ''
          : _numText(chosen.apertureMm!);
      _magnification.text = chosen.magnification == null
          ? ''
          : _numText(chosen.magnification!);
      _focalLength.text = chosen.focalLengthMm == null
          ? ''
          : _numText(chosen.focalLengthMm!);
      _eyepieces.text = chosen.eyepieceFocalLengthsMm.map(_numText).join(', ');
      final CameraSpec? cam = chosen.camera;
      _sensorW.text = cam == null ? '' : _numText(cam.sensorWidthMm);
      _sensorH.text = cam == null ? '' : _numText(cam.sensorHeightMm);
      _pixelUm.text = cam == null ? '' : _numText(cam.pixelSizeUm);
      _filters = Set<ObservingFilter>.of(chosen.filters);
    });
    messenger.showSnackBar(SnackBar(content: Text(l10n.equipmentPresetFilled)));
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final EquipmentController equipment = EquipmentScope.of(context);
    final NavigatorState nav = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _showErrors = true);
    if (_errors(l10n).isNotEmpty) {
      return;
    }
    setState(() => _saving = true);
    final bool isTelescope = _kind == OpticsKind.telescope;
    final EquipmentProfile profile = EquipmentProfile(
      id: widget.profile?.id ?? equipment.newId(),
      name: _name.text.trim(),
      opticsKind: _kind,
      apertureMm: _kind == OpticsKind.nakedEye
          ? null
          : _parseDouble(_aperture.text),
      magnification: _kind == OpticsKind.binoculars
          ? _parseDouble(_magnification.text)
          : null,
      focalLengthMm: isTelescope ? _parseDouble(_focalLength.text) : null,
      lightLossMag: _lightLossMag,
      eyepieceFocalLengthsMm: isTelescope
          ? (_parseEyepieces() ?? const <double>[])
          : const <double>[],
      camera: isTelescope ? _parseCamera(l10n).camera : null,
      hasEquatorialMount: isTelescope && _hasEqMount,
      hasGuider: isTelescope && _hasGuider,
      filters: _filters,
      spectrograph: _spectrograph,
    );
    try {
      await equipment.put(profile);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.equipmentSaveFailed)));
      if (mounted) {
        setState(() => _saving = false);
      }
      return;
    }
    nav.pop(profile);
  }

  Future<void> _delete() async {
    final EquipmentProfile profile = widget.profile!;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final EquipmentController equipment = EquipmentScope.of(context);
    final NavigatorState nav = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.equipmentDeleteConfirm(profile.name)),
        content: Text(l10n.equipmentDeleteBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.dialogCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.equipmentDeleteAction),
          ),
        ],
      ),
    );
    if (ok != true) {
      return;
    }
    try {
      await equipment.remove(profile.id);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.equipmentSaveFailed)));
      return;
    }
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Map<EquipmentField, String> errors = _showErrors
        ? _errors(l10n)
        : const <EquipmentField, String>{};
    final EquipmentProfile? preview = _previewProfile(l10n);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.profile == null
              ? l10n.equipmentNewTitle
              : l10n.equipmentEditTitle,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: _saving ? null : _pickPreset,
            child: Text(l10n.equipmentPresetFill),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 72),
            children: <Widget>[
              TextField(
                key: const ValueKey<EquipmentField>(EquipmentField.name),
                controller: _name,
                decoration: InputDecoration(
                  labelText: l10n.equipmentName,
                  hintText: l10n.equipmentNameHint,
                  errorText: errors[EquipmentField.name],
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 20),
              Text(l10n.equipmentOpticsKind, style: text.labelLarge),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  for (final OpticsKind k in OpticsKind.values)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: k == OpticsKind.values.last ? 0 : 8,
                        ),
                        child: _ChoiceTile(
                          label: EquipmentFormat.opticsKind(k, l10n),
                          selected: _kind == k,
                          onTap: () => setState(() {
                            _kind = k;
                            _lightLossMag = EquipmentProfile.defaultLightLoss(
                              k,
                            );
                          }),
                        ),
                      ),
                    ),
                ],
              ),
              if (_kind != OpticsKind.nakedEye) ...<Widget>[
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey<EquipmentField>(EquipmentField.aperture),
                  controller: _aperture,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: sn.figures(),
                  decoration: InputDecoration(
                    labelText: l10n.equipmentAperture,
                    errorText: errors[EquipmentField.aperture],
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
              if (_kind == OpticsKind.binoculars) ...<Widget>[
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey<EquipmentField>(
                    EquipmentField.magnification,
                  ),
                  controller: _magnification,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: sn.figures(),
                  decoration: InputDecoration(
                    labelText: l10n.equipmentMagnification,
                    errorText: errors[EquipmentField.magnification],
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
              if (_kind == OpticsKind.telescope) ...<Widget>[
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey<EquipmentField>(
                    EquipmentField.focalLength,
                  ),
                  controller: _focalLength,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: sn.figures(),
                  decoration: InputDecoration(
                    labelText: l10n.equipmentFocalLength,
                    errorText: errors[EquipmentField.focalLength],
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey<EquipmentField>(EquipmentField.eyepieces),
                  controller: _eyepieces,
                  style: sn.figures(),
                  decoration: InputDecoration(
                    labelText: l10n.equipmentEyepieces,
                    hintText: l10n.equipmentEyepiecesHint,
                    errorText: errors[EquipmentField.eyepieces],
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
              if (preview != null) ...<Widget>[
                const SizedBox(height: 16),
                _OpticalSummaryStrip(profile: preview),
              ],
              if (_kind == OpticsKind.telescope) ...<Widget>[
                const SizedBox(height: 24),
                Divider(color: p.rule),
                const SizedBox(height: 16),
                Text(l10n.equipmentCameraHeading, style: text.labelLarge),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _sensorW,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: sn.figures(),
                        decoration: InputDecoration(
                          labelText: l10n.equipmentSensorWidth,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _sensorH,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: sn.figures(),
                        decoration: InputDecoration(
                          labelText: l10n.equipmentSensorHeight,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _pixelUm,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: sn.figures(),
                        decoration: InputDecoration(
                          labelText: l10n.equipmentPixelSize,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                if (errors[EquipmentField.camera] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      errors[EquipmentField.camera]!,
                      style: text.bodySmall?.copyWith(color: p.signal),
                    ),
                  ),
                const SizedBox(height: 20),
                Text(l10n.equipmentMountHeading, style: text.labelLarge),
                CheckboxListTile(
                  value: _hasEqMount,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l10n.equipmentEquatorialMount),
                  onChanged: (bool? v) =>
                      setState(() => _hasEqMount = v ?? false),
                ),
                CheckboxListTile(
                  value: _hasGuider,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l10n.equipmentGuider),
                  onChanged: (bool? v) =>
                      setState(() => _hasGuider = v ?? false),
                ),
              ],
              const SizedBox(height: 20),
              Divider(color: p.rule),
              const SizedBox(height: 16),
              Text(l10n.equipmentFiltersHeading, style: text.labelLarge),
              const SizedBox(height: 12),
              Text(
                l10n.equipmentSolarFiltersSubheading,
                style: text.labelMedium?.copyWith(color: p.muted),
              ),
              const SizedBox(height: 6),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(
                    left: BorderSide(color: p.signal, width: 3),
                    top: BorderSide(color: p.rule),
                    right: BorderSide(color: p.rule),
                    bottom: BorderSide(color: p.rule),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    l10n.equipmentSolarFilterWarning,
                    style: text.bodySmall?.copyWith(color: p.text),
                  ),
                ),
              ),
              for (final ObservingFilter f in ObservingFilter.values.where(
                (ObservingFilter f) => f.isSolar,
              ))
                CheckboxListTile(
                  value: _filters.contains(f),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                  title: Text(EquipmentFormat.filter(f, l10n)),
                  onChanged: (bool? v) => setState(() {
                    if (v ?? false) {
                      _filters.add(f);
                    } else {
                      _filters.remove(f);
                    }
                  }),
                ),
              const SizedBox(height: 12),
              Text(
                l10n.equipmentNightFiltersSubheading,
                style: text.labelMedium?.copyWith(color: p.muted),
              ),
              for (final ObservingFilter f in ObservingFilter.values.where(
                (ObservingFilter f) => !f.isSolar,
              ))
                CheckboxListTile(
                  value: _filters.contains(f),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                  title: Text(EquipmentFormat.filter(f, l10n)),
                  onChanged: (bool? v) => setState(() {
                    if (v ?? false) {
                      _filters.add(f);
                    } else {
                      _filters.remove(f);
                    }
                  }),
                ),
              const SizedBox(height: 16),
              Divider(color: p.rule),
              const SizedBox(height: 16),
              Text(l10n.equipmentSpectrographHeading, style: text.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final SpectrographKind s in SpectrographKind.values)
                    _ChoiceTile(
                      label: EquipmentFormat.spectrograph(s, l10n),
                      selected: _spectrograph == s,
                      onTap: () => setState(() => _spectrograph = s),
                    ),
                ],
              ),
              const SizedBox(height: 28),
              Row(
                children: <Widget>[
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.equipmentSave),
                  ),
                  if (widget.profile != null) ...<Widget>[
                    const Spacer(),
                    TextButton(
                      onPressed: _saving ? null : _delete,
                      style: TextButton.styleFrom(foregroundColor: p.signal),
                      child: Text(l10n.equipmentDelete),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? p.surface : p.background,
            border: Border.all(color: selected ? p.accent : p.rule),
            borderRadius: const BorderRadius.all(
              Radius.circular(AppTheme.radius),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: selected ? p.accent : p.text),
            ),
          ),
        ),
      ),
    );
  }
}

class _OpticalSummaryStrip extends StatelessWidget {
  const _OpticalSummaryStrip({required this.profile});

  final EquipmentProfile profile;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final double gain = profile.toInstrument().pointGainMag;
    final double? fr = profile.focalRatio;
    final List<double> powers = profile.eyepieceMagnifications;
    final ({double widthArcmin, double heightArcmin})? fov =
        profile.cameraFovArcmin;
    final double? scale = profile.imageScaleArcsecPerPx;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.equipmentSummaryHeading,
              style: text.labelMedium?.copyWith(color: p.muted),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: <Widget>[
                _FigureCell(
                  label: l10n.equipmentGainLabel,
                  value:
                      '${gain >= 0 ? '+' : '−'}${gain.abs().toStringAsFixed(1)} mag',
                ),
                if (fr != null)
                  _FigureCell(
                    label: l10n.equipmentFocalRatioLabel,
                    value: 'f/${fr.toStringAsFixed(1)}',
                  ),
                if (powers.isNotEmpty)
                  _FigureCell(
                    label: l10n.equipmentPowersLabel,
                    value: powers
                        .map((double m) => '${m.round()}×')
                        .join(' / '),
                  ),
                if (fov != null && scale != null)
                  _FigureCell(
                    label: l10n.equipmentCameraFovLabel,
                    value:
                        '${fov.widthArcmin.toStringAsFixed(1)}′×'
                        '${fov.heightArcmin.toStringAsFixed(1)}′ '
                        '(${scale.toStringAsFixed(2)}″/px)',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FigureCell extends StatelessWidget {
  const _FigureCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: p.muted),
        ),
        Text(value, style: sn.figures()),
      ],
    );
  }
}

class _PresetPickerSheet extends StatelessWidget {
  const _PresetPickerSheet();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Text(
                l10n.equipmentPresetsHeading,
                style: text.titleMedium,
              ),
            ),
            Divider(color: p.rule),
            Expanded(
              child: ListView.builder(
                itemCount: EquipmentPresets.all.length,
                itemBuilder: (BuildContext context, int i) {
                  final EquipmentPreset preset = EquipmentPresets.all[i];
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: p.rule)),
                    ),
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(preset),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              EquipmentFormat.presetName(preset, l10n),
                              style: text.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              EquipmentFormat.presetFigures(preset),
                              style: sn.figures(size: 12, muted: true),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
