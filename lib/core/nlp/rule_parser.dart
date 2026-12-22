import '../plan/tonight_plan.dart';
import 'nlp_models.dart';

/// Deterministic offline rule parser for Chinese (zh-TW / common variants) and
/// English natural-language observing queries.
///
/// Examples:
/// - `今晚` / `tonight`
/// - `明天白天` / `tomorrow daytime`
/// - `這週末` / `this weekend`
/// - `下週六` / `next Saturday`
/// - `在合歡山拍星雲` / `shoot nebulae at Hehuanshan`
/// - `下週六在合歡山拍星雲` / `nebulae at Hehuanshan next Saturday`
/// - `今晚光譜` / `spectroscopy tonight`
class ObservingQueryRuleParser {
  const ObservingQueryRuleParser._();

  /// Parses [input] relative to [referenceDate] (observing-night date in the
  /// active site's IANA time zone).
  ///
  /// When [referenceCalendarDate] is provided and differs from [referenceDate]
  /// (for example between 00:00 and 06:00 local time), daytime and solar
  /// queries resolve relative dates against [referenceCalendarDate] so "today
  /// daytime" refers to today's daylight rather than yesterday's.
  ///
  /// [savedSiteNames] are matched first (longest first) so saved observatory
  /// names work even without a preposition.
  static ParsedObservingQuery parse(
    String input, {
    required LocalDate referenceDate,
    LocalDate? referenceCalendarDate,
    List<String> savedSiteNames = const <String>[],
  }) {
    final String raw = input.trim();
    if (raw.isEmpty) {
      return const ParsedObservingQuery(rawQuery: '');
    }

    String working = _normalizePunctuation(raw);

    LocalDate? date;
    TimeOfDayIntent timeOfDay = TimeOfDayIntent.unspecified;
    ObservingModuleIntent? module;
    String? placeName;
    TargetCategory? category;
    String? targetHint;

    // 1. Saved site names (longest first, case-insensitive).
    if (savedSiteNames.isNotEmpty) {
      final List<String> sortedSites =
          savedSiteNames
              .map((String s) => s.trim())
              .where((String s) => s.length >= 2)
              .toList()
            ..sort((String a, String b) => b.length.compareTo(a.length));
      for (final String site in sortedSites) {
        final RegExp sitePattern = _isAsciiWord(site)
            ? RegExp(
                '(?:(?:in|at|from|near)\\s+)?\\b${RegExp.escape(site)}\\b',
                caseSensitive: false,
              )
            : RegExp('(?:[在去到於]\\s*)?${RegExp.escape(site)}');
        final RegExpMatch? m = sitePattern.firstMatch(working);
        if (m != null) {
          placeName = site;
          working = _blankSpan(working, m.start, m.end);
          break;
        }
      }
    }

    final String workingBeforeDate = working;

    // 2. Dates (explicit dates, relative days, weekends, weekdays).
    final _DateExtraction dateRes = _extractDate(working, referenceDate);
    date = dateRes.date;
    if (dateRes.timeOfDay != TimeOfDayIntent.unspecified) {
      timeOfDay = dateRes.timeOfDay;
    }
    working = dateRes.working;

    // 3. Time-of-day phrases that use prepositions (must run before place
    // extraction so "at midnight" / "in the morning" are not read as places).
    final _TimeOfDayExtraction todRes = _extractTimeOfDay(working);
    if (todRes.timeOfDay != TimeOfDayIntent.unspecified) {
      timeOfDay = todRes.timeOfDay;
    }
    working = todRes.working;

    // 4. Catalog designations (M1..M110, NGC, IC, Caldwell C1..C109).
    final _MatchExtraction catIdRes = _extractCatalogDesignation(working);
    if (catIdRes.value != null) {
      targetHint = catIdRes.value;
      working = catIdRes.working;
    }

    // 5. Module cues (solar, spectrum, night sky).
    final _ModuleExtraction modRes = _extractModule(working);
    module = modRes.module;
    if (modRes.timeOfDay != TimeOfDayIntent.unspecified &&
        timeOfDay == TimeOfDayIntent.unspecified) {
      timeOfDay = modRes.timeOfDay;
    }
    working = modRes.working;

    // 6. Place names with explicit prepositions (before categories so a place
    // like "Star Valley" or "Moon Lake" isn't split, while still stopping
    // before target keywords).
    if (placeName == null) {
      final _MatchExtraction placeRes = _extractPrepositionPlace(working);
      if (placeRes.value != null) {
        placeName = placeRes.value;
        working = placeRes.working;
      }
    }

    // 7. Night-sky target categories & specific planets/Moon.
    final _CategoryExtraction catRes = _extractCategory(working);
    category = catRes.category;
    if (catRes.targetHint != null && targetHint == null) {
      targetHint = catRes.targetHint;
    }
    working = catRes.working;

    // 8. Bare Chinese place before an observing verb (e.g. "今晚合歡山拍星雲").
    if (placeName == null) {
      final _MatchExtraction barePlaceRes = _extractBareChinesePlace(working);
      if (barePlaceRes.value != null) {
        placeName = barePlaceRes.value;
        working = barePlaceRes.working;
      }
    }

    // 9. Infer module when not explicitly stated.
    if (module == null) {
      if (timeOfDay == TimeOfDayIntent.daytime) {
        module = ObservingModuleIntent.solar;
      } else if (category != null ||
          targetHint != null ||
          timeOfDay == TimeOfDayIntent.night) {
        module = ObservingModuleIntent.nightSky;
      }
    } else if (module == ObservingModuleIntent.spectrum &&
        timeOfDay == TimeOfDayIntent.unspecified) {
      timeOfDay = TimeOfDayIntent.night;
    }

    // 9b. Recompute relative dates against the local calendar date for daytime
    // or solar queries (so "today daytime" at 02:00 refers to today's daylight
    // rather than yesterday's).
    final LocalDate calRef = referenceCalendarDate ?? referenceDate;
    if (date != null &&
        calRef != referenceDate &&
        (timeOfDay == TimeOfDayIntent.daytime ||
            module == ObservingModuleIntent.solar)) {
      final _DateExtraction calDateRes = _extractDate(
        workingBeforeDate,
        calRef,
      );
      if (calDateRes.date != null) {
        date = calDateRes.date;
      }
    }

    // 10. Remainder analysis to decide confidence and AI fallback.
    final String remainder = _stripFillers(working);
    final bool hasAnyField =
        date != null ||
        timeOfDay != TimeOfDayIntent.unspecified ||
        module != null ||
        placeName != null ||
        category != null ||
        targetHint != null;

    final ParseConfidence confidence;
    final bool needsAiFallback;
    if (!hasAnyField) {
      confidence = ParseConfidence.none;
      needsAiFallback = true;
    } else if (remainder.isEmpty) {
      confidence = ParseConfidence.high;
      needsAiFallback = false;
    } else {
      confidence = ParseConfidence.partial;
      needsAiFallback = true;
    }

    return ParsedObservingQuery(
      rawQuery: raw,
      date: date,
      timeOfDay: timeOfDay,
      module: module,
      placeName: placeName,
      category: category,
      targetHint: targetHint,
      confidence: confidence,
      needsAiFallback: needsAiFallback,
    );
  }

