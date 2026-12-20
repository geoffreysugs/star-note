import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/nlp/nlp.dart';
import 'package:star_note/core/plan/tonight_plan.dart';

void main() {
  // 2026-12-16 is a Wednesday (ISO weekday 3).
  const LocalDate wed = LocalDate(2026, 12, 16);
  // 2026-12-19 is a Saturday (ISO weekday 6).
  const LocalDate sat = LocalDate(2026, 12, 19);
  // 2026-12-20 is a Sunday (ISO weekday 7).
  const LocalDate sun = LocalDate(2026, 12, 20);

  group('ObservingQueryRuleParser — Chinese sentences', () {
    test('parses 今晚 / 明晚 / 後天 / 大後天 / 昨晚 / N天後', () {
      final ParsedObservingQuery tonight = ObservingQueryRuleParser.parse(
        '今晚',
        referenceDate: wed,
      );
      expect(tonight.date, wed);
      expect(tonight.timeOfDay, TimeOfDayIntent.night);
      expect(tonight.module, ObservingModuleIntent.nightSky);
      expect(tonight.confidence, ParseConfidence.high);
      expect(tonight.needsAiFallback, isFalse);

      final ParsedObservingQuery tomorrowNight = ObservingQueryRuleParser.parse(
        '明晚看星系',
        referenceDate: wed,
      );
      expect(tomorrowNight.date, const LocalDate(2026, 12, 17));
      expect(tomorrowNight.timeOfDay, TimeOfDayIntent.night);
      expect(tomorrowNight.category, TargetCategory.galaxy);
      expect(tomorrowNight.needsAiFallback, isFalse);

      final ParsedObservingQuery dayAfter = ObservingQueryRuleParser.parse(
        '後天晚上拍星團',
        referenceDate: wed,
      );
      expect(dayAfter.date, const LocalDate(2026, 12, 18));
      expect(dayAfter.category, TargetCategory.cluster);
      expect(dayAfter.needsAiFallback, isFalse);

      final ParsedObservingQuery inThree = ObservingQueryRuleParser.parse(
        '大後天',
        referenceDate: wed,
      );
      expect(inThree.date, const LocalDate(2026, 12, 19));

      final ParsedObservingQuery lastNight = ObservingQueryRuleParser.parse(
        '昨晚',
        referenceDate: wed,
      );
      expect(lastNight.date, const LocalDate(2026, 12, 15));

      final ParsedObservingQuery inFive = ObservingQueryRuleParser.parse(
        '5天後看木星',
        referenceDate: wed,
      );
      expect(inFive.date, const LocalDate(2026, 12, 21));
      expect(inFive.category, TargetCategory.planet);
      expect(inFive.targetHint, 'Jupiter');
      expect(inFive.needsAiFallback, isFalse);
    });

    test('parses 明天白天 and solar queries', () {
      final ParsedObservingQuery q1 = ObservingQueryRuleParser.parse(
        '明天白天',
        referenceDate: wed,
      );
      expect(q1.date, const LocalDate(2026, 12, 17));
      expect(q1.timeOfDay, TimeOfDayIntent.daytime);
      expect(q1.module, ObservingModuleIntent.solar);
      expect(q1.needsAiFallback, isFalse);

      final ParsedObservingQuery q2 = ObservingQueryRuleParser.parse(
        '今天下午看太陽黑子',
        referenceDate: wed,
      );
      expect(q2.date, wed);
      expect(q2.timeOfDay, TimeOfDayIntent.daytime);
      expect(q2.module, ObservingModuleIntent.solar);
      expect(q2.needsAiFallback, isFalse);

      final ParsedObservingQuery q3 = ObservingQueryRuleParser.parse(
        '下週日拍日珥',
        referenceDate: wed,
      );
      expect(q3.date, const LocalDate(2026, 12, 27));
      expect(q3.module, ObservingModuleIntent.solar);
      expect(q3.needsAiFallback, isFalse);
    });

    test('parses 這週末 / 下週末 across weekday, Saturday, and Sunday', () {
      expect(
        ObservingQueryRuleParser.parse('這週末', referenceDate: wed).date,
        const LocalDate(2026, 12, 19),
      );
      expect(
        ObservingQueryRuleParser.parse('下週末', referenceDate: wed).date,
        const LocalDate(2026, 12, 26),
      );
      expect(
        ObservingQueryRuleParser.parse('這週末', referenceDate: sat).date,
        sat,
      );
      expect(
        ObservingQueryRuleParser.parse('下週末', referenceDate: sat).date,
        const LocalDate(2026, 12, 26),
      );
      expect(
        ObservingQueryRuleParser.parse('這週末', referenceDate: sun).date,
        sun,
      );
      expect(
        ObservingQueryRuleParser.parse('下週末', referenceDate: sun).date,
        const LocalDate(2026, 12, 26),
      );
    });

    test('parses Chinese weekdays with 這/本/下/unqualified', () {
      expect(
        ObservingQueryRuleParser.parse('下週六', referenceDate: wed).date,
        const LocalDate(2026, 12, 26),
      );
      expect(
        ObservingQueryRuleParser.parse('這週五', referenceDate: wed).date,
        const LocalDate(2026, 12, 18),
      );
      expect(
        ObservingQueryRuleParser.parse('星期六', referenceDate: wed).date,
        const LocalDate(2026, 12, 19),
      );
      expect(
        ObservingQueryRuleParser.parse('禮拜一', referenceDate: wed).date,
        const LocalDate(2026, 12, 21),
      );
      expect(
        ObservingQueryRuleParser.parse('下星期三', referenceDate: wed).date,
        const LocalDate(2026, 12, 23),
      );
    });

    test('parses place + target + date combinations cleanly', () {
      final ParsedObservingQuery q1 = ObservingQueryRuleParser.parse(
        '在合歡山拍星雲',
        referenceDate: wed,
      );
      expect(q1.placeName, '合歡山');
      expect(q1.category, TargetCategory.nebula);
      expect(q1.module, ObservingModuleIntent.nightSky);
      expect(q1.needsAiFallback, isFalse);

      final ParsedObservingQuery q2 = ObservingQueryRuleParser.parse(
        '下週六在合歡山拍星雲',
        referenceDate: wed,
      );
      expect(q2.date, const LocalDate(2026, 12, 26));
      expect(q2.placeName, '合歡山');
      expect(q2.category, TargetCategory.nebula);
      expect(q2.needsAiFallback, isFalse);

      final ParsedObservingQuery q3 = ObservingQueryRuleParser.parse(
        '今晚合歡山拍星雲',
        referenceDate: wed,
      );
      expect(q3.date, wed);
      expect(q3.placeName, '合歡山');
      expect(q3.category, TargetCategory.nebula);
      expect(q3.needsAiFallback, isFalse);

      final ParsedObservingQuery q4 = ObservingQueryRuleParser.parse(
        '這週末去阿里山看土星',
        referenceDate: wed,
      );
      expect(q4.date, const LocalDate(2026, 12, 19));
      expect(q4.placeName, '阿里山');
      expect(q4.category, TargetCategory.planet);
      expect(q4.targetHint, 'Saturn');
      expect(q4.needsAiFallback, isFalse);
    });

    test('parses spectroscopy & catalog designations in Chinese', () {
      final ParsedObservingQuery spec = ObservingQueryRuleParser.parse(
        '今晚在陽明山測光譜',
        referenceDate: wed,
      );
      expect(spec.date, wed);
      expect(spec.placeName, '陽明山');
      expect(spec.module, ObservingModuleIntent.spectrum);
      expect(spec.needsAiFallback, isFalse);

      final ParsedObservingQuery messier = ObservingQueryRuleParser.parse(
        '明晚拍 M42',
        referenceDate: wed,
      );
      expect(messier.date, const LocalDate(2026, 12, 17));
      expect(messier.targetHint, 'M42');
      expect(messier.module, ObservingModuleIntent.nightSky);
      expect(messier.needsAiFallback, isFalse);
    });

    test('parses explicit Chinese and numeric dates & rejects invalid', () {
      expect(
        ObservingQueryRuleParser.parse('12月25日拍星雲', referenceDate: wed).date,
        const LocalDate(2026, 12, 25),
      );
      expect(
        ObservingQueryRuleParser.parse('1月5號看星系', referenceDate: wed).date,
        const LocalDate(2027, 1, 5),
      );
      expect(
        ObservingQueryRuleParser.parse('2027年2月14日', referenceDate: wed).date,
        const LocalDate(2027, 2, 14),
      );
      expect(
        ObservingQueryRuleParser.parse('2026-12-31', referenceDate: wed).date,
        const LocalDate(2026, 12, 31),
      );
      // Invalid calendar date must not roll over to March 2.
      expect(
        ObservingQueryRuleParser.parse('2026-02-30', referenceDate: wed).date,
        isNull,
      );
    });

    test('matches saved site names even without prepositions', () {
      final ParsedObservingQuery q = ObservingQueryRuleParser.parse(
        '合歡山武嶺這週末看星團',
        referenceDate: wed,
        savedSiteNames: const <String>['台北', '合歡山武嶺'],
      );
      expect(q.placeName, '合歡山武嶺');
      expect(q.date, const LocalDate(2026, 12, 19));
      expect(q.category, TargetCategory.cluster);
      expect(q.needsAiFallback, isFalse);
    });

    test(
      'does not misread common Chinese verbs/phrases as bare place names',
      () {
        final ParsedObservingQuery q1 = ObservingQueryRuleParser.parse(
          '今晚可以看什麼',
          referenceDate: wed,
        );
        expect(q1.placeName, isNull);
        expect(q1.date, wed);
        expect(q1.module, ObservingModuleIntent.nightSky);

        final ParsedObservingQuery q2 = ObservingQueryRuleParser.parse(
          '我想拍星雲',
          referenceDate: wed,
        );
        expect(q2.placeName, isNull);
        expect(q2.category, TargetCategory.nebula);
        expect(q2.module, ObservingModuleIntent.nightSky);

        final ParsedObservingQuery q3 = ObservingQueryRuleParser.parse(
          '今晚用望遠鏡看木星',
          referenceDate: wed,
        );
        expect(q3.placeName, isNull);
        expect(q3.date, wed);
        expect(q3.category, TargetCategory.planet);
        expect(q3.targetHint, 'Jupiter');

        final ParsedObservingQuery q4 = ObservingQueryRuleParser.parse(
          '帶小孩看月亮',
          referenceDate: wed,
        );
        expect(q4.placeName, isNull);
        expect(q4.category, TargetCategory.planet);
        expect(q4.targetHint, 'Moon');
      },
    );

    test('keeps real place names after prepositions and does not re-capture '
        'rejected preposition phrases as bare places', () {
      final ParsedObservingQuery dulan = ObservingQueryRuleParser.parse(
        '去都蘭看星星',
        referenceDate: wed,
      );
      expect(dulan.placeName, '都蘭');

      final ParsedObservingQuery heping = ObservingQueryRuleParser.parse(
        '在和平區拍星雲',
        referenceDate: wed,
      );
      expect(heping.placeName, '和平區');
      expect(heping.category, TargetCategory.nebula);
      expect(heping.module, ObservingModuleIntent.nightSky);
      expect(heping.needsAiFallback, isFalse);

      final ParsedObservingQuery myHome = ObservingQueryRuleParser.parse(
        '在我家看星星',
        referenceDate: wed,
      );
      expect(myHome.placeName, isNull);

      final ParsedObservingQuery tonightMyHome = ObservingQueryRuleParser.parse(
        '今晚在我家看月亮',
        referenceDate: wed,
      );
      expect(tonightMyHome.placeName, isNull);
      expect(tonightMyHome.date, wed);
      expect(tonightMyHome.targetHint, 'Moon');
    });

    test('uses local calendar date for daytime/solar queries after midnight (02:00)', () {
      // 02:00 on 2026-12-17: observing evening is still 2026-12-16, while
      // local calendar date is 2026-12-17.
      const LocalDate observingRef = LocalDate(2026, 12, 16);
      const LocalDate calendarRef = LocalDate(2026, 12, 17);

      final ParsedObservingQuery zhDay = ObservingQueryRuleParser.parse(
        '今天白天看太陽',
        referenceDate: observingRef,
        referenceCalendarDate: calendarRef,
      );
      expect(zhDay.date, calendarRef);
      expect(zhDay.timeOfDay, TimeOfDayIntent.daytime);
      expect(zhDay.module, ObservingModuleIntent.solar);

      final ParsedObservingQuery enDay = ObservingQueryRuleParser.parse(
        'today daytime',
        referenceDate: observingRef,
        referenceCalendarDate: calendarRef,
      );
      expect(enDay.date, calendarRef);
      expect(enDay.timeOfDay, TimeOfDayIntent.daytime);
      expect(enDay.module, ObservingModuleIntent.solar);

      // Nighttime queries at 02:00 still refer to the current observing night.
      final ParsedObservingQuery zhNight = ObservingQueryRuleParser.parse(
        '今晚看星雲',
        referenceDate: observingRef,
        referenceCalendarDate: calendarRef,
      );
      expect(zhNight.date, observingRef);
      expect(zhNight.module, ObservingModuleIntent.nightSky);
    });
  });

  group('ObservingQueryRuleParser — English sentences', () {
    test('parses tonight / tomorrow / weekend / next Saturday', () {
      final ParsedObservingQuery q1 = ObservingQueryRuleParser.parse(
        'tonight',
        referenceDate: wed,
      );
      expect(q1.date, wed);
      expect(q1.timeOfDay, TimeOfDayIntent.night);
      expect(q1.module, ObservingModuleIntent.nightSky);
      expect(q1.needsAiFallback, isFalse);

      final ParsedObservingQuery q2 = ObservingQueryRuleParser.parse(
        'tomorrow daytime',
        referenceDate: wed,
      );
      expect(q2.date, const LocalDate(2026, 12, 17));
      expect(q2.timeOfDay, TimeOfDayIntent.daytime);
      expect(q2.module, ObservingModuleIntent.solar);
      expect(q2.needsAiFallback, isFalse);

      final ParsedObservingQuery q3 = ObservingQueryRuleParser.parse(
        'this weekend',
        referenceDate: wed,
      );
      expect(q3.date, const LocalDate(2026, 12, 19));
      expect(q3.needsAiFallback, isFalse);

      final ParsedObservingQuery q4 = ObservingQueryRuleParser.parse(
        'next Saturday',
        referenceDate: wed,
      );
      expect(q4.date, const LocalDate(2026, 12, 26));
      expect(q4.needsAiFallback, isFalse);

      final ParsedObservingQuery q5 = ObservingQueryRuleParser.parse(
        'in 4 days',
        referenceDate: wed,
      );
      expect(q5.date, const LocalDate(2026, 12, 20));
      expect(q5.placeName, isNull);
      expect(q5.needsAiFallback, isFalse);
    });

    test('parses English place + category + date combinations', () {
      final ParsedObservingQuery q1 = ObservingQueryRuleParser.parse(
        'shoot nebulae at Hehuanshan this weekend',
        referenceDate: wed,
      );
      expect(q1.date, const LocalDate(2026, 12, 19));
      expect(q1.placeName, 'Hehuanshan');
      expect(q1.category, TargetCategory.nebula);
      expect(q1.module, ObservingModuleIntent.nightSky);
      expect(q1.needsAiFallback, isFalse);

      final ParsedObservingQuery q2 = ObservingQueryRuleParser.parse(
        'observe galaxies in Mauna Kea on Dec 25',
        referenceDate: wed,
      );
      expect(q2.date, const LocalDate(2026, 12, 25));
      expect(q2.placeName, 'Mauna Kea');
      expect(q2.category, TargetCategory.galaxy);
      expect(q2.needsAiFallback, isFalse);

      final ParsedObservingQuery q3 = ObservingQueryRuleParser.parse(
        'at midnight observe Jupiter in Taipei',
        referenceDate: wed,
      );
      expect(q3.timeOfDay, TimeOfDayIntent.night);
      expect(q3.placeName, 'Taipei');
      expect(q3.category, TargetCategory.planet);
      expect(q3.targetHint, 'Jupiter');
      expect(q3.needsAiFallback, isFalse);

      final ParsedObservingQuery q4 = ObservingQueryRuleParser.parse(
        'spectroscopy tonight from Alishan',
        referenceDate: wed,
      );
      expect(q4.date, wed);
      expect(q4.placeName, 'Alishan');
      expect(q4.module, ObservingModuleIntent.spectrum);
      expect(q4.needsAiFallback, isFalse);

      final ParsedObservingQuery q5 = ObservingQueryRuleParser.parse(
        'sunspots tomorrow morning',
        referenceDate: wed,
      );
      expect(q5.date, const LocalDate(2026, 12, 17));
      expect(q5.timeOfDay, TimeOfDayIntent.daytime);
      expect(q5.module, ObservingModuleIntent.solar);
      expect(q5.needsAiFallback, isFalse);

      final ParsedObservingQuery q6 = ObservingQueryRuleParser.parse(
        'bright stars on 25 Jan 2027',
        referenceDate: wed,
      );
      expect(q6.date, const LocalDate(2027, 1, 25));
      expect(q6.category, TargetCategory.star);
      expect(q6.needsAiFallback, isFalse);

      final ParsedObservingQuery q7 = ObservingQueryRuleParser.parse(
        'NGC 7000 next Friday',
        referenceDate: wed,
      );
      expect(q7.date, const LocalDate(2026, 12, 25));
      expect(q7.targetHint, 'NGC 7000');
      expect(q7.module, ObservingModuleIntent.nightSky);
      expect(q7.needsAiFallback, isFalse);
    });

    test('flags ambiguous or complex queries for AI fallback', () {
      final ParsedObservingQuery q1 = ObservingQueryRuleParser.parse(
        '下次滿月適合新手拍什麼',
        referenceDate: wed,
      );
      expect(q1.needsAiFallback, isTrue);
      expect(q1.placeName, isNull);

      final ParsedObservingQuery q2 = ObservingQueryRuleParser.parse(
        'when is the next meteor shower',
        referenceDate: wed,
      );
      expect(q2.isEmpty, isTrue);
      expect(q2.confidence, ParseConfidence.none);
      expect(q2.needsAiFallback, isTrue);

      final ParsedObservingQuery q3 = ObservingQueryRuleParser.parse(
        '   ',
        referenceDate: wed,
      );
      expect(q3.isEmpty, isTrue);
      expect(q3.needsAiFallback, isFalse);
    });

    test(
      'distinguishes lunar eclipse and meridian transits from solar cues',
      () {
        final ParsedObservingQuery lunar = ObservingQueryRuleParser.parse(
          'lunar eclipse tonight',
          referenceDate: wed,
        );
        expect(lunar.date, wed);
        expect(lunar.module, ObservingModuleIntent.nightSky);
        expect(lunar.targetHint, 'Moon');

        final ParsedObservingQuery jupTransit = ObservingQueryRuleParser.parse(
          'Jupiter transit',
          referenceDate: wed,
        );
        expect(jupTransit.module, ObservingModuleIntent.nightSky);
        expect(jupTransit.category, TargetCategory.planet);
        expect(jupTransit.targetHint, 'Jupiter');

        final ParsedObservingQuery m42Transit = ObservingQueryRuleParser.parse(
          'when does M42 transit',
          referenceDate: wed,
        );
        expect(m42Transit.module, ObservingModuleIntent.nightSky);
        expect(m42Transit.targetHint, 'M42');

        final ParsedObservingQuery mercuryTransit =
            ObservingQueryRuleParser.parse(
              'transit of Mercury',
              referenceDate: wed,
            );
        expect(mercuryTransit.module, ObservingModuleIntent.solar);
        expect(mercuryTransit.timeOfDay, TimeOfDayIntent.daytime);

        final ParsedObservingQuery venusTransit =
            ObservingQueryRuleParser.parse('Venus transit', referenceDate: wed);
        expect(venusTransit.module, ObservingModuleIntent.solar);

        final ParsedObservingQuery solarEclipse =
            ObservingQueryRuleParser.parse('solar eclipse', referenceDate: wed);
        expect(solarEclipse.module, ObservingModuleIntent.solar);
      },
    );
  });
}
