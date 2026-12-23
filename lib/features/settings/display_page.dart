import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../../core/sensors/screen_keep_awake.dart';
import '../../core/settings/display_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/locale_resolution.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../account/account_controller.dart';
import '../account/account_page.dart';
import '../ai/ai_controller.dart';
import '../ai/ai_settings_page.dart';
import '../privacy/privacy_controller.dart';
import '../privacy/privacy_page.dart';
import 'display_controller.dart';
import 'locale_controller.dart';
import 'screen_wake_controller.dart';
import 'update_widgets.dart';

/// Display preferences screen: night / paper / red-light appearance,
/// adjustable red-light brightness, and large-text observing mode.
class DisplayPage extends StatelessWidget {
  const DisplayPage({super.key});

  static const double _maxColumnWidth = 680;

  /// Desktop systems, where a keyboard is the normal thing.
  static bool get _hasKeyboard => switch (defaultTargetPlatform) {
    TargetPlatform.windows ||
    TargetPlatform.linux ||
    TargetPlatform.macOS => true,
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.fuchsia => false,
  };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DisplayController controller = DisplayScope.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    final ScreenWakeController? wake = ScreenKeepAwake.isSupported
        ? ScreenWakeScope.maybeOf(context)
        : null;
    final LocaleController? language = LocaleScope.maybeOf(context);
    final AccountController? account = AccountScope.showsEntries(context)
        ? AccountScope.maybeOf(context)
        : null;
    final String accountSubtitle = account == null
        ? l10n.accountSettingsEntryDesc
        : (account.isSignedIn
              ? l10n.accountSettingsEntrySignedIn(account.user!.email)
              : (!account.isConfigured
                    ? l10n.accountSettingsEntryOffline
                    : l10n.accountSettingsEntryDesc));

    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        final DisplaySettings settings = controller.value;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.displayTitle)),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxColumnWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (controller.readFailed) ...<Widget>[
                      _NoticeBanner(
                        message: l10n.displayReadFailed,
                        borderColor: p.signal,
                      ),
                      const SizedBox(height: 16),
                    ] else if (controller.saveFailed) ...<Widget>[
                      _NoticeBanner(
                        message: l10n.displaySaveFailed,
                        borderColor: p.signal,
                      ),
                      const SizedBox(height: 16),
                    ] else if (controller.sessionOnly) ...<Widget>[
                      _NoticeBanner(
                        message: l10n.displaySessionOnly,
                        borderColor: p.rule,
                      ),
                      const SizedBox(height: 16),
                    ],
                    _SectionHeading(label: l10n.displayAppearanceHeading),
                    const SizedBox(height: 8),
                    _OptionGroup(
                      children: <Widget>[
                        _OptionRow(
                          key: const ValueKey<String>(
                            'display-appearance-night',
                          ),
                          selected: settings.appearance == Appearance.night,
                          title: l10n.displayAppearanceNight,
                          description: l10n.displayAppearanceNightDesc,
                          onTap: () => unawaited(
                            controller.setAppearance(Appearance.night),
                          ),
                        ),
                        _OptionRow(
                          key: const ValueKey<String>('display-appearance-day'),
                          selected: settings.appearance == Appearance.day,
                          title: l10n.displayAppearanceDay,
                          description: l10n.displayAppearanceDayDesc,
                          onTap: () => unawaited(
                            controller.setAppearance(Appearance.day),
                          ),
                        ),
                        _OptionRow(
                          key: const ValueKey<String>('display-appearance-red'),
                          selected: settings.appearance == Appearance.red,
                          title: l10n.displayAppearanceRed,
                          description: l10n.displayAppearanceRedDesc,
                          onTap: () => unawaited(
                            controller.setAppearance(Appearance.red),
                          ),
                        ),
                      ],
                    ),
                    if (settings.isRedLight) ...<Widget>[
                      const SizedBox(height: 16),
                      _RedBrightnessPanel(
                        settings: settings,
                        onChanged: (double value) =>
                            unawaited(controller.setRedBrightness(value)),
                      ),
                    ],
                    if (wake != null) ...<Widget>[
                      const SizedBox(height: 16),
                      _KeepAwakePanel(controller: wake),
                    ],
                    if (language != null) ...<Widget>[
                      const SizedBox(height: 24),
                      _SectionHeading(label: l10n.displayLanguageHeading),
                      const SizedBox(height: 8),
                      _OptionGroup(
                        children: <Widget>[
                          _OptionRow(
                            key: const ValueKey<String>(
                              'display-language-system',
                            ),
                            selected: language.value == null,
                            title: l10n.displayLanguageSystem,
                            description: l10n.displayLanguageSystemDesc,
                            onTap: () => unawaited(language.select(null)),
                          ),
                          for (final Locale locale in appLocales)
                            _OptionRow(
                              key: ValueKey<String>(
                                'display-language-${locale.toLanguageTag()}',
                              ),
                              selected: language.value == locale,
                              // Each language names itself, so it can be found
                              // from a language one cannot read.
                              title: lookupAppLocalizations(locale)
                                  .displayLanguageOwnName,
                              onTap: () => unawaited(language.select(locale)),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                    _SectionHeading(label: l10n.displayTextSizeHeading),
                    const SizedBox(height: 8),
                    _OptionGroup(
                      children: <Widget>[
                        _OptionRow(
                          key: const ValueKey<String>(
                            'display-textsize-standard',
                          ),
                          selected: settings.textSize == TextSizeMode.standard,
                          title: l10n.displayTextSizeStandard,
                          trailingFigure: '${TextSizeMode.standard.percent}%',
                          description: l10n.displayTextSizeStandardDesc,
                          onTap: () => unawaited(
                            controller.setTextSize(TextSizeMode.standard),
                          ),
                        ),
                        _OptionRow(
                          key: const ValueKey<String>('display-textsize-large'),
                          selected: settings.textSize == TextSizeMode.large,
                          title: l10n.displayTextSizeLarge,
                          trailingFigure: '${TextSizeMode.large.percent}%',
                          description: l10n.displayTextSizeLargeDesc,
                          onTap: () => unawaited(
                            controller.setTextSize(TextSizeMode.large),
                          ),
                        ),
                        _OptionRow(
                          key: const ValueKey<String>(
                            'display-textsize-extralarge',
                          ),
                          selected:
                              settings.textSize == TextSizeMode.extraLarge,
                          title: l10n.displayTextSizeExtraLarge,
                          trailingFigure: '${TextSizeMode.extraLarge.percent}%',
                          description: l10n.displayTextSizeExtraLargeDesc,
                          onTap: () => unawaited(
                            controller.setTextSize(TextSizeMode.extraLarge),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _SectionHeading(label: l10n.displayPreviewHeading),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: p.surface,
                        border: Border.all(color: p.rule),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppTheme.radius),
                        ),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: 10,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                'M42',
                                style: sn
                                    .figures(size: 14)
                                    .copyWith(
                                      color: p.accent,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                              Text(
                                l10n.displayPreviewName,
                                style: tt.titleMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.displayPreviewFigures,
                            style: sn.figures(size: 12, muted: true),
                          ),
                          const SizedBox(height: 8),
                          Text(l10n.displayPreviewNote, style: tt.bodyMedium),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _SectionHeading(label: l10n.weatherSettingsHeading),
                    const SizedBox(height: 8),
                    Container(
                      key: const ValueKey<String>('display-weather-section'),
                      decoration: BoxDecoration(
                        color: p.surface,
                        border: Border.all(color: p.rule),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppTheme.radius),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  l10n.weatherSettingsToggleTitle,
                                  style: tt.titleSmall,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Switch(
                                key: const ValueKey<String>(
                                  'display-weather-switch',
                                ),
                                value: settings.weatherForecastEnabled,
                                onChanged: (bool value) => unawaited(
                                  controller.setWeatherForecastEnabled(value),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(l10n.weatherPrivacyNote, style: tt.bodySmall),
                          const SizedBox(height: 6),
                          Text(
                            l10n.weatherAttributionLicense,
                            style: sn.figures(size: 12, muted: true),
                          ),
                        ],
                      ),
                    ),
                    if (account != null) ...<Widget>[
                      const SizedBox(height: 24),
                      _SectionHeading(label: l10n.accountTitle),
                      const SizedBox(height: 8),
                      InkWell(
                        key: const ValueKey<String>('display-account-entry'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext _) => const AccountPage(),
                          ),
                        ),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppTheme.radius),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: p.surface,
                            border: Border.all(color: p.rule),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(AppTheme.radius),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      l10n.accountTitle,
                                      style: tt.titleSmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      accountSubtitle,
                                      key: const ValueKey<String>(
                                        'display-account-subtitle',
                                      ),
                                      style: tt.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: p.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (PrivacyScope.maybeOf(context) != null) ...<Widget>[
                      const SizedBox(height: 24),
                      _SectionHeading(label: l10n.privacyTitle),
                      const SizedBox(height: 8),
                      InkWell(
                        key: const ValueKey<String>('display-privacy-entry'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext _) => const PrivacyPage(),
                          ),
                        ),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppTheme.radius),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: p.surface,
                            border: Border.all(color: p.rule),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(AppTheme.radius),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      l10n.privacyTitle,
                                      style: tt.titleSmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      account == null
                                          ? l10n.privacySettingsEntryDescLocal
                                          : l10n.privacySettingsEntryDesc,
                                      style: tt.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: p.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (AiScope.maybeOf(context) != null) ...<Widget>[
                      const SizedBox(height: 24),
                      _SectionHeading(label: l10n.aiSettingsTitle),
                      const SizedBox(height: 8),
                      InkWell(
                        key: const ValueKey<String>('display-ai-entry'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (BuildContext _) => const AiSettingsPage(),
                          ),
                        ),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppTheme.radius),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: p.surface,
                            border: Border.all(color: p.rule),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(AppTheme.radius),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      l10n.aiSettingsTitle,
                                      style: tt.titleSmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      l10n.aiSettingsEntryDesc,
                                      style: tt.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: p.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (_hasKeyboard) ...<Widget>[
                      const SizedBox(height: 24),
                      _SectionHeading(label: l10n.keyboardHelpHeading),
                      const SizedBox(height: 8),
                      const _KeyboardHelp(),
                    ],
                    const SizedBox(height: 24),
                    const AboutUpdateSection(),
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

/// Android only: whether red-light mode keeps the screen on.
class _KeepAwakePanel extends StatelessWidget {
  const _KeepAwakePanel({required this.controller});

  final ScreenWakeController controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(l10n.displayKeepAwakeTitle, style: tt.titleSmall),
                ),
                const SizedBox(width: 12),
                Switch(
                  key: const ValueKey<String>('display-keep-awake-switch'),
                  value: controller.keepAwakeInRedMode,
                  onChanged: (bool value) =>
                      unawaited(controller.setKeepAwakeInRedMode(value)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(l10n.displayKeepAwakeNote, style: tt.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _KeyboardHelp extends StatelessWidget {
  const _KeyboardHelp();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;
    final List<(String, String)> rows = <(String, String)>[
      (l10n.keyboardHelpMoveKeys, l10n.keyboardHelpMove),
      (l10n.keyboardHelpActivateKeys, l10n.keyboardHelpActivate),
      ('Esc', l10n.keyboardHelpBack),
      ('Ctrl+1', l10n.tonightNavLabel),
      ('Ctrl+2', l10n.solarNavLabel),
      ('Ctrl+3', l10n.spectrumNavLabel),
      ('Ctrl+4', l10n.tutorialsNavLabel),
      ('Ctrl+R', l10n.keyboardHelpRedLight),
    ];
    return Container(
      key: const ValueKey<String>('display-keyboard-help'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final (String keys, String action) in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      flex: 2,
                      child: Text(keys, style: sn.figures(size: 12)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(flex: 3, child: Text(action, style: tt.bodySmall)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          Text(l10n.keyboardHelpNote, style: tt.bodySmall),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    final Palette p = StarNoteTheme.of(context).palette;
    return Text(
      label,
      style: tt.labelLarge?.copyWith(color: p.muted, letterSpacing: 0.4),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({required this.message, required this.borderColor});

  final String message;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: borderColor),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      padding: const EdgeInsets.all(12),
      child: Text(message, style: tt.bodySmall?.copyWith(color: p.text)),
    );
  }
}

class _OptionGroup extends StatelessWidget {
  const _OptionGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, thickness: 1, color: p.rule),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    super.key,
    required this.selected,
    required this.title,
    required this.onTap,
    this.description,
    this.trailingFigure,
  });

  final bool selected;
  final String title;
  final String? description;
  final String? trailingFigure;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: _RadioMark(selected: selected),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            title,
                            style: tt.titleSmall?.copyWith(
                              color: selected ? p.accent : p.text,
                            ),
                          ),
                        ),
                        if (trailingFigure != null) ...<Widget>[
                          const SizedBox(width: 8),
                          Text(
                            trailingFigure!,
                            style: sn
                                .figures(size: 12, muted: !selected)
                                .copyWith(color: selected ? p.accent : p.muted),
                          ),
                        ],
                      ],
                    ),
                    if (description != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(description!, style: tt.bodySmall),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadioMark extends StatelessWidget {
  const _RadioMark({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return SizedBox(
      width: 16,
      height: 16,
      child: CustomPaint(
        painter: _RadioMarkPainter(
          selected: selected,
          ringColor: selected ? p.accent : p.muted,
          dotColor: p.accent,
        ),
      ),
    );
  }
}

class _RadioMarkPainter extends CustomPainter {
  const _RadioMarkPainter({
    required this.selected,
    required this.ringColor,
    required this.dotColor,
  });

  final bool selected;
  final Color ringColor;
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final Paint ring = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, size.width / 2 - 1, ring);
    if (selected) {
      final Paint dot = Paint()
        ..color = dotColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, size.width / 4, dot);
    }
  }

  @override
  bool shouldRepaint(_RadioMarkPainter old) =>
      old.selected != selected ||
      old.ringColor != ringColor ||
      old.dotColor != dotColor;
}

class _RedBrightnessPanel extends StatelessWidget {
  const _RedBrightnessPanel({required this.settings, required this.onChanged});

  final DisplaySettings settings;
  final ValueChanged<double> onChanged;

  static const List<({double value, String key})> _presets =
      <({double value, String key})>[
        (value: 0.40, key: 'dark'),
        (value: 0.70, key: 'medium'),
        (value: 1.00, key: 'full'),
      ];

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme tt = Theme.of(context).textTheme;

    String presetLabel(String key) => switch (key) {
      'dark' => l10n.displayRedBrightnessDarkSite,
      'medium' => l10n.displayRedBrightnessMedium,
      _ => l10n.displayRedBrightnessFull,
    };

    return Container(
      key: const ValueKey<String>('display-red-brightness-panel'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: const BorderRadius.all(Radius.circular(AppTheme.radius)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.displayRedBrightnessHeading,
                  style: tt.titleSmall,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.displayRedBrightnessValue(settings.redBrightnessPercent),
                key: const ValueKey<String>('display-red-brightness-value'),
                style: sn.figures(size: 14).copyWith(color: p.accent),
              ),
            ],
          ),
          Slider(
            key: const ValueKey<String>('display-red-brightness-slider'),
            value: settings.redBrightness,
            min: Palette.minRedBrightness,
            divisions: 13,
            onChanged: onChanged,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final ({double value, String key}) preset in _presets)
                _PresetButton(
                  key: ValueKey<String>('display-red-preset-${preset.key}'),
                  label:
                      '${presetLabel(preset.key)} ${(preset.value * 100).round()}%',
                  selected:
                      (settings.redBrightness - preset.value).abs() < 0.03,
                  onTap: () => onChanged(preset.value),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(l10n.displayRedLightNote, style: tt.bodySmall),
        ],
      ),
    );
  }
}