  static String _normalizePunctuation(String s) {
    return s
        .replaceAll('　', ' ')
        .replaceAll('，', ',')
        .replaceAll('。', '.')
        .replaceAll('？', '?')
        .replaceAll('！', '!')
        .replaceAll('、', ',')
        .replaceAll('／', '/')
        .replaceAll('－', '-');
  }

  static bool _isAsciiWord(String s) =>
      RegExp(r'^[A-Za-z0-9\s\-]+$').hasMatch(s);

  static String _blankSpan(String s, int start, int end) {
    return '${s.substring(0, start)}${' ' * (end - start)}${s.substring(end)}';
  }

  // ---------------------------------------------------------------------------
  // Date extraction
  // ---------------------------------------------------------------------------

  static _DateExtraction _extractDate(String working, LocalDate ref) {
    // 2a. Explicit ISO / slash date: YYYY-MM-DD or YYYY/MM/DD
    final RegExp isoDate = RegExp(r'\b(\d{4})[-/](\d{1,2})[-/](\d{1,2})\b');
    final RegExpMatch? isoMatch = isoDate.firstMatch(working);
    if (isoMatch != null) {
      final LocalDate? valid = _validDate(
        int.parse(isoMatch.group(1)!),
        int.parse(isoMatch.group(2)!),
        int.parse(isoMatch.group(3)!),
      );
      if (valid != null) {
        return _DateExtraction(
          date: valid,
          working: _blankSpan(working, isoMatch.start, isoMatch.end),
        );
      }
    }

    // 2b. Explicit Chinese date: (YYYY年)? M月D(日|號)
    final RegExp zhDate = RegExp(
      r'(?:(\d{4})\s*年\s*)?(\d{1,2})\s*月\s*(\d{1,2})\s*[日號号]?',
    );
    final RegExpMatch? zhDateMatch = zhDate.firstMatch(working);
    if (zhDateMatch != null) {
      final int? yearOpt = zhDateMatch.group(1) != null
          ? int.parse(zhDateMatch.group(1)!)
          : null;
      final int month = int.parse(zhDateMatch.group(2)!);
      final int day = int.parse(zhDateMatch.group(3)!);
      final LocalDate? valid = yearOpt != null
          ? _validDate(yearOpt, month, day)
          : _nearestDateForMonthDay(ref, month, day);
      if (valid != null) {
        return _DateExtraction(
          date: valid,
          working: _blankSpan(working, zhDateMatch.start, zhDateMatch.end),
        );
      }
    }

    // 2c. Explicit English month date: "Dec 25", "December 25, 2026", "25 Dec"
    final _DateExtraction? enMonthRes = _extractEnglishMonthDate(working, ref);
    if (enMonthRes != null) {
      return enMonthRes;
    }

    // 2d. Explicit short slash date: M/D (avoid matching ratios like 100/100)
    final RegExp shortSlash = RegExp(r'(?<!\d)(\d{1,2})/(\d{1,2})(?!\d)');
    final RegExpMatch? shortMatch = shortSlash.firstMatch(working);
    if (shortMatch != null) {
      final int month = int.parse(shortMatch.group(1)!);
      final int day = int.parse(shortMatch.group(2)!);
      final LocalDate? valid = _nearestDateForMonthDay(ref, month, day);
      if (valid != null) {
        return _DateExtraction(
          date: valid,
          working: _blankSpan(working, shortMatch.start, shortMatch.end),
        );
      }
    }

    // 2e. Chinese relative day + time-of-day compounds (longest first)
    const List<({String pattern, int delta, TimeOfDayIntent tod})> zhRel =
        <({String pattern, int delta, TimeOfDayIntent tod})>[
          (pattern: '大後天白天', delta: 3, tod: TimeOfDayIntent.daytime),
          (pattern: '大后天白天', delta: 3, tod: TimeOfDayIntent.daytime),
          (pattern: '大後天晚上', delta: 3, tod: TimeOfDayIntent.night),
          (pattern: '大后天晚上', delta: 3, tod: TimeOfDayIntent.night),
          (pattern: '大後天', delta: 3, tod: TimeOfDayIntent.unspecified),
          (pattern: '大后天', delta: 3, tod: TimeOfDayIntent.unspecified),
          (pattern: '後天白天', delta: 2, tod: TimeOfDayIntent.daytime),
          (pattern: '后天白天', delta: 2, tod: TimeOfDayIntent.daytime),
          (pattern: '後天晚上', delta: 2, tod: TimeOfDayIntent.night),
          (pattern: '后天晚上', delta: 2, tod: TimeOfDayIntent.night),
          (pattern: '後天夜裡', delta: 2, tod: TimeOfDayIntent.night),
          (pattern: '後天夜里', delta: 2, tod: TimeOfDayIntent.night),
          (pattern: '後天', delta: 2, tod: TimeOfDayIntent.unspecified),
          (pattern: '后天', delta: 2, tod: TimeOfDayIntent.unspecified),
          (pattern: '明天白天', delta: 1, tod: TimeOfDayIntent.daytime),
          (pattern: '明天早上', delta: 1, tod: TimeOfDayIntent.daytime),
          (pattern: '明天上午', delta: 1, tod: TimeOfDayIntent.daytime),
          (pattern: '明天中午', delta: 1, tod: TimeOfDayIntent.daytime),
          (pattern: '明天下午', delta: 1, tod: TimeOfDayIntent.daytime),
          (pattern: '明天晚上', delta: 1, tod: TimeOfDayIntent.night),
          (pattern: '明天夜裡', delta: 1, tod: TimeOfDayIntent.night),
          (pattern: '明天夜里', delta: 1, tod: TimeOfDayIntent.night),
          (pattern: '明早', delta: 1, tod: TimeOfDayIntent.daytime),
          (pattern: '明晚', delta: 1, tod: TimeOfDayIntent.night),
          (pattern: '明天', delta: 1, tod: TimeOfDayIntent.unspecified),
          (pattern: '明日', delta: 1, tod: TimeOfDayIntent.unspecified),
          (pattern: '今天白天', delta: 0, tod: TimeOfDayIntent.daytime),
          (pattern: '今天早上', delta: 0, tod: TimeOfDayIntent.daytime),
          (pattern: '今天上午', delta: 0, tod: TimeOfDayIntent.daytime),
          (pattern: '今天中午', delta: 0, tod: TimeOfDayIntent.daytime),
          (pattern: '今天下午', delta: 0, tod: TimeOfDayIntent.daytime),
          (pattern: '今天晚上', delta: 0, tod: TimeOfDayIntent.night),
          (pattern: '今天夜裡', delta: 0, tod: TimeOfDayIntent.night),
          (pattern: '今天夜里', delta: 0, tod: TimeOfDayIntent.night),
          (pattern: '今早', delta: 0, tod: TimeOfDayIntent.daytime),
          (pattern: '今晚', delta: 0, tod: TimeOfDayIntent.night),
          (pattern: '今夜', delta: 0, tod: TimeOfDayIntent.night),
          (pattern: '今天', delta: 0, tod: TimeOfDayIntent.unspecified),
          (pattern: '今日', delta: 0, tod: TimeOfDayIntent.unspecified),
          (pattern: '昨天白天', delta: -1, tod: TimeOfDayIntent.daytime),
          (pattern: '昨天晚上', delta: -1, tod: TimeOfDayIntent.night),
          (pattern: '昨晚', delta: -1, tod: TimeOfDayIntent.night),
          (pattern: '昨天', delta: -1, tod: TimeOfDayIntent.unspecified),
        ];
    for (final ({String pattern, int delta, TimeOfDayIntent tod}) item
        in zhRel) {
      final int idx = working.indexOf(item.pattern);
      if (idx >= 0) {
        return _DateExtraction(
          date: ref.addDays(item.delta),
          timeOfDay: item.tod,
          working: _blankSpan(working, idx, idx + item.pattern.length),
        );
      }
    }

    // 2f. Chinese "N天後" / "N 天后"
    final RegExp zhInDays = RegExp(r'(\d{1,3})\s*天[後后]');
    final RegExpMatch? zhInDaysMatch = zhInDays.firstMatch(working);
    if (zhInDaysMatch != null) {
      final int days = int.parse(zhInDaysMatch.group(1)!);
      if (days >= 0 && days <= 365) {
        return _DateExtraction(
          date: ref.addDays(days),
          working: _blankSpan(working, zhInDaysMatch.start, zhInDaysMatch.end),
        );
      }
    }

    // 2g. English relative day + time-of-day compounds
    final List<({RegExp pattern, int delta, TimeOfDayIntent tod})> enRel =
        <({RegExp pattern, int delta, TimeOfDayIntent tod})>[
          (
            pattern: RegExp(
              r'\bday\s+after\s+tomorrow\b',
              caseSensitive: false,
            ),
            delta: 2,
            tod: TimeOfDayIntent.unspecified,
          ),
          (
            pattern: RegExp(
              r'\btomorrow\s+(?:morning|afternoon|noon|daytime)\b',
              caseSensitive: false,
            ),
            delta: 1,
            tod: TimeOfDayIntent.daytime,
          ),
          (
            pattern: RegExp(
              r'\btomorrow\s+(?:night|evening)\b',
              caseSensitive: false,
            ),
            delta: 1,
            tod: TimeOfDayIntent.night,
          ),
          (
            pattern: RegExp(r'\btomorrow\b', caseSensitive: false),
            delta: 1,
            tod: TimeOfDayIntent.unspecified,
          ),
          (
            pattern: RegExp(
              r'\b(?:this\s+)?(?:morning|afternoon|noon|daytime)\b',
              caseSensitive: false,
            ),
            delta: 0,
            tod: TimeOfDayIntent.daytime,
          ),
          (
            pattern: RegExp(
              r'\b(?:tonight|this\s+evening)\b',
              caseSensitive: false,
            ),
            delta: 0,
            tod: TimeOfDayIntent.night,
          ),
          (
            pattern: RegExp(r'\btoday\b', caseSensitive: false),
            delta: 0,
            tod: TimeOfDayIntent.unspecified,
          ),
          (
            pattern: RegExp(
              r'\byesterday\s+(?:night|evening)\b|\blast\s+night\b',
              caseSensitive: false,
            ),
            delta: -1,
            tod: TimeOfDayIntent.night,
          ),
          (
            pattern: RegExp(r'\byesterday\b', caseSensitive: false),
            delta: -1,
            tod: TimeOfDayIntent.unspecified,
          ),
        ];
    for (final ({RegExp pattern, int delta, TimeOfDayIntent tod}) item
        in enRel) {
      final RegExpMatch? m = item.pattern.firstMatch(working);
      if (m != null) {
        // Avoid treating standalone "morning"/"afternoon"/"daytime" as today
        // if an explicit weekday/weekend follows or precedes? Handled by
        // checking "this morning" vs bare "morning" only when no weekday
        // exists. Actually, if "this" is absent on morning/afternoon/daytime,
        // let's check if a weekday/weekend is present first!
        final String matched = working.substring(m.start, m.end).toLowerCase();
        final bool isBareDaytimeWord =
            matched == 'morning' ||
            matched == 'afternoon' ||
            matched == 'noon' ||
            matched == 'daytime';
        if (isBareDaytimeWord) {
          continue;
        }
        return _DateExtraction(
          date: ref.addDays(item.delta),
          timeOfDay: item.tod,
          working: _blankSpan(working, m.start, m.end),
        );
      }
    }

    // 2h. English "in N days"
    final RegExp enInDays = RegExp(
      r'\bin\s+(\d{1,3})\s+days?\b',
      caseSensitive: false,
    );
    final RegExpMatch? enInDaysMatch = enInDays.firstMatch(working);
    if (enInDaysMatch != null) {
      final int days = int.parse(enInDaysMatch.group(1)!);
      if (days >= 0 && days <= 365) {
        return _DateExtraction(
          date: ref.addDays(days),
          working: _blankSpan(working, enInDaysMatch.start, enInDaysMatch.end),
        );
      }
    }

    // 2i. Weekends (Chinese & English)
    final RegExp zhNextWeekend = RegExp(r'下[個个]?[週周]末');
    final RegExpMatch? zhNextWe = zhNextWeekend.firstMatch(working);
    if (zhNextWe != null) {
      return _DateExtraction(
        date: _nextWeekend(ref),
        working: _blankSpan(working, zhNextWe.start, zhNextWe.end),
      );
    }
    final RegExp zhThisWeekend = RegExp(r'(?:[這这][個个]?|本)?[週周]末');
    final RegExpMatch? zhThisWe = zhThisWeekend.firstMatch(working);
    if (zhThisWe != null) {
      return _DateExtraction(
        date: _thisWeekend(ref),
        working: _blankSpan(working, zhThisWe.start, zhThisWe.end),
      );
    }

    final RegExp enNextWeekend = RegExp(
      r'\bnext\s+weekend\b',
      caseSensitive: false,
    );
    final RegExpMatch? enNextWe = enNextWeekend.firstMatch(working);
    if (enNextWe != null) {
      return _DateExtraction(
        date: _nextWeekend(ref),
        working: _blankSpan(working, enNextWe.start, enNextWe.end),
      );
    }
    final RegExp enThisWeekend = RegExp(
      r'\b(?:this\s+)?weekend\b',
      caseSensitive: false,
    );
    final RegExpMatch? enThisWe = enThisWeekend.firstMatch(working);
    if (enThisWe != null) {
      return _DateExtraction(
        date: _thisWeekend(ref),
        working: _blankSpan(working, enThisWe.start, enThisWe.end),
      );
    }

    // 2j. Weekdays (Chinese)
    final RegExp zhWeekday = RegExp(
      r'(?:(下[個个]?|[這这][個个]?|本))?(?:[週周]|星期|禮拜|礼拜)([一二三四五六日天])',
    );
    final RegExpMatch? zhWd = zhWeekday.firstMatch(working);
    if (zhWd != null) {
      final String? prefix = zhWd.group(1);
      final int targetIsoDay = _zhWeekdayNumber(zhWd.group(2)!);
      final LocalDate resolved = _resolveWeekday(
        ref,
        targetIsoDay,
        isNext: prefix != null && prefix.startsWith('下'),
        isThis: prefix != null && !prefix.startsWith('下'),
      );
      return _DateExtraction(
        date: resolved,
        working: _blankSpan(working, zhWd.start, zhWd.end),
      );
    }

    // 2k. Weekdays (English)
    final RegExp enWeekday = RegExp(
      r'\b(?:on\s+)?(?:(this|next)\s+)?'
      r'(monday|mon|tuesday|tues|tue|wednesday|wed|thursday|thurs|thur|thu|'
      r'friday|fri|saturday|sat|sunday|sun)\b',
      caseSensitive: false,
    );
    final RegExpMatch? enWd = enWeekday.firstMatch(working);
    if (enWd != null) {
      final String? prefix = enWd.group(1)?.toLowerCase();
      final int targetIsoDay = _enWeekdayNumber(enWd.group(2)!.toLowerCase());
      final LocalDate resolved = _resolveWeekday(
        ref,
        targetIsoDay,
        isNext: prefix == 'next',
        isThis: prefix == 'this',
      );
      return _DateExtraction(
        date: resolved,
        working: _blankSpan(working, enWd.start, enWd.end),
      );
    }

    return _DateExtraction(date: null, working: working);
  }

