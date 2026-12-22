import '../astro/night.dart';
import '../astro/time_span.dart';
import '../astro/types.dart';
import '../content/tutorial.dart';
import '../content/tutorial_library.dart';
import '../equipment/equipment_profile.dart';
import '../geo/time_zone_rules.dart';
import '../plan/tonight_plan.dart';
import '../solar/solar_safety.dart';
import '../weather/weather_models.dart';
import 'prompt_builder.dart';

/// A local clock time (minutes since local midnight, `0..1439`) with its
/// formatted `HH:MM` label, derived from the calculation engine.
class EngineClockFact {
  const EngineClockFact({required this.minutesOfDay, required this.label});

  final int minutesOfDay;
  final String label;
}

/// Collection of exact numerical facts produced by Star Note's deterministic
/// calculation engine for a given [TonightPlan] (and optional focused
/// [PlannedTarget]).
///
/// Used by [AiResponseVerifier] to cross-check numbers appearing in AI replies.
class EngineFactsIndex {
  const EngineFactsIndex({
    this.times = const <EngineClockFact>[],
    this.altitudesDeg = const <double>[],
    this.magnitudes = const <double>[],
    this.scores = const <double>[],
    this.percentages = const <double>[],
    this.bortle,
  });

  final List<EngineClockFact> times;
  final List<double> altitudesDeg;
  final List<double> magnitudes;
  final List<double> scores;
  final List<double> percentages;
  final int? bortle;
}

/// Grounded prompt context paired with its deterministic [EngineFactsIndex].
class TonightAiContextBundle {
  const TonightAiContextBundle({required this.context, required this.facts});

  final AiPromptContext context;
  final EngineFactsIndex facts;
}

/// Builds grounded [AiPromptContext] and [EngineFactsIndex] payloads from a
/// computed [TonightPlan], optional focused [PlannedTarget], equipment, solar
/// safety state, and offline [TutorialLibrary].
abstract final class TonightAiContextBuilder {
  /// Default maximum number of targets included in the night overview prompt.
  static const int defaultMaxTargets = 12;

