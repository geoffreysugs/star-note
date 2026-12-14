import 'package:material_ui/material_ui.dart';

import '../../core/content/tutorial.dart';
import '../../core/content/tutorial_library.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';

/// Mandatory first-entry solar safety notice shown inside [SolarPage] before
/// any solar observing schedule or telescope recommendations are revealed.
class SolarSafetyNoticeView extends StatefulWidget {
  const SolarSafetyNoticeView({
    required this.onConfirm,
    required this.onOpenGuide,
    super.key,
  });

  final Future<void> Function() onConfirm;
  final VoidCallback onOpenGuide;

  @override
  State<SolarSafetyNoticeView> createState() => _SolarSafetyNoticeViewState();
}

class _SolarSafetyNoticeViewState extends State<SolarSafetyNoticeView> {
  bool _checked = false;
  bool _submitting = false;

  Future<void> _handleConfirm() async {
    if (!_checked || _submitting) {
      return;
    }
    setState(() => _submitting = true);
    try {
      await widget.onConfirm();
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final List<String> rules = <String>[
      l10n.solarSafetyRule1,
      l10n.solarSafetyRule2,
      l10n.solarSafetyRule3,
      l10n.solarSafetyRule4,
      l10n.solarSafetyRule5,
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Container(
            decoration: BoxDecoration(
              color: p.surface,
              border: Border.all(color: p.signal),
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Header strip with signal rule.
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(color: p.signal, width: 3),
                      bottom: BorderSide(color: p.rule),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '☉  ${l10n.solarSafetyNoticeHeading}',
                        style: text.titleLarge?.copyWith(color: p.text),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.solarSafetyNoticeLead,
                        style: text.bodyMedium?.copyWith(
                          color: p.text,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                // Numbered safety checklist.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < rules.length; i++) ...<Widget>[
                        if (i > 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Divider(
                              height: AppTheme.hairline,
                              color: p.rule,
                            ),
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SizedBox(
                              width: 28,
                              child: Text(
                                '${(i + 1).toString().padLeft(2, '0')}.',
                                style: sn
                                    .figures(size: 13)
                                    .copyWith(color: p.signal),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                rules[i],
                                style: text.bodyMedium?.copyWith(
                                  color: p.text,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Divider(height: AppTheme.hairline, color: p.rule),
                // Full guide entry + confirmation checkbox + primary action.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton(
                          key: const ValueKey<String>(
                            'solar-safety-open-guide',
                          ),
                          onPressed: widget.onOpenGuide,
                          child: Text(l10n.solarSafetyOpenGuide),
                        ),
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        key: const ValueKey<String>('solar-safety-checkbox'),
                        onTap: _submitting
                            ? null
                            : () => setState(() => _checked = !_checked),
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: Checkbox(
                                  value: _checked,
                                  onChanged: _submitting
                                      ? null
                                      : (bool? v) => setState(
                                          () => _checked = v ?? false,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.solarSafetyCheckboxLabel,
                                  style: text.bodyMedium?.copyWith(
                                    color: p.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          key: const ValueKey<String>('solar-safety-confirm'),
                          onPressed: (_checked && !_submitting)
                              ? _handleConfirm
                              : null,
                          child: Text(l10n.solarSafetyConfirmButton),
                        ),
                      ),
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

/// Offline reader for the bundled `solar-safety` tutorial document
/// (`assets/content/tutorials/solar-safety/{zh_TW,en}.md`).
class SolarSafetyGuidePage extends StatefulWidget {
  const SolarSafetyGuidePage({required this.contentReader, super.key});

  final ContentReader contentReader;

  @override
  State<SolarSafetyGuidePage> createState() => _SolarSafetyGuidePageState();
}

class _SolarSafetyGuidePageState extends State<SolarSafetyGuidePage> {
  Future<String>? _docFuture;
  ContentLang? _loadedLang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final Locale locale = Localizations.localeOf(context);
    final ContentLang lang = locale.languageCode == 'zh'
        ? ContentLang.zhTW
        : ContentLang.en;
    if (_loadedLang != lang || _docFuture == null) {
      _loadedLang = lang;
      _docFuture = _loadDocument(lang);
    }
  }

  Future<String> _loadDocument(ContentLang lang) async {
    final TutorialLibrary lib = await TutorialLibrary.load(
      widget.contentReader,
    );
    return lib.document('solar-safety', lang);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.solarSafetyGuideTitle)),
      body: FutureBuilder<String>(
        future: _docFuture,
        builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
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
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.solarSafetyGuideLoadError,
                  style: text.bodyMedium?.copyWith(color: p.signal),
                ),
              ),
            );
          }
          final List<_GuideBlock> blocks = _parseMarkdownBlocks(snapshot.data!);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final _GuideBlock block in blocks)
                      _GuideBlockView(block: block),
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

enum _GuideBlockKind { h1, h2, h3, quote, bullet, numbered, paragraph }

class _GuideBlock {
  const _GuideBlock({required this.kind, required this.text, this.number});

  final _GuideBlockKind kind;
  final String text;
  final String? number;
}

List<_GuideBlock> _parseMarkdownBlocks(String raw) {
  final List<_GuideBlock> blocks = <_GuideBlock>[];
  final List<String> lines = raw.replaceAll('\r\n', '\n').split('\n');
  final StringBuffer paragraph = StringBuffer();

  void flushParagraph() {
    final String text = paragraph.toString().trim();
    if (text.isNotEmpty) {
      blocks.add(_GuideBlock(kind: _GuideBlockKind.paragraph, text: text));
    }
    paragraph.clear();
  }

  final RegExp numberedPattern = RegExp(r'^(\d+)\.\s+(.*)$');

  for (final String line in lines) {
    final String trimmed = line.trim();
    if (trimmed.isEmpty) {
      flushParagraph();
      continue;
    }
    if (trimmed.startsWith('<!--') && trimmed.endsWith('-->')) {
      continue;
    }
    if (trimmed.startsWith('### ')) {
      flushParagraph();
      blocks.add(
        _GuideBlock(kind: _GuideBlockKind.h3, text: trimmed.substring(4)),
      );
      continue;
    }
    if (trimmed.startsWith('## ')) {
      flushParagraph();
      blocks.add(
        _GuideBlock(kind: _GuideBlockKind.h2, text: trimmed.substring(3)),
      );
      continue;
    }
    if (trimmed.startsWith('# ')) {
      flushParagraph();
      blocks.add(
        _GuideBlock(kind: _GuideBlockKind.h1, text: trimmed.substring(2)),
      );
      continue;
    }
    if (trimmed.startsWith('> ')) {
      flushParagraph();
      blocks.add(
        _GuideBlock(kind: _GuideBlockKind.quote, text: trimmed.substring(2)),
      );
      continue;
    }
    if (trimmed.startsWith('- ')) {
      flushParagraph();
      blocks.add(
        _GuideBlock(kind: _GuideBlockKind.bullet, text: trimmed.substring(2)),
      );
      continue;
    }
    final RegExpMatch? numMatch = numberedPattern.firstMatch(trimmed);
    if (numMatch != null) {
      flushParagraph();
      blocks.add(
        _GuideBlock(
          kind: _GuideBlockKind.numbered,
          number: numMatch.group(1),
          text: numMatch.group(2) ?? '',
        ),
      );
      continue;
    }
    if (paragraph.isNotEmpty) {
      paragraph.write(' ');
    }
    paragraph.write(trimmed);
  }
  flushParagraph();
  return blocks;
}

class _GuideBlockView extends StatelessWidget {
  const _GuideBlockView({required this.block});

  final _GuideBlock block;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    switch (block.kind) {
      case _GuideBlockKind.h1:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(block.text, style: text.headlineSmall),
        );
      case _GuideBlockKind.h2:
        return Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(block.text, style: text.titleLarge),
              const SizedBox(height: 6),
              Divider(height: AppTheme.hairline, color: p.rule),
            ],
          ),
        );
      case _GuideBlockKind.h3:
        return Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(block.text, style: text.titleMedium),
        );
      case _GuideBlockKind.quote:
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(
              left: BorderSide(color: p.signal, width: 3),
              top: BorderSide(color: p.rule),
              right: BorderSide(color: p.rule),
              bottom: BorderSide(color: p.rule),
            ),
          ),
          child: _InlineMarkdownText(
            source: block.text,
            baseStyle: text.bodyMedium!.copyWith(color: p.text, height: 1.5),
          ),
        );
      case _GuideBlockKind.bullet:
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 18,
                child: Text(
                  '·',
                  style: text.bodyMedium?.copyWith(color: p.accent),
                ),
              ),
              Expanded(
                child: _InlineMarkdownText(
                  source: block.text,
                  baseStyle: text.bodyMedium!.copyWith(
                    color: p.text,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        );
      case _GuideBlockKind.numbered:
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 24,
                child: Text(
                  '${block.number ?? ''}.',
                  style: sn.figures(size: 13, muted: true),
                ),
              ),
              Expanded(
                child: _InlineMarkdownText(
                  source: block.text,
                  baseStyle: text.bodyMedium!.copyWith(
                    color: p.text,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        );
      case _GuideBlockKind.paragraph:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _InlineMarkdownText(
            source: block.text,
            baseStyle: text.bodyMedium!.copyWith(color: p.text, height: 1.55),
          ),
        );
    }
  }
}

