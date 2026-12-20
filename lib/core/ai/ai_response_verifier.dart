import '../content/tutorial.dart';
import 'tonight_ai_context.dart';

/// Category of numeric claim extracted from an AI response.
enum AiNumericKind { time, altitude, magnitude, score, bortle, percentage }

/// One numeric claim in an AI reply that does not match any value produced by
/// Star Note's deterministic calculation engine within tolerance.
class AiNumericDiscrepancy {
  const AiNumericDiscrepancy({
    required this.kind,
    required this.claimedText,
    required this.offset,
    required this.length,
    this.nearestEngineText,
  });

  final AiNumericKind kind;

  /// Exact substring from the AI response (e.g. `23:55` or `78°`).
  final String claimedText;

  /// Start character offset in the AI response.
  final int offset;

  /// Character length of [claimedText].
  final int length;

  /// Closest engine value formatted for display, when the engine has at least
  /// one value of the same [kind].
  final String? nearestEngineText;
}

/// Result of cross-checking numeric claims in an AI response against
/// [EngineFactsIndex].
class AiVerificationReport {
  const AiVerificationReport({
    required this.checkedCount,
    required this.discrepancies,
  });

  static const AiVerificationReport empty = AiVerificationReport(
    checkedCount: 0,
    discrepancies: <AiNumericDiscrepancy>[],
  );

  final int checkedCount;
  final List<AiNumericDiscrepancy> discrepancies;

  bool get hasDiscrepancies => discrepancies.isNotEmpty;
}

/// Cross-checks explicit astronomical/observing numbers in an AI reply against
/// engine-computed [EngineFactsIndex] facts.
///
/// Only checks numbers carrying explicit observing units or clock format
/// (`HH:MM`, `°`/`度`, `mag`/`等`, `/100`/`分`, `Bortle`/`波爾特`, `%`) to avoid
/// false positives on catalogue designations (`M42`, `NGC 1976`), ISO standards
/// (`ISO 12312-2`), dates (`2026-12-21`), or numbered lists.
abstract final class AiResponseVerifier {
  static const int _timeToleranceMinutes = 2;
  static const double _altitudeToleranceDeg = 1.5;
  static const double _magnitudeTolerance = 0.25;
  static const double _scoreTolerance = 1.5;
  static const double _percentageTolerance = 2.0;

  // 24-hour clock time `HH:MM` (not preceded/followed by digit or colon).
  static final RegExp _clockRe = RegExp(
    r'(?<![\d:])([01]?\d|2[0-3]):([0-5]\d)(?![\d:])',
  );

  // Altitude / angle with explicit degree sign or unit.
  static final RegExp _altitudeRe = RegExp(
    r'(?<![\dA-Za-z])(-?\d+(?:\.\d+)?)\s*(?:°|度|\bdeg(?:rees?)?\b)',
    caseSensitive: false,
  );

  // Local context cues that indicate an angle refers to target altitude rather
  // than FOV, angular size, separation, or twilight depression.
  static final RegExp _altitudeCueRe = RegExp(
    r'高度|仰角|地平線上|升到|爬到|\b(?:altitude|alt\.?|peaks?|high|above\s+the\s+horizon|elevation)\b',
    caseSensitive: false,
  );

  // Below-horizon cues (e.g. "地平線下 18°", "18° below the horizon") should
  // not be treated as target altitudes.
  static final RegExp _belowHorizonRe = RegExp(
    r'地平線下|地平線以下|低於地平線|\bbelow\s+(?:the\s+)?horizon\b',
    caseSensitive: false,
  );

  static final RegExp _clauseBreakRe = RegExp(r'[。！？!?\n;；，,：:]');
  static const int _altitudeContextWindow = 20;

  // Magnitude: `mag 4.2`, `4.2 mag`, `星等 4.2`, `4.2 等` (excluding `mag/arcsec²`
  // which is matched separately as sky brightness magnitude).
  static final RegExp _sqmRe = RegExp(
    r'(\d+(?:\.\d+)?)\s*mag\s*/\s*arcsec[²2]?',
    caseSensitive: false,
  );
  static final RegExp _magPrefixRe = RegExp(
    r'(?:\bmag(?:nitude)?\s*[:=]?\s*|星等\s*[:：]?\s*)([+-]?\d+(?:\.\d+)?)',
    caseSensitive: false,
  );
  static final RegExp _magSuffixRe = RegExp(
    r'(?<![\dA-Za-z])([+-]?\d+(?:\.\d+)?)\s*(?:mag\b(?!\s*/)|等星|等(?!級|待|於|於|同|候|分|於))',
    caseSensitive: false,
  );