  /// Builds a grounded prompt context and matching numeric facts index.
  static TonightAiContextBundle build({
    required TonightPlan plan,
    required AiPromptLanguage language,
    bool isBeginnerMode = true,
    PlannedTarget? focusedTarget,
    EquipmentProfile? equipmentProfile,
    SolarSafetyAssessment? solarSafety,
    TutorialLibrary? tutorials,
    int maxTargets = defaultMaxTargets,
  }) {
    final String tz = TimeZoneRules.isKnown(plan.site.timeZoneId)
        ? plan.site.timeZoneId
        : 'Etc/UTC';

    final List<EngineClockFact> times = <EngineClockFact>[];
    final Set<int> seenMinutes = <int>{};
    final List<double> altitudes = <double>[];
    final List<double> magnitudes = <double>[];
    final List<double> scores = <double>[];
    final List<double> percentages = <double>[];

    void addTime(DateTime? utc) {
      if (utc == null) {
        return;
      }
      final DateTime local = utc.toUtc().add(TimeZoneRules.offsetAt(tz, utc));
      final int minutes = local.hour * 60 + local.minute;
      if (seenMinutes.add(minutes)) {
        times.add(
          EngineClockFact(
            minutesOfDay: minutes,
            label: _formatLocalClock(utc, tz),
          ),
        );
      }
    }

    void addAlt(double? deg) {
      if (deg != null && deg.isFinite) {
        altitudes.add(deg);
      }
    }

    void addMag(double? mag) {
      if (mag != null && mag.isFinite) {
        magnitudes.add(mag);
      }
    }

    void addScore(num? score) {
      if (score != null && score.isFinite) {
        scores.add(score.toDouble());
      }
    }

    void addPct(double? pct) {
      if (pct != null && pct.isFinite) {
        percentages.add(pct);
      }
    }

    // 1. Site & night conditions (omit user-defined site name for privacy).
    final String siteLine =
        'Site: (${_roundCoord(plan.site.latitudeDeg)}, '
        '${_roundCoord(plan.site.longitudeDeg)}, '
        'elevation ${plan.site.elevationM.round()} m, TZ $tz)';
    final List<String> nightLines = <String>[
      siteLine,
      'Evening date: ${plan.eveningDate.iso}',
      'Darkness: ${_darknessName(plan.night.darkness)}',
      'Overall suitability: ${plan.suitability.name} (${plan.suitabilityScore}/100)',
      'Visible targets: ${plan.visibleCount} (scheduled: ${plan.schedule.entries.length})',
    ];
    addScore(plan.suitabilityScore);

    addTime(plan.night.sunset);
    addTime(plan.night.civilDusk);
    addTime(plan.night.nauticalDusk);
    addTime(plan.night.astronomicalDusk);
    addTime(plan.night.astronomicalDawn);
    addTime(plan.night.nauticalDawn);
    addTime(plan.night.civilDawn);
    addTime(plan.night.sunrise);

    final ({DateTime from, DateTime to})? darkest = plan.night.darkestPeriod;
    if (darkest != null) {
      addTime(darkest.from);
      addTime(darkest.to);
      nightLines.add(
        'Darkest window: ${_formatLocalClock(darkest.from, tz)}-'
        '${_formatLocalClock(darkest.to, tz)}',
      );
    } else {
      nightLines.add('Darkest window: none (continuous daylight)');
    }
    if (plan.night.sunset != null && plan.night.sunrise != null) {
      nightLines.add(
        'Sunset / sunrise: ${_formatLocalClock(plan.night.sunset!, tz)} / '
        '${_formatLocalClock(plan.night.sunrise!, tz)}',
      );
    }

    // 2. Moon, sky darkness, and weather.
    final int moonPct = (plan.moon.illuminatedFraction * 100).round();
    addPct(moonPct.toDouble());
    addAlt(plan.moon.maxAltitudeDeg);
    addTime(plan.moon.rise);
    addTime(plan.moon.set);
    addMag(plan.darkSky.mpsas);

    final String moonLine =
        'Moon: $moonPct% illuminated (${plan.moon.isWaxing ? 'waxing' : 'waning'}), '
        'up during dark: ${plan.moon.isUpDuringDark ? 'yes' : 'no'}, '
        'max altitude ${plan.moon.maxAltitudeDeg.toStringAsFixed(1)}°';
    final String? moonRiseSetLine =
        plan.moon.rise != null || plan.moon.set != null
        ? 'Moon rise / set: '
              '${plan.moon.rise != null ? _formatLocalClock(plan.moon.rise!, tz) : 'n/a'} / '
              '${plan.moon.set != null ? _formatLocalClock(plan.moon.set!, tz) : 'n/a'}'
        : null;
    final String darkSkyLine =
        'Dark-sky brightness: Bortle ${plan.darkSky.bortle}, '
        '${plan.darkSky.mpsas.toStringAsFixed(1)} mag/arcsec²';
    final List<String> skyLines = <String>[
      moonLine,
      ?moonRiseSetLine,
      darkSkyLine,
    ];

    final NightWeatherSummary? weather = plan.weather;
    if (weather != null) {
      addPct(weather.meanCloudPct);
      addPct(weather.minCloudPct);
      addPct(weather.meanCloudLowPct);
      addPct(weather.meanCloudMidPct);
      addPct(weather.meanCloudHighPct);
      addPct(weather.meanHumidityPct);
      addScore(weather.verdictScore);
      skyLines.add(
        'Weather verdict: ${weather.verdict.name} (${weather.verdictScore}/100), '
        'mean cloud ${weather.meanCloudPct.round()}% '
        '(min ${weather.minCloudPct.round()}%), '
        'humidity ${weather.meanHumidityPct.round()}%, '
        'transparency ${weather.transparency.name}, '
        'seeing ${weather.seeing.name}, '
        'dew risk ${weather.dewRisk ? 'yes' : 'no'}, '
        'clear hours ${weather.clearHours.toStringAsFixed(1)} h',
      );
    } else {
      skyLines.add('Weather forecast: unavailable');
    }

    // 3. Equipment.
    final List<String> equipmentLines = <String>[];
    if (equipmentProfile != null) {
      final String aperturePart = equipmentProfile.apertureMm != null
          ? ', aperture ${equipmentProfile.apertureMm!.round()} mm'
          : '';
      final String focalPart = equipmentProfile.focalLengthMm != null
          ? ', focal length ${equipmentProfile.focalLengthMm!.round()} mm'
          : '';
      equipmentLines.add(
        'Active profile: ${equipmentProfile.name} '
        '(${equipmentProfile.opticsKind.name}$aperturePart$focalPart)',
      );
      if (equipmentProfile.filters.isNotEmpty) {
        equipmentLines.add(
          'Filters: ${equipmentProfile.filters.map((ObservingFilter f) => f.name).join(', ')}',
        );
      }
    } else {
      equipmentLines.add(
        'Instrument: aperture ${plan.instrument.apertureMm.round()} mm',
      );
    }

    final List<AiPromptSection> sections = <AiPromptSection>[
      AiPromptSection(title: 'Site and Night', lines: nightLines),
      AiPromptSection(title: 'Moon, Sky, and Weather', lines: skyLines),
      AiPromptSection(title: 'Equipment', lines: equipmentLines),
    ];

    // 4. Focused target (when opened from TargetDetailPage).
    if (focusedTarget != null) {
      final List<String> focusLines = _describeTargetDetailed(
        focusedTarget,
        plan: plan,
        tz: tz,
        language: language,
        addTime: addTime,
        addAlt: addAlt,
        addMag: addMag,
        addScore: addScore,
      );
      sections.add(AiPromptSection(title: 'Focused Target', lines: focusLines));
    }

    // 5. Scheduled & top targets.
    final List<PlannedTarget> overviewTargets = _selectOverviewTargets(
      plan,
      maxTargets: maxTargets,
      focusedTargetId: focusedTarget?.candidate.id,
    );
    final List<String> targetLines = <String>[];
    for (final PlannedTarget t in overviewTargets) {
      _collectTargetFacts(
        t,
        plan: plan,
        addTime: addTime,
        addAlt: addAlt,
        addMag: addMag,
        addScore: addScore,
      );
      targetLines.add(_describeTargetSummary(t, tz: tz, language: language));
    }
    if (targetLines.isEmpty) {
      targetLines.add('No targets exceed the visibility threshold tonight.');
    }
    sections.add(
      AiPromptSection(title: 'Scheduled and Top Targets', lines: targetLines),
    );

    // 6. Offline tutorial catalogue for valid in-app citations.
    if (tutorials != null && tutorials.tutorials.isNotEmpty) {
      final ContentLang lang = language == AiPromptLanguage.zhTw
          ? ContentLang.zhTW
          : ContentLang.en;
      const String citationInstruction =
          'When recommending a tutorial, cite it using exact Markdown link '
          'syntax [Title](tutorial:<id>) and ONLY use IDs from this list:';
      final List<String> tutorialLines = <String>[citationInstruction];
      for (final TutorialEntry entry in tutorials.tutorials) {
        final String sw = entry.software.isNotEmpty
            ? ', software: ${entry.software.map((SoftwareRef s) => s.name).join(', ')}'
            : '';
        tutorialLines.add(
          '${entry.id}: ${entry.title.of(lang)} '
          '(${entry.category.key}, ${entry.level.key}$sw)',
        );
      }
      sections.add(
        AiPromptSection(title: 'Offline Tutorials', lines: tutorialLines),
      );
    }

    // Collect facts from all remaining visible targets so referencing any
    // other visible target from the plan does not trigger false discrepancies.
    for (final PlannedTarget t in plan.targets) {
      if (t.isVisible) {
        addTime(t.bestTime);
        addTime(t.peakTime);
        addTime(t.scheduled?.start);
        addTime(t.scheduled?.end);
        addAlt(t.peakAltitudeDeg);
        addAlt(t.bestPosition.altitudeDeg);
        addMag(t.magnitude);
        addScore(t.bestScore.round());
      }
    }

    final AiPromptContext context = AiPromptContext(
      topic: AiTopic.nightSky,
      language: language,
      isBeginnerMode: isBeginnerMode,
      sections: sections,
      solarSafety: solarSafety,
    );

    final EngineFactsIndex facts = EngineFactsIndex(
      times: List<EngineClockFact>.unmodifiable(times),
      altitudesDeg: List<double>.unmodifiable(altitudes),
      magnitudes: List<double>.unmodifiable(magnitudes),
      scores: List<double>.unmodifiable(scores),
      percentages: List<double>.unmodifiable(percentages),
      bortle: plan.darkSky.bortle,
    );

    return TonightAiContextBundle(context: context, facts: facts);
  }