  static _DateExtraction? _extractEnglishMonthDate(
    String working,
    LocalDate ref,
  ) {
    const String months =
        r'january|jan|february|feb|march|mar|april|apr|may|june|jun|'
        r'july|jul|august|aug|september|sept|sep|october|oct|'
        r'november|nov|december|dec';

    // "Dec 25, 2026" / "December 25" / "on Dec 25"
    final RegExp monthFirst = RegExp(
      '(?:\\bon\\s+)?\\b($months)\\.?\\s+(\\d{1,2})(?:st|nd|rd|th)?(?:,?\\s+(\\d{4}))?\\b',
      caseSensitive: false,
    );
    final RegExpMatch? mf = monthFirst.firstMatch(working);
    if (mf != null) {
      final int month = _enMonthNumber(mf.group(1)!.toLowerCase());
      final int day = int.parse(mf.group(2)!);
      final int? yearOpt = mf.group(3) != null ? int.parse(mf.group(3)!) : null;
      final LocalDate? valid = yearOpt != null
          ? _validDate(yearOpt, month, day)
          : _nearestDateForMonthDay(ref, month, day);
      if (valid != null) {
        return _DateExtraction(
          date: valid,
          working: _blankSpan(working, mf.start, mf.end),
        );
      }
    }

    // "25 Dec 2026" / "25 December"
    final RegExp dayFirst = RegExp(
      '(?:\\bon\\s+)?\\b(\\d{1,2})(?:st|nd|rd|th)?\\s+($months)\\.?(?:,?\\s+(\\d{4}))?\\b',
      caseSensitive: false,
    );
    final RegExpMatch? df = dayFirst.firstMatch(working);
    if (df != null) {
      final int day = int.parse(df.group(1)!);
      final int month = _enMonthNumber(df.group(2)!.toLowerCase());
      final int? yearOpt = df.group(3) != null ? int.parse(df.group(3)!) : null;
      final LocalDate? valid = yearOpt != null
          ? _validDate(yearOpt, month, day)
          : _nearestDateForMonthDay(ref, month, day);
      if (valid != null) {
        return _DateExtraction(
          date: valid,
          working: _blankSpan(working, df.start, df.end),
        );
      }
    }

    return null;
  }

