import 'dart:async' show unawaited;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/content/glossary.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../../ui/theme/red_light_filter.dart';
import 'glossary_views.dart';
import 'tutorial_markdown.dart';

/// Callback invoked when the user taps an internal `tutorial:<id>` link.
typedef TutorialLinkTapCallback = void Function(String tutorialId);

/// Callback invoked when the user taps an external `https://...` link.
typedef ExternalUrlTapCallback = void Function(Uri url);

/// Renders parsed [TutorialBlock]s in the observatory-ledger style of
/// `docs/design/DESIGN.md`, with red-light-safe imagery and clickable
/// internal/external links.
class TutorialMarkdownView extends StatelessWidget {
  const TutorialMarkdownView({
    required this.blocks,
    this.isSolarTutorial = false,
    this.skipH1 = false,
    this.onTutorialLinkTap,
    this.onExternalUrlTap,
    this.imageBuilder,
    super.key,
  });

  final List<TutorialBlock> blocks;
  final bool isSolarTutorial;
  final bool skipH1;
  final TutorialLinkTapCallback? onTutorialLinkTap;
  final ExternalUrlTapCallback? onExternalUrlTap;

  /// Optional test hook overriding how asset images are constructed.
  final Widget Function(BuildContext context, String assetPath, String alt)?
  imageBuilder;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final TutorialBlock block in blocks)
          if (!(skipH1 && block.kind == TutorialBlockKind.h1))
            _TutorialBlockView(
              block: block,
              isSolarTutorial: isSolarTutorial,
              onTutorialLinkTap: onTutorialLinkTap,
              onExternalUrlTap: onExternalUrlTap,
              imageBuilder: imageBuilder,
            ),
      ],
    );
  }
}

class _TutorialBlockView extends StatelessWidget {
  const _TutorialBlockView({
    required this.block,
    required this.isSolarTutorial,
    this.onTutorialLinkTap,
    this.onExternalUrlTap,
    this.imageBuilder,
  });

  final TutorialBlock block;
  final bool isSolarTutorial;
  final TutorialLinkTapCallback? onTutorialLinkTap;
  final ExternalUrlTapCallback? onExternalUrlTap;
  final Widget Function(BuildContext context, String assetPath, String alt)?
  imageBuilder;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    switch (block.kind) {
      case TutorialBlockKind.h1:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            block.text,
            style: text.headlineSmall?.copyWith(color: p.text),
          ),
        );
      case TutorialBlockKind.h2:
        return Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(block.text, style: text.titleLarge?.copyWith(color: p.text)),
              const SizedBox(height: 6),
              Divider(height: AppTheme.hairline, color: p.rule),
            ],
          ),
        );
      case TutorialBlockKind.h3:
        return Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(
            block.text,
            style: text.titleMedium?.copyWith(color: p.text),
          ),
        );
      case TutorialBlockKind.quote:
        final bool isSafetyQuote =
            isSolarTutorial ||
            block.text.contains('tutorial:solar-safety') ||
            block.text.contains('太陽觀測安全');
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(
              left: BorderSide(
                color: isSafetyQuote ? p.signal : p.accent,
                width: 3,
              ),
              top: BorderSide(color: p.rule),
              right: BorderSide(color: p.rule),
              bottom: BorderSide(color: p.rule),
            ),
          ),
          child: TutorialInlineText(
            source: block.text,
            baseStyle: text.bodyMedium!.copyWith(color: p.text, height: 1.55),
            onTutorialLinkTap: onTutorialLinkTap,
            onExternalUrlTap: onExternalUrlTap,
          ),
        );
      case TutorialBlockKind.bullet:
        final double leftPad = block.indentLevel * 18.0;
        return Padding(
          padding: EdgeInsets.only(left: leftPad, bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 18,
                child: Text(
                  block.indentLevel > 0 ? '–' : '·',
                  style: text.bodyMedium?.copyWith(color: p.accent),
                ),
              ),
              Expanded(
                child: TutorialInlineText(
                  source: block.text,
                  baseStyle: text.bodyMedium!.copyWith(
                    color: p.text,
                    height: 1.55,
                  ),
                  onTutorialLinkTap: onTutorialLinkTap,
                  onExternalUrlTap: onExternalUrlTap,
                ),
              ),
            ],
          ),
        );
      case TutorialBlockKind.numbered:
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 26,
                child: Text(
                  '${block.number ?? ''}.',
                  style: sn.figures(size: 13, muted: true),
                ),
              ),
              Expanded(
                child: TutorialInlineText(
                  source: block.text,
                  baseStyle: text.bodyMedium!.copyWith(
                    color: p.text,
                    height: 1.55,
                  ),
                  onTutorialLinkTap: onTutorialLinkTap,
                  onExternalUrlTap: onExternalUrlTap,
                ),
              ),
            ],
          ),
        );
      case TutorialBlockKind.codeBlock:
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.surface,
            border: Border.all(color: p.rule),
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              block.text,
              style: sn.figures(size: 12).copyWith(height: 1.5),
            ),
          ),
        );
      case TutorialBlockKind.image:
        return _TutorialImageBlock(
          assetPath: block.assetPath ?? '',
          relativePath: block.relativePath ?? '',
          altText: block.text,
          imageBuilder: imageBuilder,
        );
      case TutorialBlockKind.screenshotPlaceholder:
        return _ScreenshotPlaceholderBox(
          caption: l10n.tutorialsScreenshotPending,
          description: block.text,
        );
      case TutorialBlockKind.paragraph:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TutorialInlineText(
            source: block.text,
            baseStyle: text.bodyMedium!.copyWith(color: p.text, height: 1.55),
            onTutorialLinkTap: onTutorialLinkTap,
            onExternalUrlTap: onExternalUrlTap,
          ),
        );
    }
  }
}