  /// Default user prompt for the one-tap "Tonight's observing guide" action.
  static String tonightGuidePrompt(AiPromptLanguage language) =>
      language == AiPromptLanguage.zhTw
      ? '請依據今晚的計算資料，整理一份簡明實用的觀測導覽：包含今晚天況與月光評估、建議的觀測順序與重點時段，以及若適合拍攝或排查可參考的教學連結。'
      : 'Based on tonight\'s engine data, write a concise observing guide: '
            'summarize sky, moon, and weather conditions, recommend an '
            'observing order with key times, and link any relevant offline '
            'tutorials.';

  /// Default user prompt for the one-tap focused target guide action.
  static String targetGuidePrompt(
    PlannedTarget target,
    AiPromptLanguage language,
  ) {
    final String name = _targetDisplayName(target.candidate, language);
    return language == AiPromptLanguage.zhTw
        ? '請依據計算資料說明今晚如何觀測 $name：最佳時段、高度與方位、以目前器材可預期看到什麼，以及適合參考的教學連結。'
        : 'Based on tonight\'s engine data, explain how to observe $name: '
              'best window, altitude and direction, what to expect with the '
              'current equipment, and any relevant offline tutorials.';
  }

  static List<PlannedTarget> _selectOverviewTargets(
    TonightPlan plan, {
    required int maxTargets,
    String? focusedTargetId,
  }) {
    final List<PlannedTarget> ordered = plan.query();
    final List<PlannedTarget> out = <PlannedTarget>[];
    for (final PlannedTarget t in ordered) {
      if (t.candidate.id == focusedTargetId) {
        continue;
      }
      out.add(t);
      if (out.length >= maxTargets) {
        break;
      }
    }
    return out;
  }