  static LocalDate? _validDate(int year, int month, int day) {
    if (year < 1900 || year > 2200 || month < 1 || month > 12 || day < 1) {
      return null;
    }
    final DateTime dt = DateTime.utc(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) {
      return null;
    }
    return LocalDate(year, month, day);
  }

  static LocalDate? _nearestDateForMonthDay(LocalDate ref, int month, int day) {
    final LocalDate? thisYear = _validDate(ref.year, month, day);
    if (thisYear != null) {
      final DateTime refDt = DateTime.utc(ref.year, ref.month, ref.day);
      final DateTime candDt = DateTime.utc(
        thisYear.year,
        thisYear.month,
        thisYear.day,
      );
      if (!candDt.isBefore(refDt)) {
        return thisYear;
      }
      return _validDate(ref.year + 1, month, day) ?? thisYear;
    }
    // Feb 29 on a non-leap year: search up to 4 years ahead.
    if (month == 2 && day == 29) {
      for (int y = ref.year + 1; y <= ref.year + 4; y++) {
        final LocalDate? leap = _validDate(y, 2, 29);
        if (leap != null) {
          return leap;
        }
      }
    }
    return null;
  }

  static int _isoWeekday(LocalDate d) =>
      DateTime.utc(d.year, d.month, d.day).weekday;

