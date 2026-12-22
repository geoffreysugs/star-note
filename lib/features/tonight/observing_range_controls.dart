import 'package:material_ui/material_ui.dart';

import '../../core/plan/tonight_plan.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';

/// Asks for the part of the night to plan; null when cancelled.
Future<ObservingTimeRange?> showObservingRangeDialog(
  BuildContext context, {
  ObservingTimeRange? initial,
}) => showDialog<ObservingTimeRange>(
  context: context,
  builder: (BuildContext _) => _RangeDialog(initial: initial),
);

class _RangeDialog extends StatefulWidget {
  const _RangeDialog({this.initial});

  final ObservingTimeRange? initial;

  @override
  State<_RangeDialog> createState() => _RangeDialogState();
}

class _RangeDialogState extends State<_RangeDialog> {
  late final TextEditingController _start = TextEditingController(
    text: ObservingTimeRange.formatClock(
      widget.initial?.startMinute ?? 20 * 60,
    ),
  );
  late final TextEditingController _end = TextEditingController(
    text: ObservingTimeRange.formatClock(
      widget.initial?.endMinute ?? 23 * 60 + 30,
    ),
  );
  bool _invalid = false;

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  void _apply() {
    final int? start = ObservingTimeRange.parseClock(_start.text);
    final int? end = ObservingTimeRange.parseClock(_end.text);
    if (start == null ||
        end == null ||
        !ObservingTimeRange.isValid(start, end)) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(ObservingTimeRange(start, end));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    Widget field(String key, TextEditingController c, String label) =>
        TextField(
          key: ValueKey<String>(key),
          controller: c,
          style: StarNoteTheme.of(context).figures(),
          keyboardType: TextInputType.datetime,
          decoration: InputDecoration(labelText: label),
          onSubmitted: (_) => _apply(),
        );

    return AlertDialog(
      scrollable: true,
      title: Text(l10n.tonightRangeButton),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.rangeDialogHelp,
            style: text.bodySmall?.copyWith(color: p.muted),
          ),
          const SizedBox(height: 8),
          field('range-start', _start, l10n.rangeDialogStart),
          const SizedBox(height: 8),
          field('range-end', _end, l10n.rangeDialogEnd),
          if (_invalid) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              l10n.rangeDialogInvalid,
              key: const ValueKey<String>('range-invalid'),
              style: text.bodySmall?.copyWith(color: p.signal),
            ),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.dialogCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('range-apply'),
          onPressed: _apply,
          child: Text(l10n.rangeDialogApply),
        ),
      ],
    );
  }
}

/// The message for a range that is not fully usable; null when there is none.
String? rangeStatusMessage(RangeStatus status, AppLocalizations l10n) =>
    switch (status) {
      RangeStatus.none || RangeStatus.dark => null,
      RangeStatus.twilight => l10n.rangeStatusTwilight,
      RangeStatus.daylight => l10n.rangeStatusDaylight,
      RangeStatus.skipped => l10n.rangeStatusSkipped,
    };