  static void _collectTargetFacts(
    PlannedTarget t, {
    required TonightPlan plan,
    required void Function(DateTime?) addTime,
    required void Function(double?) addAlt,
    required void Function(double?) addMag,
    required void Function(num?) addScore,
  }) {
    addTime(t.bestTime);
    addTime(t.peakTime);
    addTime(t.scheduled?.start);
    addTime(t.scheduled?.end);
    for (final TimeSpan span in t.visibleSpans) {
      addTime(span.start);
      addTime(span.end);
    }
    addAlt(t.peakAltitudeDeg);
    addAlt(t.bestPosition.altitudeDeg);
    addAlt(t.scheduled?.position.altitudeDeg);
    addMag(t.magnitude);
    addMag(t.surfaceBrightness);
    addMag(t.bestSkyMpsas);
    addScore(t.bestScore.round());
    addScore(t.scheduled?.meanScore.round());
  }

  static String _describeTargetSummary(
    PlannedTarget t, {
    required String tz,
    required AiPromptLanguage language,
  }) {
    final String name = _targetDisplayName(t.candidate, language);
    final StringBuffer buf = StringBuffer()
      ..write('$name (${t.candidate.category.name}')
      ..write(t.candidate.dsoType != null ? '/${t.candidate.dsoType}' : '')
      ..write('): score ${t.bestScore.round()}/100, ')
      ..write('mag ${t.magnitude.toStringAsFixed(1)}')
      ..write(t.magnitudeEstimated ? ' (estimated), ' : ', ')
      ..write('peak ${t.peakAltitudeDeg.round()}°');
    if (t.peakTime != null) {
      buf.write(' at ${_formatLocalClock(t.peakTime!, tz)}');
    }
    if (t.scheduled != null) {
      buf.write(
        ', scheduled ${_formatLocalClock(t.scheduled!.start, tz)}-'
        '${_formatLocalClock(t.scheduled!.end, tz)}',
      );
    } else {
      buf.write(', best at ${_formatLocalClock(t.bestTime, tz)}');
    }
    buf
      ..write(', dir ${t.compassDirection.name.toUpperCase()}')
      ..write(', limiting: ${t.bestLimitingFactor.name}');
    return buf.toString();
  }