class _TutorialImageBlock extends StatelessWidget {
  const _TutorialImageBlock({
    required this.assetPath,
    required this.relativePath,
    required this.altText,
    this.imageBuilder,
  });

  final String assetPath;
  final String relativePath;
  final String altText;
  final Widget Function(BuildContext context, String assetPath, String alt)?
  imageBuilder;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    final Widget imageWidget = imageBuilder != null
        ? imageBuilder!(context, assetPath, altText)
        : Image.asset(
            assetPath,
            fit: BoxFit.contain,
            semanticLabel: altText,
            errorBuilder: (BuildContext _, Object _, StackTrace? _) =>
                _ScreenshotPlaceholderBox(
                  caption: l10n.tutorialsScreenshotPending,
                  description: altText.isNotEmpty ? altText : relativePath,
                  embedded: true,
                ),
          );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppTheme.radius),
            ),
            child: RedLightFilter(child: imageWidget),
          ),
          if (altText.isNotEmpty) ...<Widget>[
            Divider(height: AppTheme.hairline, color: p.rule),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Text(
                altText,
                style: text.bodySmall?.copyWith(color: p.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScreenshotPlaceholderBox extends StatelessWidget {
  const _ScreenshotPlaceholderBox({
    required this.caption,
    required this.description,
    this.embedded = false,
  });

  final String caption;
  final String description;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      margin: embedded
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: p.surface,
        border: embedded ? null : Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(caption.toUpperCase(), style: sn.figures(size: 11, muted: true)),
          const SizedBox(height: 6),
          Text(
            description,
            style: text.bodySmall?.copyWith(color: p.text, height: 1.45),
          ),
        ],
      ),
    );
  }
}

/// Renders inline Markdown spans (`**bold**`, `*italic*`, `` `code` ``,
/// `[text](tutorial:id)`, `[text](https://...)`) and properly disposes its
/// [TapGestureRecognizer]s.
class TutorialInlineText extends StatefulWidget {
  const TutorialInlineText({
    required this.source,
    required this.baseStyle,
    this.onTutorialLinkTap,
    this.onExternalUrlTap,
    super.key,
  });

  final String source;
  final TextStyle baseStyle;
  final TutorialLinkTapCallback? onTutorialLinkTap;
  final ExternalUrlTapCallback? onExternalUrlTap;

  @override
  State<TutorialInlineText> createState() => _TutorialInlineTextState();
}

class _TutorialInlineTextState extends State<TutorialInlineText> {
  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];

  void _clearRecognizers() {
    for (final TapGestureRecognizer r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final List<InlineSpanToken> tokens = parseInlineMarkdown(widget.source);
    final List<InlineSpan> spans = <InlineSpan>[];
    final Glossary? glossary = GlossaryScope.maybeOf(context);

    for (final InlineSpanToken token in tokens) {
      switch (token.kind) {
        case InlineSpanKind.text:
          spans.add(TextSpan(text: token.text));
        case InlineSpanKind.bold:
          spans.add(
            TextSpan(
              text: token.text,
              style: widget.baseStyle.copyWith(fontWeight: FontWeight.w600),
            ),
          );
        case InlineSpanKind.italic:
          spans.add(
            TextSpan(
              text: token.text,
              style: widget.baseStyle.copyWith(fontStyle: FontStyle.italic),
            ),
          );
        case InlineSpanKind.code:
          spans.add(
            TextSpan(
              text: token.text,
              style: sn
                  .figures(size: (widget.baseStyle.fontSize ?? 14) - 1)
                  .copyWith(color: p.text),
            ),
          );
        case InlineSpanKind.tutorialLink:
          final String? id = token.target;
          TapGestureRecognizer? recognizer;
          if (id != null && widget.onTutorialLinkTap != null) {
            recognizer = TapGestureRecognizer()
              ..onTap = () => widget.onTutorialLinkTap!(id);
            _recognizers.add(recognizer);
          }
          spans.add(
            TextSpan(
              text: token.text,
              style: widget.baseStyle.copyWith(
                color: p.accent,
                decoration: TextDecoration.underline,
                decorationColor: p.accent,
              ),
              recognizer: recognizer,
            ),
          );
        case InlineSpanKind.termLink:
          final String? id = token.target;
          if (glossary == null || id == null || glossary.byId(id) == null) {
            spans.add(TextSpan(text: token.text));
            break;
          }
          final TapGestureRecognizer recognizer = TapGestureRecognizer()
            ..onTap = () => unawaited(showGlossaryTerm(context, glossary, id));
          _recognizers.add(recognizer);
          // Dotted underline: explains in place, unlike a page link.
          spans.add(
            TextSpan(
              text: token.text,
              style: widget.baseStyle.copyWith(
                decoration: TextDecoration.underline,
                decorationStyle: TextDecorationStyle.dotted,
                decorationColor: p.accent,
                decorationThickness: 2,
              ),
              recognizer: recognizer,
            ),
          );
        case InlineSpanKind.externalLink:
          final Uri? url = token.target == null
              ? null
              : Uri.tryParse(token.target!);
          TapGestureRecognizer? recognizer;
          if (url != null && widget.onExternalUrlTap != null) {
            recognizer = TapGestureRecognizer()
              ..onTap = () => widget.onExternalUrlTap!(url);
            _recognizers.add(recognizer);
          }
          spans.add(
            TextSpan(
              text: token.text,
              style: widget.baseStyle.copyWith(
                color: p.accent,
                decoration: TextDecoration.underline,
                decorationColor: p.accent,
              ),
              recognizer: recognizer,
            ),
          );
      }
    }

    return Text.rich(TextSpan(style: widget.baseStyle, children: spans));
  }
}
