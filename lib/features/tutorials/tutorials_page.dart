import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/content/tutorial.dart';
import '../../core/content/tutorial_library.dart';
import '../../core/update/external_link.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../settings/display_controller.dart';
import '../settings/display_page.dart';
import '../shell/app_shell.dart';
import 'glossary_page.dart';
import 'tutorial_detail_page.dart';
import 'tutorials_controller.dart';
import 'tutorials_format.dart';

/// Offline Tutorial Centre (教學中心): browse, search, and filter bundled
/// astrophotography software tutorials, end-to-end workflows, and field
/// troubleshooting guides.
class TutorialsPage extends StatefulWidget {
  const TutorialsPage({
    this.controller,
    this.contentReader,
    this.linkOpener,
    this.imageBuilder,
    super.key,
  });

  final TutorialsController? controller;
  final ContentReader? contentReader;
  final ExternalLinkOpener? linkOpener;
  final Widget Function(BuildContext context, String assetPath, String alt)?
  imageBuilder;

  @override
  State<TutorialsPage> createState() => _TutorialsPageState();
}

class _TutorialsPageState extends State<TutorialsPage> {
  late final TutorialsController _controller =
      widget.controller ??
      TutorialsController(contentReader: widget.contentReader);
  late final bool _ownsController = widget.controller == null;
  late final TextEditingController _searchController = TextEditingController(
    text: _controller.value.searchQuery,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _openTutorial(String id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => TutorialDetailPage(
          tutorialId: id,
          controller: _controller,
          linkOpener: widget.linkOpener,
          imageBuilder: widget.imageBuilder,
        ),
      ),
    );
  }

  void _openGlossary() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => GlossaryPage(controller: _controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final ContentLang lang = ContentLang.forLanguageCode(locale.languageCode);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final DisplayController? display = DisplayScope.maybeOf(context);
    final bool isRedLight = display?.value.isRedLight ?? false;
    final AppShellScope? shell = AppShellScope.maybeOf(context);
    final bool showCompactMenu = shell != null && !shell.showRail;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tutorialsPageTitle),
        actions: <Widget>[
          if (display != null)
            IconButton(
              key: const ValueKey<String>('tutorials-redlight-toggle'),
              tooltip: isRedLight
                  ? l10n.displayRedLightToggleOff
                  : l10n.displayRedLightToggleOn,
              onPressed: () => unawaited(display.toggleRedLight()),
              icon: RedLightToggleIcon(active: isRedLight),
            ),
          if (showCompactMenu) const AppShellUtilityMenu(),
          const SizedBox(width: 4),
        ],
      ),
      body: ValueListenableBuilder<TutorialsState>(
        valueListenable: _controller,
        builder: (BuildContext context, TutorialsState state, Widget? _) {
          if (state.loading && state.library == null) {
            return Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.accent,
                ),
              ),
            );
          }

          if (state.error != null && state.library == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.tutorialsLoadFailed,
                  style: text.bodyMedium?.copyWith(color: p.signal),
                ),
              ),
            );
          }

          final TutorialLibrary? library = state.library;
          if (library == null) {
            return const SizedBox.shrink();
          }

          final List<TutorialEntry> filtered = state.filtered(lang);
          final List<TutorialEntry> shortcuts = <TutorialEntry>[
            for (final String id in const <String>[
              'first-observation',
              'm42-tonight',
              'troubleshooting-index',
              solarSafetyId,
            ])
              if (library.index.byId(id) != null) library.index.byId(id)!,
          ];

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _SearchAndFilterBar(
                      state: state,
                      searchController: _searchController,
                      onSearchChanged: _controller.setSearchQuery,
                      onCategoryChanged: _controller.setCategory,
                      onSoftwareChanged: _controller.setSoftware,
                      onLevelChanged: _controller.setLevel,
                      onClearFilters: () {
                        _searchController.clear();
                        _controller.clearFilters();
                      },
                    ),
                    if (!state.hasActiveFilters &&
                        shortcuts.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 18),
                      _QuickShortcutsLedger(
                        entries: shortcuts,
                        lang: lang,
                        onOpenTutorial: _openTutorial,
                      ),
                    ],
                    if (!state.hasActiveFilters) ...<Widget>[
                      const SizedBox(height: 12),
                      _GlossaryEntryRow(onTap: _openGlossary),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            l10n.tutorialsCatalogueHeading,
                            style: text.titleMedium?.copyWith(color: p.text),
                          ),
                        ),
                        Text(
                          l10n.tutorialsCount(filtered.length),
                          key: const ValueKey<String>('tutorials-count-label'),
                          style: sn.figures(size: 12, muted: true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (filtered.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: p.surface,
                          border: Border.all(color: p.rule),
                          borderRadius: BorderRadius.circular(AppTheme.radius),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.tutorialsEmptyMatch,
                              style: text.bodyMedium?.copyWith(color: p.muted),
                            ),
                            if (state.hasActiveFilters) ...<Widget>[
                              const SizedBox(height: 10),
                              OutlinedButton(
                                onPressed: () {
                                  _searchController.clear();
                                  _controller.clearFilters();
                                },
                                child: Text(l10n.tutorialsClearFilters),
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: p.surface,
                          border: Border.all(color: p.rule),
                          borderRadius: BorderRadius.circular(AppTheme.radius),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            for (
                              int i = 0;
                              i < filtered.length;
                              i++
                            ) ...<Widget>[
                              if (i > 0)
                                Divider(
                                  height: AppTheme.hairline,
                                  color: p.rule,
                                ),
                              _TutorialLedgerRow(
                                entry: filtered[i],
                                lang: lang,
                                onTap: () => _openTutorial(filtered[i].id),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GlossaryEntryRow extends StatelessWidget {
  const _GlossaryEntryRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey<String>('tutorials-open-glossary'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.glossaryTitle,
                      style: text.titleSmall?.copyWith(color: p.text),
                    ),
                    Text(
                      l10n.glossaryEntrySummary,
                      style: text.bodySmall?.copyWith(color: p.muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: p.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickShortcutsLedger extends StatelessWidget {
  const _QuickShortcutsLedger({
    required this.entries,
    required this.lang,
    required this.onOpenTutorial,
  });

  final List<TutorialEntry> entries;
  final ContentLang lang;
  final ValueChanged<String> onOpenTutorial;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          l10n.tutorialsQuickAccessHeading,
          style: text.labelMedium?.copyWith(color: p.muted),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: p.surface,
            border: Border.all(color: p.rule),
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < entries.length; i++) ...<Widget>[
                if (i > 0) Divider(height: AppTheme.hairline, color: p.rule),
                InkWell(
                  key: ValueKey<String>('tutorial-shortcut-${entries[i].id}'),
                  onTap: () => onOpenTutorial(entries[i].id),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: entries[i].id == solarSafetyId
                              ? p.signal
                              : p.accent,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                TutorialsFormat.categoryLabel(
                                  entries[i].category,
                                  l10n,
                                ),
                                style: text.labelSmall?.copyWith(
                                  color: entries[i].id == solarSafetyId
                                      ? p.signal
                                      : p.accent,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                entries[i].title.of(lang),
                                style: text.titleSmall?.copyWith(color: p.text),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.tutorialsEstimatedMinutes(
                            entries[i].estimatedMinutes,
                          ),
                          style: sn.figures(size: 12, muted: true),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right, size: 18, color: p.muted),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchAndFilterBar extends StatelessWidget {
  const _SearchAndFilterBar({
    required this.state,
    required this.searchController,
    required this.onSearchChanged,
    required this.onCategoryChanged,
    required this.onSoftwareChanged,
    required this.onLevelChanged,
    required this.onClearFilters,
  });

  final TutorialsState state;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<TutorialCategory?> onCategoryChanged;
  final ValueChanged<String?> onSoftwareChanged;
  final ValueChanged<TutorialLevel?> onLevelChanged;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: const ValueKey<String>('tutorials-search-field'),
          controller: searchController,
          onChanged: onSearchChanged,
          decoration: InputDecoration(
            hintText: l10n.tutorialsSearchHint,
            prefixIcon: Icon(Icons.search, size: 18, color: p.muted),
            suffixIcon: state.searchQuery.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      searchController.clear();
                      onSearchChanged('');
                    },
                    icon: Icon(Icons.close, size: 18, color: p.muted),
                  )
                : null,
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            _MenuFilterButton<TutorialCategory>(
              key: const ValueKey<String>('tutorials-category-filter'),
              label: state.category == null
                  ? l10n.tutorialsFilterAllCategories
                  : TutorialsFormat.categoryLabel(state.category!, l10n),
              active: state.category != null,
              onSelected: onCategoryChanged,
              items: <PopupMenuEntry<_FilterChoice<TutorialCategory>>>[
                PopupMenuItem<_FilterChoice<TutorialCategory>>(
                  value: const _FilterChoice<TutorialCategory>(null),
                  child: Text(l10n.tutorialsFilterAllCategories),
                ),
                const PopupMenuDivider(),
                for (final TutorialCategory c in state.availableCategories)
                  PopupMenuItem<_FilterChoice<TutorialCategory>>(
                    value: _FilterChoice<TutorialCategory>(c),
                    child: Text(TutorialsFormat.categoryLabel(c, l10n)),
                  ),
              ],
            ),
            _MenuFilterButton<String>(
              key: const ValueKey<String>('tutorials-software-filter'),
              label: state.software ?? l10n.tutorialsFilterAllSoftware,
              active: state.software != null,
              onSelected: onSoftwareChanged,
              items: <PopupMenuEntry<_FilterChoice<String>>>[
                PopupMenuItem<_FilterChoice<String>>(
                  value: const _FilterChoice<String>(null),
                  child: Text(l10n.tutorialsFilterAllSoftware),
                ),
                const PopupMenuDivider(),
                for (final String sw in state.availableSoftware)
                  PopupMenuItem<_FilterChoice<String>>(
                    value: _FilterChoice<String>(sw),
                    child: Text(sw),
                  ),
              ],
            ),
            _MenuFilterButton<TutorialLevel>(
              key: const ValueKey<String>('tutorials-level-filter'),
              label: state.level == null
                  ? l10n.tutorialsFilterAllLevels
                  : TutorialsFormat.levelLabel(state.level!, l10n),
              active: state.level != null,
              onSelected: onLevelChanged,
              items: <PopupMenuEntry<_FilterChoice<TutorialLevel>>>[
                PopupMenuItem<_FilterChoice<TutorialLevel>>(
                  value: const _FilterChoice<TutorialLevel>(null),
                  child: Text(l10n.tutorialsFilterAllLevels),
                ),
                const PopupMenuDivider(),
                for (final TutorialLevel lv in TutorialLevel.values)
                  PopupMenuItem<_FilterChoice<TutorialLevel>>(
                    value: _FilterChoice<TutorialLevel>(lv),
                    child: Text(TutorialsFormat.levelLabel(lv, l10n)),
                  ),
              ],
            ),
            if (state.hasActiveFilters)
              TextButton(
                key: const ValueKey<String>('tutorials-clear-filters'),
                onPressed: onClearFilters,
                style: TextButton.styleFrom(
                  foregroundColor: p.accent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                ),
                child: Text(
                  l10n.tutorialsClearFilters,
                  style: text.labelMedium?.copyWith(color: p.accent),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Non-null wrapper so [PopupMenuButton] fires `onSelected` even for the
/// "All" (`null`) choice.
class _FilterChoice<T> {
  const _FilterChoice(this.value);

  final T? value;
}

class _MenuFilterButton<T> extends StatelessWidget {
  const _MenuFilterButton({
    required this.label,
    required this.active,
    required this.items,
    required this.onSelected,
    super.key,
  });

  final String label;
  final bool active;
  final List<PopupMenuEntry<_FilterChoice<T>>> items;
  final ValueChanged<T?> onSelected;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return PopupMenuButton<_FilterChoice<T>>(
      onSelected: (_FilterChoice<T> choice) => onSelected(choice.value),
      itemBuilder: (BuildContext _) => items,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: active ? p.accent : p.rule),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelMedium?.copyWith(
                  color: active ? p.accent : p.text,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              size: 18,
              color: active ? p.accent : p.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorialLedgerRow extends StatelessWidget {
  const _TutorialLedgerRow({
    required this.entry,
    required this.lang,
    required this.onTap,
  });

  final TutorialEntry entry;
  final ContentLang lang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return InkWell(
      key: ValueKey<String>('tutorial-row-${entry.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        TutorialsFormat.categoryLabel(entry.category, l10n),
                        style: text.labelSmall?.copyWith(color: p.accent),
                      ),
                      Text(
                        TutorialsFormat.levelLabel(entry.level, l10n),
                        style: text.labelSmall?.copyWith(color: p.muted),
                      ),
                      if (entry.solar)
                        Text(
                          '☉ ${l10n.tutorialsSolarTag}',
                          style: text.labelSmall?.copyWith(color: p.signal),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.title.of(lang),
                    style: text.titleMedium?.copyWith(color: p.text),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.summary.of(lang),
                    style: text.bodySmall?.copyWith(
                      color: p.muted,
                      height: 1.45,
                    ),
                  ),
                  if (entry.software.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        for (final SoftwareRef sw in entry.software)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: p.rule),
                              borderRadius: BorderRadius.circular(
                                AppTheme.radius,
                              ),
                            ),
                            child: Text(
                              TutorialsFormat.softwareBadge(sw),
                              style: sn.figures(size: 11, muted: true),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  l10n.tutorialsEstimatedMinutes(entry.estimatedMinutes),
                  style: sn.figures(size: 12, muted: true),
                ),
                const SizedBox(height: 6),
                Icon(Icons.chevron_right, size: 18, color: p.muted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