  static List<String> _describeTargetDetailed(
    PlannedTarget t, {
    required TonightPlan plan,
    required String tz,
    required AiPromptLanguage language,
    required void Function(DateTime?) addTime,
    required void Function(double?) addAlt,
    required void Function(double?) addMag,
    required void Function(num?) addScore,
  }) {
    _collectTargetFacts(
      t,
      plan: plan,
      addTime: addTime,
      addAlt: addAlt,
      addMag: addMag,
      addScore: addScore,
    );
    final CatalogCandidate c = t.candidate;
    final String name = _targetDisplayName(c, language);
    final String nameLine =
        'Name: $name (id: ${c.id}, category: ${c.category.name}'
        '${c.dsoType != null ? ', type: ${c.dsoType}' : ''}'
        '${c.constellation != null ? ', constellation: ${c.constellation}' : ''})';
    final String magNote = c.variable == null
        ? ''
        : t.magnitudeEstimated
        ? ' (estimated, variable star)'
        : ' (catalogue value, variable star)';
    final String magLine =
        'Magnitude: ${t.magnitude.toStringAsFixed(1)}$magNote'
        '${t.surfaceBrightness != null ? ', surface brightness: ${t.surfaceBrightness!.toStringAsFixed(1)} mag/arcsec²' : ''}';
    final String scoreLine =
        'Observability score: ${t.bestScore.round()}/100 '
        '(visible: ${t.isVisible ? 'yes' : 'no'}, '
        'limiting factor: ${t.bestLimitingFactor.name})';
    final String peakLine =
        'Peak altitude: ${t.peakAltitudeDeg.toStringAsFixed(1)}°'
        '${t.peakTime != null ? ' at ${_formatLocalClock(t.peakTime!, tz)}' : ''}';
    final String bestLine =
        'Best time: ${_formatLocalClock(t.bestTime, tz)} '
        '(altitude ${t.bestPosition.altitudeDeg.toStringAsFixed(1)}°, '
        'azimuth ${t.bestPosition.azimuthDeg.round()}° '
        '${t.compassDirection.name.toUpperCase()}'
        '${t.bestAirmass != null ? ', airmass ${t.bestAirmass!.toStringAsFixed(2)}' : ''})';
    final List<String> lines = <String>[
      nameLine,
      magLine,
      scoreLine,
      peakLine,
      bestLine,
    ];

    if (t.scheduled != null) {
      lines.add(
        'Scheduled window: ${_formatLocalClock(t.scheduled!.start, tz)}-'
        '${_formatLocalClock(t.scheduled!.end, tz)}',
      );
    }
    if (t.visibleSpans.isNotEmpty) {
      final String spans = t.visibleSpans
          .map(
            (TimeSpan s) =>
                '${_formatLocalClock(s.start, tz)}-${_formatLocalClock(s.end, tz)}',
          )
          .join(', ');
      lines.add('Visible windows: $spans');
    }

    // Hourly samples across the night grid so the assistant can answer
    // time-specific altitude questions without fabricating numbers.
    final int gridCount = plan.grid.count;
    final List<Horizontal> positions = t.track.positions;
    if (gridCount > 0 && positions.length == gridCount) {
      final int step = gridCount > 12 ? (gridCount ~/ 8) : 1;
      final List<String> samples = <String>[];
      for (int i = 0; i < gridCount; i += step) {
        final DateTime instant = plan.grid.start.add(plan.grid.step * i);
        final Horizontal pos = positions[i];
        addTime(instant);
        addAlt(pos.altitudeDeg);
        samples.add(
          '${_formatLocalClock(instant, tz)} ${pos.altitudeDeg.round()}°',
        );
      }
      if (samples.isNotEmpty) {
        lines.add('Altitude progression: ${samples.join(', ')}');
      }
    }
    return lines;
  }

  static String _targetDisplayName(
    CatalogCandidate c,
    AiPromptLanguage language,
  ) {
    final String? localized = language == AiPromptLanguage.zhTw
        ? (c.chineseName ?? c.englishName)
        : (c.englishName ?? c.chineseName);
    if (localized == null ||
        localized.trim().isEmpty ||
        localized == c.designation) {
      return c.designation;
    }
    return '${c.designation} $localized';
  }

  static String _roundCoord(double deg) => deg.toStringAsFixed(2);

  static String _formatLocalClock(DateTime utc, String tz) {
    final DateTime local = utc.toUtc().add(TimeZoneRules.offsetAt(tz, utc));
    final String hh = local.hour.toString().padLeft(2, '0');
    final String mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String _darknessName(Darkness d) => switch (d) {
    Darkness.astronomical => 'astronomical night',
    Darkness.nautical => 'nautical twilight',
    Darkness.civil => 'civil twilight',
    Darkness.bright => 'bright twilight (white night)',
    Darkness.polarDay => 'continuous daylight (polar day)',
  };
}