  // Score: `85/100`, `score 85`, `評分 85`, `85 分`.
  static final RegExp _scoreSlashRe = RegExp(r'(?<!\d)(\d{1,3})\s*/\s*100\b');
  static final RegExp _scoreWordRe = RegExp(
    r'(?:\bscore\s*[:=]?\s*|評分\s*[:：]?\s*|分數\s*[:：]?\s*)(\d{1,3})(?!\d)',
    caseSensitive: false,
  );

  // Bortle class: `Bortle 4`, `波爾特 4`.
  static final RegExp _bortleRe = RegExp(
    r'(?:\bBortle\s*(?:class\s*)?|波爾特\s*第?\s*)([1-9])(?!\d)',
    caseSensitive: false,
  );

  // Percentage: `12%`, `85 %`.
  static final RegExp _pctRe = RegExp(r'(?<!\d)(\d{1,3}(?:\.\d+)?)\s*%');

  /// Extracts numeric claims from [text] and compares them against [facts].
  static AiVerificationReport verify(String text, EngineFactsIndex facts) {
    if (text.trim().isEmpty) {
      return AiVerificationReport.empty;
    }

    final List<AiNumericDiscrepancy> discrepancies = <AiNumericDiscrepancy>[];
    final List<({int start, int end})> claimedSpans =
        <({int start, int end})>[];
    int checked = 0;

    bool overlaps(int start, int end) {
      for (final ({int start, int end}) span in claimedSpans) {
        if (start < span.end && end > span.start) {
          return true;
        }
      }
      return false;
    }

    void recordSpan(int start, int end) {
      claimedSpans.add((start: start, end: end));
    }

    // 1. Clock times (HH:MM).
    if (facts.times.isNotEmpty) {
      for (final RegExpMatch m in _clockRe.allMatches(text)) {
        if (overlaps(m.start, m.end)) {
          continue;
        }
        final int hour = int.parse(m.group(1)!);
        final int minute = int.parse(m.group(2)!);
        final int claimedMin = hour * 60 + minute;
        recordSpan(m.start, m.end);
        checked++;

        int bestDiff = 1440;
        String? nearest;
        for (final EngineClockFact fact in facts.times) {
          final int diff = _circularMinuteDiff(claimedMin, fact.minutesOfDay);
          if (diff < bestDiff) {
            bestDiff = diff;
            nearest = fact.label;
          }
        }
        if (bestDiff > _timeToleranceMinutes) {
          discrepancies.add(
            AiNumericDiscrepancy(
              kind: AiNumericKind.time,
              claimedText: m.group(0)!,
              offset: m.start,
              length: m.end - m.start,
              nearestEngineText: nearest,
            ),
          );
        }
      }
    }

    // 2. SQM (mag/arcsec²) checked before generic magnitude.
    if (facts.magnitudes.isNotEmpty) {
      for (final RegExpMatch m in _sqmRe.allMatches(text)) {
        if (overlaps(m.start, m.end)) {
          continue;
        }
        final double? value = double.tryParse(m.group(1)!);
        if (value == null) {
          continue;
        }
        recordSpan(m.start, m.end);
        checked++;
        final ({double diff, double nearest}) match = _nearestDouble(
          value,
          facts.magnitudes,
        );
        if (match.diff > _magnitudeTolerance) {
          discrepancies.add(
            AiNumericDiscrepancy(
              kind: AiNumericKind.magnitude,
              claimedText: m.group(0)!,
              offset: m.start,
              length: m.end - m.start,
              nearestEngineText:
                  '${match.nearest.toStringAsFixed(1)} mag/arcsec²',
            ),
          );
        }
      }
    }

    // 3. Altitudes (only when local context indicates altitude, not FOV/size/depression).
    if (facts.altitudesDeg.isNotEmpty) {
      for (final RegExpMatch m in _altitudeRe.allMatches(text)) {
        if (overlaps(m.start, m.end)) {
          continue;
        }
        final double? value = double.tryParse(m.group(1)!);
        if (value == null || value < -90 || value > 360) {
          continue;
        }
        // Skip compass azimuths > 90° since we check altitudes here;
        // altitudes are in [-90, 90].
        if (value > 90) {
          continue;
        }
        if (!_hasAltitudeContext(text, m.start, m.end)) {
          continue;
        }
        recordSpan(m.start, m.end);
        checked++;
        final ({double diff, double nearest}) match = _nearestDouble(
          value,
          facts.altitudesDeg,
        );
        if (match.diff > _altitudeToleranceDeg) {
          discrepancies.add(
            AiNumericDiscrepancy(
              kind: AiNumericKind.altitude,
              claimedText: m.group(0)!,
              offset: m.start,
              length: m.end - m.start,
              nearestEngineText: '${match.nearest.toStringAsFixed(1)}°',
            ),
          );
        }
      }
    }

    // 4. Magnitudes.
    if (facts.magnitudes.isNotEmpty) {
      for (final RegExp re in <RegExp>[_magPrefixRe, _magSuffixRe]) {
        for (final RegExpMatch m in re.allMatches(text)) {
          if (overlaps(m.start, m.end)) {
            continue;
          }
          final double? value = double.tryParse(m.group(1)!);
          if (value == null || value < -30 || value > 30) {
            continue;
          }
          recordSpan(m.start, m.end);
          checked++;
          final ({double diff, double nearest}) match = _nearestDouble(
            value,
            facts.magnitudes,
          );
          if (match.diff > _magnitudeTolerance) {
            discrepancies.add(
              AiNumericDiscrepancy(
                kind: AiNumericKind.magnitude,
                claimedText: m.group(0)!,
                offset: m.start,
                length: m.end - m.start,
                nearestEngineText: 'mag ${match.nearest.toStringAsFixed(1)}',
              ),
            );
          }
        }
      }
    }

    // 5. Scores (0..100).
    if (facts.scores.isNotEmpty) {
      for (final RegExp re in <RegExp>[_scoreSlashRe, _scoreWordRe]) {
        for (final RegExpMatch m in re.allMatches(text)) {
          if (overlaps(m.start, m.end)) {
            continue;
          }
          final double? value = double.tryParse(m.group(1)!);
          if (value == null || value < 0 || value > 100) {
            continue;
          }
          recordSpan(m.start, m.end);
          checked++;
          final ({double diff, double nearest}) match = _nearestDouble(
            value,
            facts.scores,
          );
          if (match.diff > _scoreTolerance) {
            discrepancies.add(
              AiNumericDiscrepancy(
                kind: AiNumericKind.score,
                claimedText: m.group(0)!,
                offset: m.start,
                length: m.end - m.start,
                nearestEngineText: '${match.nearest.round()}/100',
              ),
            );
          }
        }
      }
    }

    // 6. Bortle class.
    if (facts.bortle != null) {
      for (final RegExpMatch m in _bortleRe.allMatches(text)) {
        if (overlaps(m.start, m.end)) {
          continue;
        }
        final int? value = int.tryParse(m.group(1)!);
        if (value == null) {
          continue;
        }
        recordSpan(m.start, m.end);
        checked++;
        if (value != facts.bortle) {
          discrepancies.add(
            AiNumericDiscrepancy(
              kind: AiNumericKind.bortle,
              claimedText: m.group(0)!,
              offset: m.start,
              length: m.end - m.start,
              nearestEngineText: 'Bortle ${facts.bortle}',
            ),
          );
        }
      }
    }

    // 7. Percentages (moon illumination, cloud cover, humidity).
    if (facts.percentages.isNotEmpty) {
      for (final RegExpMatch m in _pctRe.allMatches(text)) {
        if (overlaps(m.start, m.end)) {
          continue;
        }
        final double? value = double.tryParse(m.group(1)!);
        if (value == null || value < 0 || value > 100) {
          continue;
        }
        recordSpan(m.start, m.end);
        checked++;
        final ({double diff, double nearest}) match = _nearestDouble(
          value,
          facts.percentages,
        );
        if (match.diff > _percentageTolerance) {
          discrepancies.add(
            AiNumericDiscrepancy(
              kind: AiNumericKind.percentage,
              claimedText: m.group(0)!,
              offset: m.start,
              length: m.end - m.start,
              nearestEngineText: '${match.nearest.round()}%',
            ),
          );
        }
      }
    }

    discrepancies.sort(
      (AiNumericDiscrepancy a, AiNumericDiscrepancy b) =>
          a.offset.compareTo(b.offset),
    );
    return AiVerificationReport(
      checkedCount: checked,
      discrepancies: List<AiNumericDiscrepancy>.unmodifiable(discrepancies),
    );
  }

