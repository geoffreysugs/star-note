import 'dart:async' show unawaited;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/theme/app_theme.dart';
import '../settings/display_controller.dart';
import 'section_icons.dart';

/// Where the shell tells the keyboard layer how to switch sections.
class KeyboardSections {
  ValueChanged<AppSection>? select;
}

class KeyboardSectionsScope extends InheritedWidget {
  const KeyboardSectionsScope({
    required this.sections,
    required super.child,
    super.key,
  });

  final KeyboardSections sections;

  static KeyboardSections? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<KeyboardSectionsScope>()
      ?.sections;

  @override
  bool updateShouldNotify(KeyboardSectionsScope oldWidget) =>
      oldWidget.sections != sections;
}

/// Keys that open the four sections, in [AppSection] order.
const List<LogicalKeyboardKey> kSectionShortcutKeys = <LogicalKeyboardKey>[
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
];

const List<LogicalKeyboardKey> _numpadKeys = <LogicalKeyboardKey>[
  LogicalKeyboardKey.numpad1,
  LogicalKeyboardKey.numpad2,
  LogicalKeyboardKey.numpad3,
  LogicalKeyboardKey.numpad4,
];

/// App-wide keyboard use. Sits above the navigator, so it sees the keys no
/// focused control wanted:
///
/// - Escape closes a menu or dialog that can be dismissed, leaves a text
///   field, and otherwise goes back like the back button.
/// - Ctrl+1 to Ctrl+4 switch sections on the main screen.
/// - Ctrl+R turns red light on or off.
///
/// It also draws the focus mark, see [_FocusRing].
class AppKeyboard extends StatefulWidget {
  const AppKeyboard({
    required this.navigatorKey,
    required this.display,
    required this.child,
    super.key,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final DisplayController display;
  final Widget child;

  @override
  State<AppKeyboard> createState() => _AppKeyboardState();
}

class _AppKeyboardState extends State<AppKeyboard> {
  final KeyboardSections _sections = KeyboardSections();

  static bool get _typing {
    final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
    return focused != null &&
        (focused.widget is EditableText ||
            focused.findAncestorWidgetOfExactType<EditableText>() != null);
  }

  Route<dynamic>? _topRoute(NavigatorState navigator) {
    Route<dynamic>? top;
    navigator.popUntil((Route<dynamic> route) {
      top = route;
      return true;
    });
    return top;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final HardwareKeyboard keys = HardwareKeyboard.instance;
    final bool control = keys.isControlPressed;
    // Ctrl+Alt is AltGr on some Windows layouts.
    final bool otherModifier =
        keys.isAltPressed || keys.isMetaPressed || keys.isShiftPressed;
    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.escape && !control && !otherModifier) {
      return _escape();
    }
    if (!control || otherModifier || _typing) {
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.keyR) {
      unawaited(widget.display.toggleRedLight());
      return KeyEventResult.handled;
    }
    int index = kSectionShortcutKeys.indexOf(key);
    if (index < 0) {
      index = _numpadKeys.indexOf(key);
    }
    final ValueChanged<AppSection>? select = _sections.select;
    final NavigatorState? navigator = widget.navigatorKey.currentState;
    if (index < 0 || select == null || navigator == null) {
      return KeyEventResult.ignored;
    }
    // Leaving a sub-page from here could throw away what was typed into it.
    if (!(_topRoute(navigator)?.isFirst ?? false)) {
      return KeyEventResult.ignored;
    }
    select(AppSection.values[index]);
    return KeyEventResult.handled;
  }

  KeyEventResult _escape() {
    // Checked first: a text field claims Escape for its selection toolbar.
    if (_typing) {
      FocusManager.instance.primaryFocus?.unfocus();
      return KeyEventResult.handled;
    }
    final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
    if (focused != null) {
      const DismissIntent intent = DismissIntent();
      final Action<DismissIntent>? action = Actions.maybeFind<DismissIntent>(
        focused,
        intent: intent,
      );
      if (action != null &&
          (action is ContextAction<DismissIntent>
              ? action.isEnabled(intent, focused)
              : action.isEnabled(intent))) {
        Actions.of(focused).invokeAction(action, intent, focused);
        return KeyEventResult.handled;
      }
    }
    final NavigatorState? navigator = widget.navigatorKey.currentState;
    if (navigator == null) {
      return KeyEventResult.ignored;
    }
    // A dialog that may not be tapped away may not be escaped either.
    final Route<dynamic>? top = _topRoute(navigator);
    if (top is PopupRoute<dynamic> && !top.barrierDismissible) {
      return KeyEventResult.handled;
    }
    // maybePop respects pages that ask before they are left.
    unawaited(navigator.maybePop());
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: KeyboardSectionsScope(
        sections: _sections,
        child: _FocusRing(child: widget.child),
      ),
    );
  }
}