  static LocalDate _thisWeekend(LocalDate ref) {
    final int wd = _isoWeekday(ref);
    if (wd == DateTime.saturday || wd == DateTime.sunday) {
      return ref;
    }
    return ref.addDays(DateTime.saturday - wd);
  }

  static LocalDate _nextWeekend(LocalDate ref) {
    final int wd = _isoWeekday(ref);
    final LocalDate thisWeekMonday = ref.addDays(-(wd - 1));
    return thisWeekMonday.addDays(12); // Next week's Saturday.
  }

  static LocalDate _resolveWeekday(
    LocalDate ref,
    int targetIsoDay, {
    required bool isNext,
    required bool isThis,
  }) {
    final int wd = _isoWeekday(ref);
    final LocalDate thisWeekMonday = ref.addDays(-(wd - 1));
    if (isNext) {
      return thisWeekMonday.addDays(7 + (targetIsoDay - 1));
    }
    if (isThis) {
      return thisWeekMonday.addDays(targetIsoDay - 1);
    }
    // Unqualified weekday: next occurrence on or after ref (0..6 days).
    final int delta = (targetIsoDay - wd + 7) % 7;
    return ref.addDays(delta);
  }

  static int _zhWeekdayNumber(String ch) => switch (ch) {
    '一' => DateTime.monday,
    '二' => DateTime.tuesday,
    '三' => DateTime.wednesday,
    '四' => DateTime.thursday,
    '五' => DateTime.friday,
    '六' => DateTime.saturday,
    _ => DateTime.sunday,
  };

  static int _enWeekdayNumber(String word) => switch (word) {
    'monday' || 'mon' => DateTime.monday,
    'tuesday' || 'tues' || 'tue' => DateTime.tuesday,
    'wednesday' || 'wed' => DateTime.wednesday,
    'thursday' || 'thurs' || 'thur' || 'thu' => DateTime.thursday,
    'friday' || 'fri' => DateTime.friday,
    'saturday' || 'sat' => DateTime.saturday,
    _ => DateTime.sunday,
  };

  static int _enMonthNumber(String word) => switch (word) {
    'january' || 'jan' => 1,
    'february' || 'feb' => 2,
    'march' || 'mar' => 3,
    'april' || 'apr' => 4,
    'may' => 5,
    'june' || 'jun' => 6,
    'july' || 'jul' => 7,
    'august' || 'aug' => 8,
    'september' || 'sept' || 'sep' => 9,
    'october' || 'oct' => 10,
    'november' || 'nov' => 11,
    _ => 12,
  };

  // ---------------------------------------------------------------------------
  // Time-of-day extraction
  // ---------------------------------------------------------------------------

  static _TimeOfDayExtraction _extractTimeOfDay(String working) {
    TimeOfDayIntent tod = TimeOfDayIntent.unspecified;
    String next = working;

    final List<RegExp> daytimePatterns = <RegExp>[
      RegExp(
        r'\b(?:in\s+the\s+|during\s+the\s+|during\s+)?(?:daytime|morning|afternoon)\b',
        caseSensitive: false,
      ),
      RegExp(r'\b(?:at\s+)?noon\b', caseSensitive: false),
      RegExp(r'白天|早上|上午|中午|下午|清晨'),
    ];
    for (final RegExp p in daytimePatterns) {
      final RegExpMatch? m = p.firstMatch(next);
      if (m != null) {
        tod = TimeOfDayIntent.daytime;
        next = _blankSpan(next, m.start, m.end);
      }
    }

    final List<RegExp> nightPatterns = <RegExp>[
      RegExp(
        r'\b(?:at\s+|in\s+the\s+)?(?:midnight|night|evening)\b',
        caseSensitive: false,
      ),
      RegExp(r'晚上|夜間|夜间|夜裡|夜里|深夜|半夜|凌晨'),
    ];
    for (final RegExp p in nightPatterns) {
      final RegExpMatch? m = p.firstMatch(next);
      if (m != null) {
        if (tod == TimeOfDayIntent.unspecified) {
          tod = TimeOfDayIntent.night;
        }
        next = _blankSpan(next, m.start, m.end);
      }
    }

    return _TimeOfDayExtraction(timeOfDay: tod, working: next);
  }

