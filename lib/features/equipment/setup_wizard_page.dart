import 'package:material_ui/material_ui.dart';

import '../../core/equipment/equipment_presets.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/geo/observing_site.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../location/locations_page.dart';
import '../location/site_controller.dart';
import '../location/site_editor_page.dart';
import 'equipment_controller.dart';
import 'equipment_editor_page.dart';
import 'equipment_presets_l10n.dart';

/// Three-step setup wizard: Location → Equipment → Experience level.
class SetupWizardPage extends StatefulWidget {
  const SetupWizardPage({super.key, this.onCompleted, this.firstRun = false});

  /// Opened by itself on the first launch: offers a visible way out.
  final bool firstRun;

  /// Called after saving when embedded rather than pushed onto a navigator.
  final VoidCallback? onCompleted;

  @override
  State<SetupWizardPage> createState() => _SetupWizardPageState();
}

class _SetupWizardPageState extends State<SetupWizardPage> {
  static const int _totalSteps = 3;

  int _step = 0;
  String? _selectedPresetId = EquipmentPresets.bino10x50.id;
  bool _addedCustomEquipment = false;
  ExperienceLevel _experience = ExperienceLevel.beginner;
  bool _initialized = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final EquipmentBook book = EquipmentScope.of(context).value;
      _experience = book.experienceLevel;
      if (book.selected != null) {
        // User already has an equipment profile; don't force adding a duplicate
        // preset unless they explicitly tap one.
        _selectedPresetId = null;
      }
    }
  }

  Future<void> _addCustomEquipment() async {
    final EquipmentProfile? created = await Navigator.of(context)
        .push<EquipmentProfile>(
          MaterialPageRoute<EquipmentProfile>(
            builder: (BuildContext _) => const EquipmentEditorPage(),
          ),
        );
    if (created != null && mounted) {
      setState(() {
        _addedCustomEquipment = true;
        _selectedPresetId = null;
      });
    }
  }

  Future<void> _finish() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final EquipmentController equipment = EquipmentScope.of(context);
    final NavigatorState nav = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);

    EquipmentProfile? profile;
    if (_selectedPresetId != null && !_addedCustomEquipment) {
      final EquipmentPreset? preset = EquipmentPresets.byId(_selectedPresetId!);
      if (preset != null) {
        profile = preset.toProfile(
          profileId: equipment.newId(),
          name: EquipmentFormat.presetName(preset, l10n),
        );
      }
    }

    try {
      await equipment.completeSetup(
        experienceLevel: _experience,
        profile: profile,
      );
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.equipmentSaveFailed)));
      if (mounted) {
        setState(() => _saving = false);
      }
      return;
    }

    if (widget.onCompleted != null) {
      widget.onCompleted!();
    } else if (nav.canPop()) {
      nav.pop(true);
    }
  }

  String _stepTitle(AppLocalizations l10n) => switch (_step) {
    0 => l10n.wizardStepLocation,
    1 => l10n.wizardStepEquipment,
    _ => l10n.wizardStepExperience,
  };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.wizardTitle),
        actions: <Widget>[
          if (widget.firstRun)
            TextButton(
              key: const ValueKey<String>('wizard-skip'),
              onPressed: _saving
                  ? null
                  : () => Navigator.of(context).maybePop(),
              child: Text(l10n.wizardSkip),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          '0${_step + 1} / 0$_totalSteps',
                          style: sn.figures(size: 12, muted: true),
                        ),
                        Text(
                          l10n.wizardStepCounter(_step + 1, _totalSteps),
                          style: text.labelMedium?.copyWith(color: p.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        for (int i = 0; i < _totalSteps; i++)
                          Expanded(
                            child: Container(
                              height: 2,
                              margin: EdgeInsets.only(
                                right: i == _totalSteps - 1 ? 0 : 6,
                              ),
                              color: i <= _step ? p.accent : p.rule,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(_stepTitle(l10n), style: text.headlineSmall),
                  ],
                ),
              ),
              Divider(color: p.rule),
              Expanded(
                child: switch (_step) {
                  0 => const _LocationStep(),
                  1 => _EquipmentStep(
                    selectedPresetId: _selectedPresetId,
                    onSelectPreset: (String id) => setState(() {
                      _selectedPresetId = id;
                      _addedCustomEquipment = false;
                    }),
                    onAddCustom: _addCustomEquipment,
                  ),
                  _ => _ExperienceStep(
                    selected: _experience,
                    onSelect: (ExperienceLevel level) =>
                        setState(() => _experience = level),
                  ),
                },
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: p.background,
                  border: Border(top: BorderSide(color: p.rule)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: <Widget>[
                      if (_step > 0)
                        TextButton(
                          onPressed: _saving
                              ? null
                              : () => setState(() => _step--),
                          child: Text(l10n.wizardBack),
                        ),
                      const Spacer(),
                      if (_step < _totalSteps - 1)
                        FilledButton(
                          onPressed: _saving
                              ? null
                              : () => setState(() => _step++),
                          child: Text(l10n.wizardNext),
                        )
                      else
                        FilledButton(
                          onPressed: _saving ? null : _finish,
                          child: Text(l10n.wizardFinish),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationStep extends StatelessWidget {
  const _LocationStep();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final SiteController sites = LocationScope.of(context).sites;

    return ListenableBuilder(
      listenable: sites,
      builder: (BuildContext context, Widget? _) {
        final ObservingSite? site = sites.value.selected;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Text(
              l10n.wizardStepLocationIntro,
              style: text.bodyMedium?.copyWith(color: p.muted),
            ),
            const SizedBox(height: 20),
            DecoratedBox(
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(
                  left: BorderSide(
                    color: site != null ? p.accent : p.rule,
                    width: 3,
                  ),
                  top: BorderSide(color: p.rule),
                  right: BorderSide(color: p.rule),
                  bottom: BorderSide(color: p.rule),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.wizardLocationCurrent,
                      style: text.labelMedium?.copyWith(color: p.muted),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      site?.name ?? l10n.homeNoLocation,
                      style: text.titleMedium,
                    ),
                    if (site != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        '${SkyFormat.latitude(site.latitudeDeg)}  '
                        '${SkyFormat.longitude(site.longitudeDeg)}  '
                        '${SkyFormat.elevation(site.elevationM)}',
                        style: sn.figures(size: 12, muted: true),
                      ),
                      Text(
                        site.timeZoneId,
                        style: sn.figures(size: 12, muted: true),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext _) => const SiteEditorPage(),
                    ),
                  ),
                  child: Text(l10n.wizardLocationAdd),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext _) => const LocationsPage(),
                    ),
                  ),
                  child: Text(l10n.wizardLocationManage),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _EquipmentStep extends StatelessWidget {
  const _EquipmentStep({
    required this.selectedPresetId,
    required this.onSelectPreset,
    required this.onAddCustom,
  });

  final String? selectedPresetId;
  final ValueChanged<String> onSelectPreset;
  final VoidCallback onAddCustom;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final EquipmentController equipment = EquipmentScope.of(context);

    return ListenableBuilder(
      listenable: equipment,
      builder: (BuildContext context, Widget? _) {
        final EquipmentProfile? current = equipment.value.selected;
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.wizardStepEquipmentIntro,
                    style: text.bodyMedium?.copyWith(color: p.muted),
                  ),
                  if (current != null && selectedPresetId == null) ...<Widget>[
                    const SizedBox(height: 12),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: p.surface,
                        border: Border(
                          left: BorderSide(color: p.accent, width: 3),
                          top: BorderSide(color: p.rule),
                          right: BorderSide(color: p.rule),
                          bottom: BorderSide(color: p.rule),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.end,
                              children: <Widget>[
                                Text(current.name, style: text.titleSmall),
                                Text(
                                  l10n.equipmentInUse,
                                  style: text.labelMedium?.copyWith(
                                    color: p.accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              EquipmentFormat.profileFigures(current),
                              style: sn.figures(size: 12, muted: true),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: onAddCustom,
                    child: Text(l10n.wizardEquipmentCustom),
                  ),
                ],
              ),
            ),
            Divider(color: p.rule),
            for (final EquipmentPreset preset in EquipmentPresets.all)
              _PresetRow(
                preset: preset,
                selected: preset.id == selectedPresetId,
                onTap: () => onSelectPreset(preset.id),
              ),
          ],
        );
      },
    );
  }
}

class _PresetRow extends StatelessWidget {
  const _PresetRow({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final EquipmentPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? p.surface : p.background,
        border: Border(
          bottom: BorderSide(color: p.rule),
          left: BorderSide(
            color: selected ? p.accent : Colors.transparent,
            width: 3,
          ),
        ),
      ),
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  EquipmentFormat.presetName(preset, l10n),
                  style: text.titleSmall?.copyWith(
                    color: selected ? p.accent : p.text,
                  ),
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
      ),
    );
  }
}

