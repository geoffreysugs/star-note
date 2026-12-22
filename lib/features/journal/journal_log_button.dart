import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/journal/journal.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate;
import '../../l10n/generated/app_localizations.dart';
import 'journal_controller.dart';
import 'journal_editor_page.dart';

/// Records an observation from a module page and opens it in the journal
/// editor. When the date already has an entry it opens that one instead, so
/// a second tap never makes a duplicate. Hidden when there is no journal.
class JournalLogButton extends StatelessWidget {
  const JournalLogButton({
    required this.targetId,
    required this.kind,
    required this.date,
    required this.onLog,
    super.key,
  });

  final String targetId;
  final JournalObservationKind kind;
  final LocalDate date;

  /// Saves a new entry, returning `null` on failure.
  final Future<JournalEntry?> Function(JournalController journal) onLog;

  Future<void> _press(BuildContext context, JournalController journal) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    final JournalEntry? entry =
        journal.entryForTarget(targetId, date, kind: kind) ??
        await onLog(journal);
    if (!navigator.mounted) {
      return;
    }
    if (entry == null) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.journalLogFailed)));
      return;
    }
    // The user may have left this page while the entry was being saved.
    if (!context.mounted) {
      return;
    }
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (BuildContext _) => JournalEditorPage(entryId: entry.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final JournalController? journal = JournalScope.maybeOf(context);
    if (journal == null) {
      return const SizedBox.shrink();
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: journal,
      builder: (BuildContext context, Widget? _) {
        final bool logged =
            journal.entryForTarget(targetId, date, kind: kind) != null;
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            key: const ValueKey<String>('journal-log-observation'),
            onPressed: journal.isLogging(targetId, date)
                ? null
                : () => unawaited(_press(context, journal)),
            child: Text(
              logged ? l10n.journalOpenLogged : l10n.journalLogObservation,
            ),
          ),
        );
      },
    );
  }
}