/// An outline around the focused control while the keyboard is in use.
///
/// Material's own focus tint is faint, and invisible on rows that paint their
/// own background. One outline drawn over everything, in the text colour of
/// the current palette, works for every control in all three appearances.
class _FocusRing extends StatefulWidget {
  const _FocusRing({required this.child});

  final Widget child;

  @override
  State<_FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<_FocusRing> {
  bool _keyboard = false;
  Rect? _rect;

  static final Set<LogicalKeyboardKey> _navigationKeys = <LogicalKeyboardKey>{
    LogicalKeyboardKey.tab,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
  };

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_watchKeys);
    FocusManager.instance.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback(_follow);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_watchKeys);
    FocusManager.instance.removeListener(_refresh);
    super.dispose();
  }

  /// Only watches; the key still reaches whoever handles it.
  bool _watchKeys(KeyEvent event) {
    if (event is KeyDownEvent && _navigationKeys.contains(event.logicalKey)) {
      _keyboard = true;
      _refresh();
    }
    return false;
  }

  void _refresh() {
    if (mounted) {
      WidgetsBinding.instance.scheduleFrame();
    }
  }

  void _pointerDown() {
    _keyboard = false;
    _refresh();
  }

  /// Runs after every frame the app draws, so the outline follows scrolling
  /// and layout changes without asking for frames of its own.
  void _follow(Duration _) {
    if (!mounted) {
      return;
    }
    final Rect? next = _keyboard ? _focusedRect() : null;
    if (next != _rect) {
      setState(() => _rect = next);
    }
    WidgetsBinding.instance.addPostFrameCallback(_follow);
  }

  Rect? _focusedRect() {
    final FocusNode? node = FocusManager.instance.primaryFocus;
    final BuildContext? focused = node?.context;
    final RenderObject? own = context.findRenderObject();
    if (node == null ||
        node is FocusScopeNode ||
        node.skipTraversal ||
        focused == null ||
        !focused.mounted ||
        own is! RenderBox) {
      return null;
    }
    // A text field is marked around its decoration, not the bare text.
    RenderObject? target = focused.findRenderObject();
    focused.visitAncestorElements((Element element) {
      if (element.widget is InputDecorator) {
        target = element.findRenderObject();
        return false;
      }
      return element.widget is! Scaffold;
    });
    Rect? rect = _globalRect(target);
    if (rect == null) {
      return null;
    }
    // Keep the outline inside the list that scrolls the control.
    final ScrollableState? scrollable = Scrollable.maybeOf(focused);
    final Rect? viewport = _globalRect(scrollable?.context.findRenderObject());
    rect = rect.inflate(2);
    if (viewport != null) {
      rect = rect.intersect(viewport);
    }
    if (rect.width <= 0 || rect.height <= 0) {
      return null;
    }
    return rect.shift(-own.localToGlobal(Offset.zero));
  }

  static Rect? _globalRect(RenderObject? object) {
    if (object is! RenderBox || !object.attached || !object.hasSize) {
      return null;
    }
    return MatrixUtils.transformRect(
      object.getTransformTo(null),
      Offset.zero & object.size,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Rect? rect = _rect;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _pointerDown(),
      child: Stack(
        fit: StackFit.passthrough,
        children: <Widget>[
          widget.child,
          if (rect != null)
            Positioned.fromRect(
              rect: rect,
              child: IgnorePointer(
                child: DecoratedBox(
                  key: const ValueKey<String>('keyboard-focus-ring'),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: StarNoteTheme.of(context).palette.text,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