  // ---------------------------------------------------------------------------
  // Catalog designations
  // ---------------------------------------------------------------------------

  static _MatchExtraction _extractCatalogDesignation(String working) {
    final RegExp catalog = RegExp(
      r'\b(M\s*(?:110|10\d|[1-9]\d?)|NGC\s*\d{1,4}|IC\s*\d{1,4}|C\s*(?:10\d|[1-9]\d?))\b',
      caseSensitive: false,
    );
    final RegExpMatch? m = catalog.firstMatch(working);
    if (m == null) {
      return _MatchExtraction(value: null, working: working);
    }
    final String normalized = m
        .group(1)!
        .toUpperCase()
        .replaceAll(RegExp(r'\s+'), ' ');
    return _MatchExtraction(
      value: normalized,
      working: _blankSpan(working, m.start, m.end),
    );
  }

  // ---------------------------------------------------------------------------
  // Module extraction
  // ---------------------------------------------------------------------------

  static _ModuleExtraction _extractModule(String working) {
    ObservingModuleIntent? module;
    TimeOfDayIntent tod = TimeOfDayIntent.unspecified;
    String next = working;

    // Spectrum cues
    final RegExp spectrumPattern = RegExp(
      r'光譜|光谱|光柵|光栅|標準星|标准星|譜線|谱线|碳星|沃夫-?瑞葉|'
      r'\b(?:spectroscopy|spectrograph|spectrum|spectra|spectral|grating|obafgkm|carbon\s+stars?)\b',
      caseSensitive: false,
    );
    for (final RegExpMatch m in spectrumPattern.allMatches(next).toList()) {
      module = ObservingModuleIntent.spectrum;
      next = _blankSpan(next, m.start, m.end);
    }

    // Lunar eclipse cues must be matched before solar eclipse so "lunar
    // eclipse" / "moon eclipse" routes to night sky with Moon targetHint
    // instead of solar. Leave "lunar"/"moon" in place for category extraction.
    final RegExp lunarEclipseLead = RegExp(
      r'\b(?:lunar|moon)\s+(eclipses?)\b',
      caseSensitive: false,
    );
    for (final RegExpMatch m in lunarEclipseLead.allMatches(next).toList()) {
      module ??= ObservingModuleIntent.nightSky;
      if (tod == TimeOfDayIntent.unspecified) {
        tod = TimeOfDayIntent.night;
      }
      final int eclipseStart = next.toLowerCase().indexOf(
        m.group(1)!.toLowerCase(),
        m.start,
      );
      next = _blankSpan(next, eclipseStart, m.end);
    }
    final RegExp lunarEclipseOf = RegExp(
      r'\b(eclipses?)\s+of\s+(?:the\s+)?moon\b',
      caseSensitive: false,
    );
    for (final RegExpMatch m in lunarEclipseOf.allMatches(next).toList()) {
      module ??= ObservingModuleIntent.nightSky;
      if (tod == TimeOfDayIntent.unspecified) {
        tod = TimeOfDayIntent.night;
      }
      next = _blankSpan(next, m.start, m.start + m.group(1)!.length);
    }

    // Solar cues: "transit" only counts as solar for Mercury/Venus/solar
    // transits, not meridian transits like "Jupiter transit" or "M42 transit".
    final RegExp solarPattern = RegExp(
      r'太陽黑子|太阳黑子|太陽|太阳|日面|黑子|日珥|日食|日蝕|凌日|白光太陽|鈣K|钙K|'
      r'\b(?:sunspots?|solar\s+eclipses?|solar\s+transits?|'
      r'(?:mercury|venus)\s+transits?|transits?\s+of\s+(?:mercury|venus)|'
      r'solar|sun|prominences?|eclipses?)\b',
      caseSensitive: false,
    );
    for (final RegExpMatch m in solarPattern.allMatches(next).toList()) {
      module ??= ObservingModuleIntent.solar;
      if (module == ObservingModuleIntent.solar) {
        tod = TimeOfDayIntent.daytime;
      }
      next = _blankSpan(next, m.start, m.end);
    }

    // Night-sky general cues
    final RegExp nightSkyPattern = RegExp(
      r'深空天體|深空天体|梅西耶|深空|夜空|星空|'
      r'\b(?:night\s+sky|deep\s+sky|dso|dsos|messier)\b',
      caseSensitive: false,
    );
    for (final RegExpMatch m in nightSkyPattern.allMatches(next).toList()) {
      module ??= ObservingModuleIntent.nightSky;
      if (tod == TimeOfDayIntent.unspecified) {
        tod = TimeOfDayIntent.night;
      }
      next = _blankSpan(next, m.start, m.end);
    }

    return _ModuleExtraction(module: module, timeOfDay: tod, working: next);
  }

  // ---------------------------------------------------------------------------
  // Place extraction
  // ---------------------------------------------------------------------------