/// Renders minimal inline `**bold**` spans and `[label](url)` link labels cleanly
/// using palette-only colors.
class _InlineMarkdownText extends StatelessWidget {
  const _InlineMarkdownText({required this.source, required this.baseStyle});

  final String source;
  final TextStyle baseStyle;

  @override
  Widget build(BuildContext context) {
    final List<InlineSpan> spans = <InlineSpan>[];
    final RegExp token = RegExp(r'\*\*(.+?)\*\*|\[([^\]]+)\]\(([^)]+)\)');
    int index = 0;
    for (final RegExpMatch match in token.allMatches(source)) {
      if (match.start > index) {
        spans.add(TextSpan(text: source.substring(index, match.start)));
      }
      final String? boldText = match.group(1);
      final String? linkText = match.group(2);
      if (boldText != null) {
        spans.add(
          TextSpan(
            text: boldText,
            style: baseStyle.copyWith(fontWeight: FontWeight.w600),
          ),
        );
      } else if (linkText != null) {
        spans.add(
          TextSpan(
            text: linkText,
            style: baseStyle.copyWith(decoration: TextDecoration.underline),
          ),
        );
      }
      index = match.end;
    }
    if (index < source.length) {
      spans.add(TextSpan(text: source.substring(index)));
    }
    return Text.rich(TextSpan(style: baseStyle, children: spans));
  }
}
