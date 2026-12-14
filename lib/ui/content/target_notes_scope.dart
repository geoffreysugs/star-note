import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';

import '../../core/content/target_notes.dart';
import '../../core/content/tutorial.dart';
import '../../core/content/tutorial_library.dart';
import '../../core/equipment/equipment_profile.dart';

/// Loads and caches the bundled [TargetNotesLibrary] for detail screens.
///
/// Failures leave [value] as `null` so views fall back smoothly to their
/// dynamic ephemeris/category notes without blocking the UI.
class TargetNotesController extends ValueNotifier<TargetNotesLibrary?> {
  TargetNotesController({
    ContentReader? reader,
    TargetNotesLibrary? initialLibrary,
  }) : _reader = reader ?? rootBundle.loadString,
       super(initialLibrary);

  final ContentReader _reader;
  Future<void>? _loadFuture;
  bool _disposed = false;

  /// Loads `assets/data/target_notes.json` once; safe to call repeatedly.
  Future<void> load() {
    if (_disposed || value != null) {
      return Future<void>.value();
    }
    return _loadFuture ??= _loadInternal();
  }

  Future<void> _loadInternal() async {
    try {
      final TargetNotesLibrary lib = await TargetNotesLibrary.load(_reader);
      if (!_disposed) {
        value = lib;
      }
    } on Object {
      _loadFuture = null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Provides [TargetNotesController] to descendant widgets.
class TargetNotesScope extends InheritedWidget {
  const TargetNotesScope({
    required this.controller,
    required super.child,
    super.key,
  });

  final TargetNotesController controller;

  static TargetNotesController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<TargetNotesScope>()
      ?.controller;

  @override
  bool updateShouldNotify(TargetNotesScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Maps an app [Locale] to the pre-generated content language key.
ContentLang contentLangForLocale(Locale locale) =>
    locale.languageCode == 'zh' ? ContentLang.zhTW : ContentLang.en;

/// Maps an [ExperienceLevel] to the pre-generated target note depth.
TargetNoteDepth targetNoteDepthForLevel(ExperienceLevel level) =>
    level == ExperienceLevel.advanced
    ? TargetNoteDepth.advanced
    : TargetNoteDepth.beginner;