  static _MatchExtraction _extractPrepositionPlace(String working) {
    // Chinese preposition: 在 / 去 / 到 / 於 <place>
    final RegExp zhPlace = RegExp(
      r'[在去到於于]\s*([^\s,.\?!拍看觀观賞赏找查測测的]+?)'
      r'(?=\s|,|\.|\?|!|拍|拍攝|看|觀測|观测|觀察|观察|賞|找|查|測|的|'
      r'星雲|星云|星系|星團|星团|行星|恆星|恒星|亮星|雙星|双星|變星|变星|'
      r'木星|土星|火星|金星|水星|天王星|海王星|月球|月亮|$)',
    );
    final RegExpMatch? zhMatch = zhPlace.firstMatch(working);
    if (zhMatch != null) {
      final String candidate = zhMatch.group(1)!.trim();
      if (_isPlausiblePrepositionPlace(candidate)) {
        return _MatchExtraction(
          value: candidate,
          working: _blankSpan(working, zhMatch.start, zhMatch.end),
        );
      }
    }

    // English preposition: in / at / from / near <place>
    final RegExp enPlace = RegExp(
      r'\b(?:in|at|from|near)\s+'
      r"([A-Za-z\u00C0-\u024F\u4E00-\u9FFF][A-Za-z\u00C0-\u024F\u4E00-\u9FFF0-9\s'\-\.]{1,40}?)"
      r'(?=\s+(?:to|for|with|and|or|observe|observing|shoot|shooting|'
      r'photograph|photographing|image|imaging|view|viewing|watch|watching|'
      r'see|seeing|find|show|nebula|nebulae|nebulas|galaxy|galaxies|'
      r'cluster|clusters|planet|planets|planetary|star|stars|moon|lunar|'
      r'jupiter|saturn|mars|venus|mercury|uranus|neptune)\b|'
      r'\s*[,.\?!]|$)',
      caseSensitive: false,
    );
    final RegExpMatch? enMatch = enPlace.firstMatch(working);
    if (enMatch != null) {
      final String candidate = enMatch
          .group(1)!
          .trim()
          .replaceAll(RegExp(r'\s+'), ' ');
      if (_isPlausiblePrepositionPlace(candidate)) {
        return _MatchExtraction(
          value: candidate,
          working: _blankSpan(working, enMatch.start, enMatch.end),
        );
      }
    }

    return _MatchExtraction(value: null, working: working);
  }

  static _MatchExtraction _extractBareChinesePlace(String working) {
    // Handles compact Chinese queries without preposition like "今晚合歡山拍星雲"
    // after "今晚" and "星雲" have been blanked out → "  合歡山拍  ".
    // Anchor to leading whitespace and exclude place prepositions so a rejected
    // preposition phrase (e.g. "在我家") is never re-captured with its leading
    // preposition attached.
    final RegExp bare = RegExp(
      r'^\s*(?![在去到於于])([\u4E00-\u9FFF]{2,10})'
      r'(?=\s*(?:拍攝|拍摄|拍|觀測|观测|觀察|观察|看|賞|赏))',
    );
    final RegExpMatch? m = bare.firstMatch(working);
    if (m != null) {
      final String candidate = m.group(1)!.trim();
      if (_isPlausibleBareChinesePlace(candidate)) {
        return _MatchExtraction(
          value: candidate,
          working: _blankSpan(working, m.start, m.end),
        );
      }
    }
    return _MatchExtraction(value: null, working: working);
  }

  /// Shared plausibility checks for both preposition-introduced and bare place
  /// candidates.
  static bool _isPlausiblePlace(String s) {
    if (s.length < 2) {
      return false;
    }
    final String lower = s.toLowerCase();
    const Set<String> rejected = <String>{
      '這裡',
      '這裏',
      '這邊',
      '哪裡',
      '哪裏',
      '什麼',
      '什么',
      '怎麼',
      '怎么',
      '為什麼',
      '为什么',
      '適合',
      '适合',
      '新手',
      '進階',
      '天空',
      '夜空',
      '星空',
      'here',
      'there',
      'where',
      'what',
      'which',
      'when',
      'the sky',
      'sky',
      'home',
    };
    if (rejected.contains(lower)) {
      return false;
    }
    // Reject Chinese question/modifier/equipment/companion phrases that are
    // not place names.
    if (RegExp(
      r'什麼|什么|怎麼|怎么|為什麼|为什么|哪裡|哪里|適合|适合|推薦|推荐|'
      r'新手|入門|入门|天氣|天气|滿月|满月|新月|流星雨|'
      r'望遠鏡|望远镜|雙筒|双筒|相機|相机|赤道儀|赤道仪|濾鏡|滤镜|腳架|脚架|'
      r'小孩|朋友|家人|肉眼',
    ).hasMatch(s)) {
      return false;
    }
    return true;
  }

  /// Plausibility check for places introduced by an explicit preposition
  /// (e.g. "在和平區", "去都蘭"). Keeps real place names that start with
  /// characters like 和 or 都, while still rejecting personal-pronoun phrases
  /// such as "在我家".
  static bool _isPlausiblePrepositionPlace(String s) {
    if (!_isPlausiblePlace(s)) {
      return false;
    }
    if (RegExp(r'^(?:我|你|您|他|她|它)').hasMatch(s)) {
      return false;
    }
    return true;
  }