  static bool _hasAltitudeContext(String text, int start, int end) {
    final int beforeStart = start > _altitudeContextWindow
        ? start - _altitudeContextWindow
        : 0;
    final int afterEnd = end + _altitudeContextWindow < text.length
        ? end + _altitudeContextWindow
        : text.length;

    String before = text.substring(beforeStart, start);
    final List<RegExpMatch> beforeBreaks = _clauseBreakRe
        .allMatches(before)
        .toList();
    for (int i = beforeBreaks.length - 1; i >= 0; i--) {
      final RegExpMatch br = beforeBreaks[i];
      final String ch = br.group(0)!;
      final String tail = before.substring(br.end);
      // Keep a label colon directly preceding the angle (e.g. "仰角：78°" or
      // "Altitude: 78°") so the cue before the colon stays in context.
      if ((ch == ':' || ch == '：') && tail.trim().isEmpty) {
        continue;
      }
      before = tail;
      break;
    }

    String after = text.substring(end, afterEnd);
    final RegExpMatch? afterBreak = _clauseBreakRe.firstMatch(after);
    if (afterBreak != null) {
      after = after.substring(0, afterBreak.start);
    }

    if (_belowHorizonRe.hasMatch(before) || _belowHorizonRe.hasMatch(after)) {
      return false;
    }
    return _altitudeCueRe.hasMatch(before) || _altitudeCueRe.hasMatch(after);
  }

