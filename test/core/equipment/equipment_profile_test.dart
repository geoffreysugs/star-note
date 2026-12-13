import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/equipment/equipment_presets.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/sky/observability.dart';

void main() {
  group('EquipmentProfile', () {
    test('naked eye maps to Instrument.nakedEye', () {
      final EquipmentProfile p = EquipmentProfile(
        id: 'e1',
        name: 'Naked eye',
        opticsKind: OpticsKind.nakedEye,
      );
      final Instrument inst = p.toInstrument();
      expect(inst.isNakedEye, isTrue);
      expect(inst.pointGainMag, closeTo(0, 1e-9));
      expect(p.focalRatio, isNull);
      expect(p.hasSolarFilter, isFalse);
    });

    test('binoculars map to Instrument.binoculars', () {
      final EquipmentProfile p = EquipmentProfile(
        id: 'e2',
        name: '10x50',
        opticsKind: OpticsKind.binoculars,
        apertureMm: 50,
        magnification: 10,
      );
      final Instrument inst = p.toInstrument();
      expect(inst.apertureMm, 50);
      expect(inst.minMagnification, 10);
      expect(inst.maxMagnification, 10);
      expect(
        inst.pointGainMag,
        closeTo(5 * math.log(50 / 7) / math.ln10 - 0.3, 1e-6),
      );
    });

    test('telescope computes focal ratio, eyepiece powers, and camera FOV', () {
      final EquipmentProfile p = EquipmentProfile(
        id: 'e3',
        name: '8" Dob',
        opticsKind: OpticsKind.telescope,
        apertureMm: 200,
        focalLengthMm: 1200,
        eyepieceFocalLengthsMm: const <double>[25, 10],
        camera: CameraSpec(
          sensorWidthMm: 23.5,
          sensorHeightMm: 15.6,
          pixelSizeUm: 3.76,
        ),
        hasEquatorialMount: true,
        hasGuider: true,
        filters: const <ObservingFilter>{
          ObservingFilter.uhc,
          ObservingFilter.oiii,
        },
        spectrograph: SpectrographKind.transmissionGrating,
      );

      expect(p.focalRatio, closeTo(6.0, 1e-9));
      expect(p.eyepieceMagnifications, <double>[48, 120]);
      expect(p.imageScaleArcsecPerPx, closeTo(206.264806 * 3.76 / 1200, 1e-4));
      final ({double widthArcmin, double heightArcmin}) fov =
          p.cameraFovArcmin!;
      expect(fov.widthArcmin, closeTo(67.3, 0.2));
      expect(fov.heightArcmin, closeTo(44.7, 0.2));
      expect(p.hasSolarFilter, isFalse);

      final Instrument inst = p.toInstrument();
      expect(inst.apertureMm, 200);
      expect(inst.lightLossMag, 0.4);
    });

    test('solar filter detection only triggers for solar filters', () {
      final EquipmentProfile nightOnly = EquipmentProfile(
        id: 'n1',
        name: 'Night rig',
        opticsKind: OpticsKind.telescope,
        apertureMm: 80,
        filters: const <ObservingFilter>{
          ObservingFilter.hAlpha,
          ObservingFilter.dualBand,
          ObservingFilter.lightPollution,
        },
      );
      expect(nightOnly.hasSolarFilter, isFalse);
      expect(nightOnly.solarFilters, isEmpty);

      final EquipmentProfile solar = nightOnly.copyWith(
        filters: const <ObservingFilter>{
          ObservingFilter.solarWhiteLight,
          ObservingFilter.hAlpha,
        },
      );
      expect(solar.hasSolarFilter, isTrue);
      expect(solar.solarFilters, const <ObservingFilter>{
        ObservingFilter.solarWhiteLight,
      });
    });

    test('validates bounds and rejects invalid values', () {
      expect(
        EquipmentProfile.validate(
          name: '   ',
          opticsKind: OpticsKind.nakedEye,
          apertureMm: null,
          magnification: null,
          focalLengthMm: null,
          lightLossMag: 0,
        ),
        EquipmentProblem.nameEmpty,
      );
      expect(
        EquipmentProfile.validate(
          name: 'x' * 61,
          opticsKind: OpticsKind.nakedEye,
          apertureMm: null,
          magnification: null,
          focalLengthMm: null,
          lightLossMag: 0,
        ),
        EquipmentProblem.nameTooLong,
      );
      expect(
        EquipmentProfile.validate(
          name: 'Small',
          opticsKind: OpticsKind.telescope,
          apertureMm: 5,
          magnification: null,
          focalLengthMm: null,
          lightLossMag: 0.4,
        ),
        EquipmentProblem.aperture,
      );
      expect(
        EquipmentProfile.validate(
          name: 'Bino',
          opticsKind: OpticsKind.binoculars,
          apertureMm: 50,
          magnification: 0.5,
          focalLengthMm: null,
          lightLossMag: 0.3,
        ),
        EquipmentProblem.magnification,
      );
      expect(
        EquipmentProfile.validate(
          name: 'Scope',
          opticsKind: OpticsKind.telescope,
          apertureMm: 100,
          magnification: null,
          focalLengthMm: 20,
          lightLossMag: 0.4,
        ),
        EquipmentProblem.focalLength,
      );
      expect(
        EquipmentProfile.validate(
          name: 'Scope',
          opticsKind: OpticsKind.telescope,
          apertureMm: 100,
          magnification: null,
          focalLengthMm: 800,
          lightLossMag: 0.4,
          eyepieceFocalLengthsMm: const <double>[0.5],
        ),
        EquipmentProblem.eyepiece,
      );
    });

    test('JSON round-trip preserves all fields', () {
      final EquipmentProfile original = EquipmentProfile(
        id: 'eq-1',
        name: '80mm ED',
        opticsKind: OpticsKind.telescope,
        apertureMm: 80,
        focalLengthMm: 480,
        lightLossMag: 0.2,
        eyepieceFocalLengthsMm: const <double>[25, 9],
        camera: CameraSpec(
          sensorWidthMm: 11.3,
          sensorHeightMm: 11.3,
          pixelSizeUm: 3.76,
        ),
        hasEquatorialMount: true,
        hasGuider: true,
        filters: const <ObservingFilter>{
          ObservingFilter.solarWhiteLight,
          ObservingFilter.dualBand,
        },
        spectrograph: SpectrographKind.highResSpectrograph,
      );

      final EquipmentBook book = EquipmentBook(
        profiles: <EquipmentProfile>[original],
        selectedId: original.id,
        experienceLevel: ExperienceLevel.advanced,
        setupCompleted: true,
      );

      final EquipmentBook parsed = EquipmentBook.parse(book.toJsonString());
      expect(parsed.profiles, <EquipmentProfile>[original]);
      expect(parsed.selectedId, original.id);
      expect(parsed.experienceLevel, ExperienceLevel.advanced);
      expect(parsed.setupCompleted, isTrue);
    });
  });

  group('EquipmentBook', () {
    test('activeInstrument falls back to naked eye when empty', () {
      final EquipmentBook empty = EquipmentBook();
      expect(empty.selected, isNull);
      expect(empty.activeInstrument.isNakedEye, isTrue);
    });

    test('put, select, and remove maintain valid selectedId', () {
      final EquipmentProfile a = EquipmentProfile(
        id: 'a',
        name: 'A',
        opticsKind: OpticsKind.nakedEye,
      );
      final EquipmentProfile b = EquipmentProfile(
        id: 'b',
        name: 'B',
        opticsKind: OpticsKind.binoculars,
        apertureMm: 50,
        magnification: 10,
      );
      EquipmentBook book = EquipmentBook().put(a, select: true);
      expect(book.selectedId, 'a');

      book = book.put(b, select: true);
      expect(book.selectedId, 'b');

      book = book.select('a');
      expect(book.selectedId, 'a');

      book = book.remove('a');
      expect(book.selectedId, 'b');
      expect(book.profiles.length, 1);

      book = book.remove('b');
      expect(book.selectedId, isNull);
    });

    test('rejects unsupported formatVersion and malformed JSON', () {
      expect(
        () => EquipmentBook.parse('{"formatVersion": 99, "profiles": []}'),
        throwsFormatException,
      );
      expect(
        () => EquipmentBook.parse('{"formatVersion": 1, "profiles": "bad"}'),
        throwsFormatException,
      );
      expect(() => EquipmentBook.parse('not json'), throwsFormatException);
    });
  });

  group('EquipmentPresets', () {
    test('every preset has a unique id and builds a valid profile', () {
      final Set<String> ids = <String>{};
      for (final EquipmentPreset preset in EquipmentPresets.all) {
        expect(ids.add(preset.id), isTrue, reason: 'duplicate ${preset.id}');
        expect(EquipmentPresets.byId(preset.id), same(preset));
        final EquipmentProfile profile = preset.toProfile(
          profileId: 'p-${preset.id}',
          name: preset.id,
        );
        final Instrument inst = profile.toInstrument();
        expect(inst.apertureMm, greaterThanOrEqualTo(Instrument.eyePupilMm));
        expect(inst.pointGainMag, greaterThanOrEqualTo(0));
      }
      expect(EquipmentPresets.all.length, greaterThanOrEqualTo(10));
    });
  });
}
