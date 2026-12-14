import 'package:material_ui/material_ui.dart';

import '../../core/equipment/equipment_profile.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'equipment_controller.dart';
import 'equipment_editor_page.dart';
import 'equipment_presets_l10n.dart';
import 'setup_wizard_page.dart';

/// Saved equipment profiles and experience level. Tapping a row puts that
/// equipment in use and goes back.
class EquipmentPage extends StatelessWidget {
  const EquipmentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final EquipmentController equipment = EquipmentScope.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.equipmentTitle),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (BuildContext _) => const SetupWizardPage(),
              ),
            ),
            child: Text(l10n.equipmentWizardAction),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (BuildContext _) => const EquipmentEditorPage(),
              ),
            ),
            child: Text(l10n.equipmentAdd),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListenableBuilder(
            listenable: equipment,
            builder: (BuildContext context, Widget? _) {
              final EquipmentBook book = equipment.value;
              final String? setAside = equipment.setAsidePath;
              return ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: <Widget>[
                  if (equipment.sessionOnly)
                    _Note(text: l10n.equipmentSessionOnly, warning: true),
                  if (equipment.readFailed)
                    _Note(text: l10n.equipmentReadFailed, warning: true),
                  if (setAside != null)
                    _Note(
                      text: l10n.equipmentSetAside(setAside),
                      warning: true,
                    ),
                  _ExperienceBar(
                    level: book.experienceLevel,
                    onChanged: (ExperienceLevel level) async {
                      final ScaffoldMessengerState messenger =
                          ScaffoldMessenger.of(context);
                      try {
                        await equipment.setExperienceLevel(level);
                      } on Exception {
                        messenger.showSnackBar(
                          SnackBar(content: Text(l10n.equipmentSaveFailed)),
                        );
                      }
                    },
                  ),
                  if (equipment.loaded && book.profiles.isEmpty)
                    _Note(text: l10n.equipmentEmpty),
                  for (final EquipmentProfile profile in book.profiles)
                    _EquipmentRow(
                      profile: profile,
                      inUse: profile.id == book.selectedId,
                      onSelect: () async {
                        final NavigatorState nav = Navigator.of(context);
                        final ScaffoldMessengerState messenger =
                            ScaffoldMessenger.of(context);
                        try {
                          await equipment.select(profile.id);
                        } on Exception {
                          messenger.showSnackBar(
                            SnackBar(content: Text(l10n.equipmentSaveFailed)),
                          );
                        }
                        if (nav.canPop()) {
                          nav.pop();
                        }
                      },
                      onEdit: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext _) =>
                              EquipmentEditorPage(profile: profile),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.warning = false});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: warning ? p.signal : p.muted),
      ),
    );
  }
}

class _ExperienceBar extends StatelessWidget {
  const _ExperienceBar({required this.level, required this.onChanged});

  final ExperienceLevel level;
  final ValueChanged<ExperienceLevel> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              l10n.experienceHeading,
              style: text.labelLarge?.copyWith(color: p.muted),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final ExperienceLevel option in ExperienceLevel.values)
                  Semantics(
                    selected: option == level,
                    button: true,
                    child: InkWell(
                      onTap: () => onChanged(option),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: option == level ? p.surface : p.background,
                          border: Border.all(
                            color: option == level ? p.accent : p.rule,
                          ),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(AppTheme.radius),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Text(
                            EquipmentFormat.experience(option, l10n),
                            style: text.labelMedium?.copyWith(
                              color: option == level ? p.accent : p.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EquipmentRow extends StatelessWidget {
  const _EquipmentRow({
    required this.profile,
    required this.inUse,
    required this.onSelect,
    required this.onEdit,
  });

  final EquipmentProfile profile;
  final bool inUse;
  final VoidCallback onSelect;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final List<String> tags = <String>[
      if (profile.hasSolarFilter) l10n.equipmentSolarSafeTag,
      if (profile.spectrograph != SpectrographKind.none)
        EquipmentFormat.spectrograph(profile.spectrograph, l10n),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: p.rule),
          left: BorderSide(
            color: inUse ? p.accent : Colors.transparent,
            width: 3,
          ),
        ),
      ),
      child: Semantics(
        selected: inUse,
        button: true,
        child: InkWell(
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 8, 12),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 8,
                        children: <Widget>[
                          Text(profile.name, style: text.titleMedium),
                          if (inUse)
                            Text(
                              l10n.equipmentInUse,
                              style: text.labelMedium?.copyWith(
                                color: p.accent,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        EquipmentFormat.profileFigures(profile),
                        style: sn.figures(size: 12, muted: true),
                      ),
                      if (tags.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          tags.join(l10n.listSeparator),
                          style: text.bodySmall?.copyWith(color: p.muted),
                        ),
                      ],
                    ],
                  ),
                ),
                TextButton(onPressed: onEdit, child: Text(l10n.equipmentEdit)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
