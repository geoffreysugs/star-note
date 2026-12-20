import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/ai/ai.dart';
import 'package:star_note/core/content/tutorial.dart';

void main() {
  group('AiResponseVerifier', () {
    const EngineFactsIndex facts = EngineFactsIndex(
      times: <EngineClockFact>[
        EngineClockFact(minutesOfDay: 19 * 60 + 30, label: '19:30'),
        EngineClockFact(minutesOfDay: 22 * 60 + 40, label: '22:40'),
        EngineClockFact(minutesOfDay: 23 * 60 + 59, label: '23:59'),
      ],
      altitudesDeg: <double>[58.2, 62.0],
      magnitudes: <double>[4.0, -2.6, 21.4],
      scores: <double>[86, 92],
      percentages: <double>[18, 25],
      bortle: 3,
    );

    test(
      'passes when all stated figures match engine facts within tolerance',
      () {
        const String reply =
            '今晚 22:41 左右 M42 仰角約 58.5°，亮度 4.0 等，評分 86/100。'
            '地點為 Bortle 3（21.4 mag/arcsec²），月面照度 18%。'
            '午夜 00:01 仍在觀測視窗內。';

        final AiVerificationReport report = AiResponseVerifier.verify(
          reply,
          facts,
        );
        expect(report.checkedCount, 8);
        expect(report.hasDiscrepancies, isFalse);
        expect(report.discrepancies, isEmpty);
      },
    );

    test(
      'flags fabricated times, altitudes, magnitudes, scores, Bortle, and %',
      () {
        const String reply =
            'M42 rises at 21:00 and peaks at 78° with mag 1.2, score 50/100, '
            'under Bortle 6 skies with 80% moon illumination.';

        final AiVerificationReport report = AiResponseVerifier.verify(
          reply,
          facts,
        );
        expect(report.hasDiscrepancies, isTrue);
        expect(report.discrepancies.length, 6);

        expect(report.discrepancies[0].kind, AiNumericKind.time);
        expect(report.discrepancies[0].claimedText, '21:00');
        expect(report.discrepancies[0].nearestEngineText, '19:30');

        expect(report.discrepancies[1].kind, AiNumericKind.altitude);
        expect(report.discrepancies[1].claimedText, '78°');
        expect(report.discrepancies[1].nearestEngineText, '62.0°');

        expect(report.discrepancies[2].kind, AiNumericKind.magnitude);
        expect(report.discrepancies[2].claimedText, 'mag 1.2');
        expect(report.discrepancies[2].nearestEngineText, 'mag 4.0');

        expect(report.discrepancies[3].kind, AiNumericKind.score);
        expect(report.discrepancies[3].claimedText, '50/100');
        expect(report.discrepancies[3].nearestEngineText, '86/100');

        expect(report.discrepancies[4].kind, AiNumericKind.bortle);
        expect(report.discrepancies[4].claimedText, 'Bortle 6');
        expect(report.discrepancies[4].nearestEngineText, 'Bortle 3');

        expect(report.discrepancies[5].kind, AiNumericKind.percentage);
        expect(report.discrepancies[5].claimedText, '80%');
        expect(report.discrepancies[5].nearestEngineText, '25%');
      },
    );

    test('ignores catalogue IDs, ISO standards, dates, apertures, and list numbers', () {
      const String reply =
          '1. Observe M42 (NGC 1976) on 2026-12-14 with a 200 mm Dobsonian.\n'
          '2. Never view the Sun without ISO 12312-2 glasses.\n'
          '3. Azimuth is 185° toward the south.';

      final AiVerificationReport report = AiResponseVerifier.verify(
        reply,
        facts,
      );
      expect(report.checkedCount, 0);
      expect(report.hasDiscrepancies, isFalse);
    });

    test('ignores non-altitude angles (twilight depression, FOV, angular size) while still flagging mismatched altitudes', () {
      const EngineFactsIndex altFacts = EngineFactsIndex(
        altitudesDeg: <double>[52.0],
      );

      const String nonAltitudeReply =
          '太陽在地平線下 18° 時天文黃昏結束，此時望遠鏡視野約 1.2°，'
          'M31 角徑約 3°，與鄰星相距 5°。'
          'With a field of view about 1.2°, astronomical twilight ends when '
          'the Sun is 18° below the horizon.';
      final AiVerificationReport nonAltReport = AiResponseVerifier.verify(
        nonAltitudeReply,
        altFacts,
      );
      expect(nonAltReport.checkedCount, 0);
      expect(nonAltReport.hasDiscrepancies, isFalse);

      const String mismatchedAltReply = 'M42 最高仰角 78°。';
      final AiVerificationReport altReport = AiResponseVerifier.verify(
        mismatchedAltReply,
        altFacts,
      );
      expect(altReport.checkedCount, 1);
      expect(altReport.hasDiscrepancies, isTrue);
      expect(altReport.discrepancies.single.kind, AiNumericKind.altitude);
      expect(altReport.discrepancies.single.claimedText, '78°');
      expect(altReport.discrepancies.single.nearestEngineText, '52.0°');
    });

    test('does not let introductory 以下/below hide mismatched altitudes while still ignoring below-horizon angles', () {
      const EngineFactsIndex altFacts = EngineFactsIndex(
        altitudesDeg: <double>[52.0],
      );

      final AiVerificationReport zhIntro = AiResponseVerifier.verify(
        '以下是今晚的建議：M42 仰角 78°',
        altFacts,
      );
      expect(zhIntro.checkedCount, 1);
      expect(zhIntro.hasDiscrepancies, isTrue);
      expect(zhIntro.discrepancies.single.kind, AiNumericKind.altitude);
      expect(zhIntro.discrepancies.single.claimedText, '78°');

      final AiVerificationReport enIntro = AiResponseVerifier.verify(
        "Below are tonight's picks: M42 altitude 78°",
        altFacts,
      );
      expect(enIntro.checkedCount, 1);
      expect(enIntro.hasDiscrepancies, isTrue);
      expect(enIntro.discrepancies.single.kind, AiNumericKind.altitude);
      expect(enIntro.discrepancies.single.claimedText, '78°');

      // Label colons directly before the angle still keep the altitude cue.
      final AiVerificationReport colonLabel = AiResponseVerifier.verify(
        'M42 最高仰角：78°；Peak altitude: 79°',
        altFacts,
      );
      expect(colonLabel.checkedCount, 2);
      expect(colonLabel.discrepancies.length, 2);

      // Explicit below-horizon depression remains excluded.
      final AiVerificationReport twilight = AiResponseVerifier.verify(
        '太陽在地平線下 18° 時天文黃昏結束',
        altFacts,
      );
      expect(twilight.checkedCount, 0);
      expect(twilight.hasDiscrepancies, isFalse);
    });
  });

  group('AiTutorialCitationParser', () {
    final TutorialIndex index = TutorialIndex(<TutorialEntry>[
      TutorialEntry(
        id: 'm42-tonight',
        title: const LocalizedText(<ContentLang, String>{
          ContentLang.zhTW: '今晚拍 M42',
          ContentLang.en: 'Photograph M42 Tonight',
        }),
        summary: const LocalizedText(<ContentLang, String>{
          ContentLang.zhTW: '摘要',
          ContentLang.en: 'Summary',
        }),
        category: TutorialCategory.workflow,
        level: TutorialLevel.beginner,
        estimatedMinutes: 20,
        software: const <SoftwareRef>[],
        requires: const <String>[],
        links: const <TutorialLink>[],
        updated: DateTime.utc(2026, 12, 13),
        solar: false,
      ),
    ]);

    test('parses valid tutorial links and downgrades unknown IDs to plain text', () {
      const String reply =
          '可先看 [今晚拍 M42](tutorial:m42-tonight)，另外也參考 '
          '[不存在的教學](tutorial:fake-guide) 與重複的 [M42 流程](tutorial:m42-tonight)。';

      final List<AiReplySegment> segments = AiTutorialCitationParser.parse(
        reply,
        tutorialIndex: index,
      );

      final List<AiTutorialLinkSegment> links = segments
          .whereType<AiTutorialLinkSegment>()
          .toList();
      expect(links.length, 2);
      expect(links.first.tutorialId, 'm42-tonight');
      expect(links.first.label, '今晚拍 M42');

      // Unknown ID downgraded to plain text without the markdown syntax.
      final String combinedText = segments
          .whereType<AiTextSegment>()
          .map((AiTextSegment s) => s.text)
          .join();
      expect(combinedText, contains('不存在的教學'));
      expect(combinedText, isNot(contains('tutorial:fake-guide')));

      // Referenced IDs are deduplicated in first-seen order.
      expect(
        AiTutorialCitationParser.referencedTutorialIds(
          reply,
          tutorialIndex: index,
        ),
        <String>['m42-tonight'],
      );
    });
  });
}