  /// Stricter plausibility check for bare Chinese place candidates without a
  /// leading preposition (e.g. "今晚合歡山拍星雲"), filtering out pronouns,
  /// auxiliaries, prepositions, and action verbs like "可以", "我想", "用望遠鏡".
  static bool _isPlausibleBareChinesePlace(String s) {
    if (!_isPlausiblePlace(s)) {
      return false;
    }
    if (RegExp(
      r'^(?:我|你|您|他|她|它|們|想|要|可以|能夠|能(?!高)|會|会|用|使用|拿|'
      r'帶|带|跟|和|與|与|一起|再|還|还|先|應該|应该|準備|准备|幫|帮|請|请|'
      r'給|给|讓|让|試|试|找|查|不要|別|别|沒|没|不|很|最|都|也|就|只|才|'
      r'比較|比较|大概|可能|如果|要是|在|去|到|於|于)',
    ).hasMatch(s)) {
      return false;
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Category extraction
  // ---------------------------------------------------------------------------

  static _CategoryExtraction _extractCategory(String working) {
    TargetCategory? category;
    String? targetHint;
    String next = working;

    // Specific planets & Moon → planet category + targetHint
    final List<({RegExp pattern, String hint})>
    planetHints = <({RegExp pattern, String hint})>[
      (
        pattern: RegExp(r'木星|\bjupiter\b', caseSensitive: false),
        hint: 'Jupiter',
      ),
      (pattern: RegExp(r'土星|\bsaturn\b', caseSensitive: false), hint: 'Saturn'),
      (pattern: RegExp(r'火星|\bmars\b', caseSensitive: false), hint: 'Mars'),
      (pattern: RegExp(r'金星|\bvenus\b', caseSensitive: false), hint: 'Venus'),
      (
        pattern: RegExp(r'水星|\bmercury\b', caseSensitive: false),
        hint: 'Mercury',
      ),
      (
        pattern: RegExp(r'天王星|\buranus\b', caseSensitive: false),
        hint: 'Uranus',
      ),
      (
        pattern: RegExp(r'海王星|\bneptune\b', caseSensitive: false),
        hint: 'Neptune',
      ),
      (
        pattern: RegExp(r'月球|月亮|\b(?:moon|lunar)\b', caseSensitive: false),
        hint: 'Moon',
      ),
    ];
    for (final ({RegExp pattern, String hint}) item in planetHints) {
      final RegExpMatch? m = item.pattern.firstMatch(next);
      if (m != null) {
        category ??= TargetCategory.planet;
        targetHint ??= item.hint;
        next = _blankSpan(next, m.start, m.end);
      }
    }

    // Broad categories
    final List<({RegExp pattern, TargetCategory cat})>
    categories = <({RegExp pattern, TargetCategory cat})>[
      (
        pattern: RegExp(
          r'發射星雲|发射星云|反射星雲|反射星云|行星狀星雲|行星状星云|暗星雲|暗星云|超新星殘骸|星雲|星云|'
          r'\b(?:planetary\s+nebulae?|emission\s+nebulae?|reflection\s+nebulae?|dark\s+nebulae?|nebulae|nebulas|nebula)\b',
          caseSensitive: false,
        ),
        cat: TargetCategory.nebula,
      ),
      (
        pattern: RegExp(
          r'螺旋星系|橢圓星系|椭圆星系|星系|\b(?:galaxies|galaxy)\b',
          caseSensitive: false,
        ),
        cat: TargetCategory.galaxy,
      ),
      (
        pattern: RegExp(
          r'疏散星團|疏散星团|球狀星團|球状星团|星團|星团|'
          r'\b(?:open\s+clusters?|globular\s+clusters?|globulars?|clusters?)\b',
          caseSensitive: false,
        ),
        cat: TargetCategory.cluster,
      ),
      (
        pattern: RegExp(
          r'彗星|小行星|\b(?:comets?|asteroids?|minor\s+bod(?:y|ies))\b',
          caseSensitive: false,
        ),
        cat: TargetCategory.minorBody,
      ),
      (
        pattern: RegExp(r'行星|\b(?:planets?|planetary)\b', caseSensitive: false),
        cat: TargetCategory.planet,
      ),
      (
        pattern: RegExp(r'雙星|双星|\bdouble\s+stars?\b', caseSensitive: false),
        cat: TargetCategory.doubleStar,
      ),
      (
        pattern: RegExp(r'變星|变星|\bvariable\s+stars?\b', caseSensitive: false),
        cat: TargetCategory.variableStar,
      ),
      (
        pattern: RegExp(
          r'恆星|恒星|亮星|'
          r'\b(?:bright\s+stars?|stars?)\b',
          caseSensitive: false,
        ),
        cat: TargetCategory.star,
      ),
    ];

    for (final ({RegExp pattern, TargetCategory cat}) item in categories) {
      for (final RegExpMatch m in item.pattern.allMatches(next).toList()) {
        category ??= item.cat;
        next = _blankSpan(next, m.start, m.end);
      }
    }

    return _CategoryExtraction(
      category: category,
      targetHint: targetHint,
      working: next,
    );
  }

  // ---------------------------------------------------------------------------
  // Remainder / filler stripping
  // ---------------------------------------------------------------------------

  static String _stripFillers(String working) {
    String s = working;

    // Strip English filler words (whole words).
    s = s.replaceAll(
      RegExp(
        r'\b(?:i|we|me|my|want|wants|would|like|to|plan|planning|for|on|in|at|from|near|'
        r'the|a|an|some|any|show|find|list|check|search|look|looking|see|seeing|'
        r'observe|observing|observation|shoot|shooting|photograph|photographing|'
        r'photo|image|imaging|capture|capturing|view|viewing|watch|watching|'
        r'stella|sky|targets?|objects?|with|and|or|of)\b',
        caseSensitive: false,
      ),
      ' ',
    );

    // Strip Chinese filler verbs/particles.
    s = s.replaceAll(
      RegExp(
        r'幫我|帮我|請問|请问|一下|想要|想去|想看|想拍|我想|我要|可以|能夠|能够|'
        r'拍攝|拍摄|觀測|观测|觀察|观察|看看|找找|查詢|查询|列出|顯示|显示|'
        r'目標|目标|天體|天体|清單|清单|行程|'
        r'[想要去在到於于拍看賞赏找查測测的了嗎吗呢吧啊跟與和及]',
      ),
      ' ',
    );

    // Strip punctuation and whitespace.
    s = s.replaceAll(RegExp(r"""[,\.\?!;:\-\(\)\[\]「」『』""''\s]+"""), '');
    return s;
  }
}

class _DateExtraction {
  const _DateExtraction({
    required this.date,
    required this.working,
    this.timeOfDay = TimeOfDayIntent.unspecified,
  });

  final LocalDate? date;
  final TimeOfDayIntent timeOfDay;
  final String working;
}

class _TimeOfDayExtraction {
  const _TimeOfDayExtraction({required this.timeOfDay, required this.working});

  final TimeOfDayIntent timeOfDay;
  final String working;
}

class _ModuleExtraction {
  const _ModuleExtraction({
    required this.module,
    required this.timeOfDay,
    required this.working,
  });

  final ObservingModuleIntent? module;
  final TimeOfDayIntent timeOfDay;
  final String working;
}

class _MatchExtraction {
  const _MatchExtraction({required this.value, required this.working});

  final String? value;
  final String working;
}

class _CategoryExtraction {
  const _CategoryExtraction({
    required this.category,
    required this.targetHint,
    required this.working,
  });

  final TargetCategory? category;
  final String? targetHint;
  final String working;
}