class _ExperienceStep extends StatelessWidget {
  const _ExperienceStep({required this.selected, required this.onSelect});

  final ExperienceLevel selected;
  final ValueChanged<ExperienceLevel> onSelect;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Text(
          l10n.wizardStepExperienceIntro,
          style: text.bodyMedium?.copyWith(color: p.muted),
        ),
        const SizedBox(height: 20),
        _ExperienceOption(
          title: l10n.experienceBeginner,
          description: l10n.experienceBeginnerDesc,
          selected: selected == ExperienceLevel.beginner,
          onTap: () => onSelect(ExperienceLevel.beginner),
        ),
        const SizedBox(height: 12),
        _ExperienceOption(
          title: l10n.experienceAdvanced,
          description: l10n.experienceAdvancedDesc,
          selected: selected == ExperienceLevel.advanced,
          onTap: () => onSelect(ExperienceLevel.advanced),
        ),
      ],
    );
  }
}

class _ExperienceOption extends StatelessWidget {
  const _ExperienceOption({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? p.surface : p.background,
            border: Border(
              left: BorderSide(color: selected ? p.accent : p.rule, width: 3),
              top: BorderSide(color: selected ? p.accent : p.rule),
              right: BorderSide(color: selected ? p.accent : p.rule),
              bottom: BorderSide(color: selected ? p.accent : p.rule),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: text.titleMedium?.copyWith(
                    color: selected ? p.accent : p.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: text.bodyMedium?.copyWith(color: p.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