class _PresetButton extends StatelessWidget {
  const _PresetButton({
    super.key,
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
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: selected ? p.accent : p.rule),
        foregroundColor: selected ? p.accent : p.text,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        minimumSize: const Size(0, 32),
      ),
      child: Text(label),
    );
  }
}

/// 1.5px stroke astronomical red-light toggle mark used in the AppBar.
///
/// Drawn as a clean circle with an inner aperture ring when off, and filled
/// inner disc when red-light mode is active; uses only theme palette colors.
class RedLightToggleIcon extends StatelessWidget {
  const RedLightToggleIcon({super.key, required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return SizedBox(
      width: 18,
      height: 18,
      child: CustomPaint(
        painter: _RedLightToggleIconPainter(
          active: active,
          color: active ? p.accent : p.muted,
        ),
      ),
    );
  }
}

class _RedLightToggleIconPainter extends CustomPainter {
  const _RedLightToggleIconPainter({required this.active, required this.color});

  final bool active;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double outer = size.width / 2 - 1.25;
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, outer, stroke);
    if (active) {
      final Paint fill = Paint()..color = color;
      canvas.drawCircle(center, outer * 0.52, fill);
    } else {
      canvas.drawCircle(center, outer * 0.45, stroke);
    }
  }

  @override
  bool shouldRepaint(_RedLightToggleIconPainter old) =>
      old.active != active || old.color != color;
}
