import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/time_span.dart';
import 'package:star_note/features/tonight/tonight_format.dart';
import 'package:star_note/l10n/generated/app_localizations_en.dart';
import 'package:star_note/l10n/generated/app_localizations_zh.dart';

void main() {
  final AppLocalizationsEn en = AppLocalizationsEn();
  final AppLocalizationsZhTw zhTw = AppLocalizationsZhTw();

  // Asia/Taipei is UTC+8 year-round: 11:00 UTC == 19:00 local.
  const String tz = 'Asia/Taipei';

  group('TonightFormat.visibleWindows', () {
    test('returns null when there are no visible spans', () {
      expect(TonightFormat.visibleWindows(const <TimeSpan>[], tz, en), isNull);
    });

    test('formats a single visible span in the observing time zone', () {
      final List<TimeSpan> spans = <TimeSpan>[
        TimeSpan(
          DateTime.utc(2026, 12, 14, 12, 30), // 20:30 local
          DateTime.utc(2026, 12, 14, 16, 45), // 00:45 local
        ),
      ];
      expect(TonightFormat.visibleWindows(spans, tz, en), '20:30–00:45');
      expect(TonightFormat.visibleWindows(spans, tz, zhTw), '20:30–00:45');
    });

    test(
      'lists two disjoint spans separately instead of merging first..last',
      () {
        final List<TimeSpan> spans = <TimeSpan>[
          TimeSpan(
            DateTime.utc(2026, 12, 14, 11), // 19:00 local
            DateTime.utc(2026, 12, 14, 12, 30), // 20:30 local
          ),
          TimeSpan(
            DateTime.utc(2026, 12, 14, 20), // 04:00 local
            DateTime.utc(2026, 12, 14, 21), // 05:00 local
          ),
        ];

        final String? enText = TonightFormat.visibleWindows(spans, tz, en);
        final String? zhText = TonightFormat.visibleWindows(spans, tz, zhTw);

        expect(enText, '19:00–20:30, 04:00–05:00');
        expect(enText, isNot('19:00–05:00'));
        expect(zhText, '19:00–20:30、04:00–05:00');
        expect(zhText, isNot('19:00–05:00'));
      },
    );

    test('truncates beyond maxSpans and appends omitted count', () {
      final List<TimeSpan> spans = <TimeSpan>[
        TimeSpan(
          DateTime.utc(2026, 12, 14, 11), // 19:00–20:00
          DateTime.utc(2026, 12, 14, 12),
        ),
        TimeSpan(
          DateTime.utc(2026, 12, 14, 15), // 23:00–00:00
          DateTime.utc(2026, 12, 14, 16),
        ),
        TimeSpan(
          DateTime.utc(2026, 12, 14, 20), // 04:00–05:00
          DateTime.utc(2026, 12, 14, 21),
        ),
      ];

      expect(
        TonightFormat.visibleWindows(spans, tz, en),
        '19:00–20:00, 23:00–00:00 (+1)',
      );
      expect(
        TonightFormat.visibleWindows(spans, tz, zhTw),
        '19:00–20:00、23:00–00:00（+1）',
      );
    });

    test(
      'retains span containing preferredInstant when more than maxSpans',
      () {
        final List<TimeSpan> spans = <TimeSpan>[
          TimeSpan(
            DateTime.utc(2026, 12, 14, 11), // 19:00–20:00
            DateTime.utc(2026, 12, 14, 12),
          ),
          TimeSpan(
            DateTime.utc(2026, 12, 14, 15), // 23:00–00:00
            DateTime.utc(2026, 12, 14, 16),
          ),
          TimeSpan(
            DateTime.utc(2026, 12, 14, 20), // 04:00–05:00
            DateTime.utc(2026, 12, 14, 21),
          ),
        ];
        final DateTime bestInThird = DateTime.utc(2026, 12, 14, 20, 30);

        expect(
          TonightFormat.visibleWindows(
            spans,
            tz,
            en,
            preferredInstant: bestInThird,
          ),
          '19:00–20:00, 04:00–05:00 (+1)',
        );
        expect(
          TonightFormat.visibleWindows(
            spans,
            tz,
            zhTw,
            preferredInstant: bestInThird,
          ),
          '19:00–20:00、04:00–05:00（+1）',
        );
        expect(
          TonightFormat.visibleWindows(
            spans,
            tz,
            en,
            preferredInstant: bestInThird,
            maxSpans: 1,
          ),
          '04:00–05:00 (+2)',
        );
      },
    );
  });
}