  static int _circularMinuteDiff(int a, int b) {
    final int raw = (a - b).abs();
    return raw <= 720 ? raw : 1440 - raw;
  }

  static ({double diff, double nearest}) _nearestDouble(
    double target,
    List<double> candidates,
  ) {
    double bestDiff = double.infinity;
    double bestVal = candidates.first;
    for (final double c in candidates) {
      final double d = (target - c).abs();
      if (d < bestDiff) {
        bestDiff = d;
        bestVal = c;
      }
    }
    return (diff: bestDiff, nearest: bestVal);
  }
}

/// One parsed segment of an AI reply containing plain text or an in-app
/// tutorial link.
sealed class AiReplySegment {
  const AiReplySegment();
}

/// Plain text segment inside an AI reply.
class AiTextSegment extends AiReplySegment {
  const AiTextSegment(this.text);

  final String text;
}

/// Validated clickable link to an offline Star Note tutorial.
class AiTutorialLinkSegment extends AiReplySegment {
  const AiTutorialLinkSegment({required this.label, required this.tutorialId});

  final String label;
  final String tutorialId;
}

/// Parses `[Title](tutorial:<id>)` citations in AI replies and validates IDs
/// against the offline [TutorialIndex].
abstract final class AiTutorialCitationParser {
  static final RegExp _linkRe = RegExp(
    r'\[([^\]]+)\]\(tutorial:([a-z0-9-]+)\)',
  );

  /// Splits [text] into plain text and clickable tutorial link segments.
  ///
  /// When [tutorialIndex] is supplied, any tutorial ID not present in the
  /// offline catalogue is downgraded to plain text (`label`) so broken links
  /// are never rendered.
  static List<AiReplySegment> parse(
    String text, {
    TutorialIndex? tutorialIndex,
  }) {
    if (text.isEmpty) {
      return const <AiReplySegment>[];
    }
    final List<AiReplySegment> out = <AiReplySegment>[];
    int cursor = 0;

    void appendText(String piece) {
      if (piece.isEmpty) {
        return;
      }
      if (out.isNotEmpty && out.last is AiTextSegment) {
        final AiTextSegment prev = out.removeLast() as AiTextSegment;
        out.add(AiTextSegment('${prev.text}$piece'));
      } else {
        out.add(AiTextSegment(piece));
      }
    }

    for (final RegExpMatch m in _linkRe.allMatches(text)) {
      if (m.start > cursor) {
        appendText(text.substring(cursor, m.start));
      }
      final String label = m.group(1)!.trim();
      final String id = m.group(2)!;
      final bool valid =
          tutorialIndex == null || tutorialIndex.byId(id) != null;
      if (valid && label.isNotEmpty) {
        out.add(AiTutorialLinkSegment(label: label, tutorialId: id));
      } else {
        appendText(label.isNotEmpty ? label : m.group(0)!);
      }
      cursor = m.end;
    }

    if (cursor < text.length) {
      appendText(text.substring(cursor));
    }
    return List<AiReplySegment>.unmodifiable(out);
  }

  /// Returns deduplicated valid tutorial IDs referenced in [text], preserving
  /// first-seen order.
  static List<String> referencedTutorialIds(
    String text, {
    TutorialIndex? tutorialIndex,
  }) {
    final List<String> ids = <String>[];
    final Set<String> seen = <String>{};
    for (final AiReplySegment seg in parse(
      text,
      tutorialIndex: tutorialIndex,
    )) {
      if (seg is AiTutorialLinkSegment && seen.add(seg.tutorialId)) {
        ids.add(seg.tutorialId);
      }
    }
    return List<String>.unmodifiable(ids);
  }
}
