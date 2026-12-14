import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/spectrum/spectral_lines.dart';

void main() {
  group('SpectralTypeParser.primaryClass', () {
    test('parses standard OBAFGKM strings', () {
      expect(SpectralTypeParser.primaryClass('O9.5Ib SB'), SpectralClass.o);
      expect(SpectralTypeParser.primaryClass('B0IV:evar'), SpectralClass.b);
      expect(SpectralTypeParser.primaryClass('A0Vvar'), SpectralClass.a);
      expect(SpectralTypeParser.primaryClass('F5IV-V'), SpectralClass.f);
      expect(SpectralTypeParser.primaryClass('G2V'), SpectralClass.g);
      expect(SpectralTypeParser.primaryClass('K1.5III'), SpectralClass.k);
      expect(SpectralTypeParser.primaryClass('M2Ib'), SpectralClass.m);
      expect(SpectralTypeParser.primaryClass('  A1V '), SpectralClass.a);
    });

    test('rejects non-OBAFGKM classes and empty inputs', () {
      expect(SpectralTypeParser.primaryClass('WC8 + O9I'), isNull);
      expect(SpectralTypeParser.primaryClass('WN7 + A'), isNull);
      expect(SpectralTypeParser.primaryClass('C5II'), isNull);
      expect(SpectralTypeParser.primaryClass('DA2'), isNull);
      expect(SpectralTypeParser.primaryClass('sdB'), isNull);
      expect(SpectralTypeParser.primaryClass('S4,4'), isNull);
      expect(SpectralTypeParser.primaryClass(''), isNull);
      expect(SpectralTypeParser.primaryClass(null), isNull);
    });
  });

  group('SpectralTypeParser.subtype', () {
    test('extracts integer and half-class subtypes', () {
      expect(SpectralTypeParser.subtype('A0V'), 0.0);
      expect(SpectralTypeParser.subtype('O9.5Ib'), 9.5);
      expect(SpectralTypeParser.subtype('G2V'), 2.0);
      expect(SpectralTypeParser.subtype('O...'), isNull);
      expect(SpectralTypeParser.subtype('WC8'), isNull);
    });
  });

  group('SpectralTypeParser.isA0VStandard', () {
    test('accepts clean A0V main-sequence standards', () {
      expect(SpectralTypeParser.isA0VStandard('A0V'), isTrue);
      expect(SpectralTypeParser.isA0VStandard('A0Vn'), isTrue);
      expect(SpectralTypeParser.isA0VStandard('A0Vvar'), isTrue);
      expect(SpectralTypeParser.isA0VStandard('A0V SB'), isTrue);
      expect(SpectralTypeParser.isA0VStandard('A0V:'), isTrue);
    });

    test('rejects subgiants, giants, peculiar, emission, and composites', () {
      expect(SpectralTypeParser.isA0VStandard('A0IV'), isFalse);
      expect(SpectralTypeParser.isA0VStandard('A0III'), isFalse);
      expect(SpectralTypeParser.isA0VStandard('A0II'), isFalse);
      expect(SpectralTypeParser.isA0VStandard('A0Ia'), isFalse);
      expect(SpectralTypeParser.isA0VStandard('A0m...'), isFalse);
      expect(SpectralTypeParser.isA0VStandard('A0Vp'), isFalse);
      expect(SpectralTypeParser.isA0VStandard('A0Ve'), isFalse);
      expect(SpectralTypeParser.isA0VStandard('A0V + G5'), isFalse);
      expect(SpectralTypeParser.isA0VStandard('A1V'), isFalse);
      expect(SpectralTypeParser.isA0VStandard('B9.5V'), isFalse);
      expect(SpectralTypeParser.isA0VStandard(null), isFalse);
    });
  });

  group('SpectralLines and reference profiles', () {
    test('every OBAFGKM class has visible-range key lines', () {
      for (final SpectralClass cls in SpectralClass.values) {
        final List<SpectralLine> lines = SpectralLines.forClass(cls);
        expect(lines, isNotEmpty, reason: 'class ${cls.letter}');
        for (final SpectralLine line in lines) {
          expect(
            line.wavelengthNm,
            inInclusiveRange(
              SpectralLines.visibleMinNm,
              SpectralLines.visibleMaxNm,
            ),
            reason: '${cls.letter} ${line.label}',
          );
        }
      }
    });

    test('special categories expose their signature spectral features', () {
      final SpectralReferenceProfile be = SpectralLines.referenceProfile(
        category: SpectralTargetCategory.beStar,
      );
      expect(be.hasContinuum, isTrue);
      expect(
        be.lines.any(
          (SpectralLine l) =>
              l.wavelengthNm == 656.3 && l.kind == SpectralLineKind.emission,
        ),
        isTrue,
      );

      final SpectralReferenceProfile carbon = SpectralLines.referenceProfile(
        category: SpectralTargetCategory.carbonStar,
      );
      expect(
        carbon.lines.any(
          (SpectralLine l) =>
              l.label.contains('C₂') &&
              l.kind == SpectralLineKind.molecularBand,
        ),
        isTrue,
      );

      final SpectralReferenceProfile mStar = SpectralLines.referenceProfile(
        category: SpectralTargetCategory.mTypeStar,
      );
      expect(
        mStar.lines.any(
          (SpectralLine l) =>
              l.label == 'TiO' && l.kind == SpectralLineKind.molecularBand,
        ),
        isTrue,
      );

      final SpectralReferenceProfile wrWc = SpectralLines.referenceProfile(
        category: SpectralTargetCategory.wolfRayet,
        spectralType: 'WC7pd + O5',
      );
      expect(
        wrWc.lines.any((SpectralLine l) => l.label.contains('C IV')),
        true,
      );

      final SpectralReferenceProfile wrWn = SpectralLines.referenceProfile(
        category: SpectralTargetCategory.wolfRayet,
        spectralType: 'WN6',
      );
      expect(
        wrWn.lines.any((SpectralLine l) => l.wavelengthNm == 468.6),
        isTrue,
      );

      final SpectralReferenceProfile pn = SpectralLines.referenceProfile(
        category: SpectralTargetCategory.planetaryNebula,
      );
      expect(pn.hasContinuum, isFalse);
      expect(
        pn.lines.any(
          (SpectralLine l) =>
              l.label == '[O III]' &&
              l.wavelengthNm == 500.7 &&
              l.kind == SpectralLineKind.emission,
        ),
        isTrue,
      );

      final SpectralReferenceProfile hii = SpectralLines.referenceProfile(
        category: SpectralTargetCategory.hiiRegion,
      );
      expect(hii.hasContinuum, isFalse);
      expect(
        hii.lines.any((SpectralLine l) => l.wavelengthNm == 656.3),
        isTrue,
      );
      expect(
        hii.lines.any((SpectralLine l) => l.wavelengthNm == 500.7),
        isTrue,
      );
    });
  });
}
