import '../sky/observability.dart';
import 'equipment_profile.dart';

/// A common amateur-astronomy instrument preset used in the setup wizard and
/// equipment editor.
class EquipmentPreset {
  const EquipmentPreset({
    required this.id,
    required this.opticsKind,
    this.apertureMm,
    this.magnification,
    this.focalLengthMm,
    this.lightLossMag,
    this.eyepieceFocalLengthsMm = const <double>[],
    this.cameraSensorWidthMm,
    this.cameraSensorHeightMm,
    this.cameraPixelSizeUm,
    this.filters = const <ObservingFilter>{},
  });

  /// Stable preset identifier; mapped to localised display names in the UI.
  final String id;
  final OpticsKind opticsKind;
  final double? apertureMm;
  final double? magnification;
  final double? focalLengthMm;
  final double? lightLossMag;
  final List<double> eyepieceFocalLengthsMm;
  final double? cameraSensorWidthMm;
  final double? cameraSensorHeightMm;
  final double? cameraPixelSizeUm;
  final Set<ObservingFilter> filters;

  CameraSpec? get camera {
    if (cameraSensorWidthMm == null ||
        cameraSensorHeightMm == null ||
        cameraPixelSizeUm == null) {
      return null;
    }
    return CameraSpec(
      sensorWidthMm: cameraSensorWidthMm!,
      sensorHeightMm: cameraSensorHeightMm!,
      pixelSizeUm: cameraPixelSizeUm!,
    );
  }

  /// Scoring-model [Instrument] for previewing limiting-magnitude gain.
  Instrument toInstrument() => switch (opticsKind) {
    OpticsKind.nakedEye => const Instrument.nakedEye(),
    OpticsKind.binoculars => Instrument.binoculars(
      apertureMm: apertureMm!,
      magnification: magnification!,
    ),
    OpticsKind.telescope => Instrument.telescope(
      apertureMm: apertureMm!,
      lightLossMag:
          lightLossMag ?? EquipmentProfile.defaultLightLoss(opticsKind),
    ),
  };

  /// Creates an [EquipmentProfile] from this preset with [profileId] and
  /// [name].
  EquipmentProfile toProfile({
    required String profileId,
    required String name,
  }) => EquipmentProfile(
    id: profileId,
    name: name,
    opticsKind: opticsKind,
    apertureMm: apertureMm,
    magnification: magnification,
    focalLengthMm: focalLengthMm,
    lightLossMag: lightLossMag,
    eyepieceFocalLengthsMm: eyepieceFocalLengthsMm,
    camera: camera,
    filters: filters,
  );
}

/// Curated list of common visual and imaging setups, ordered from unaided eye
/// and binoculars up through typical refractors, reflectors, SCTs, and a
/// compact smart telescope.
abstract final class EquipmentPresets {
  static const EquipmentPreset nakedEye = EquipmentPreset(
    id: 'naked_eye',
    opticsKind: OpticsKind.nakedEye,
  );

  static const EquipmentPreset bino7x50 = EquipmentPreset(
    id: 'bino_7x50',
    opticsKind: OpticsKind.binoculars,
    apertureMm: 50,
    magnification: 7,
  );

  static const EquipmentPreset bino10x50 = EquipmentPreset(
    id: 'bino_10x50',
    opticsKind: OpticsKind.binoculars,
    apertureMm: 50,
    magnification: 10,
  );

  static const EquipmentPreset refractor70 = EquipmentPreset(
    id: 'refractor_70_700',
    opticsKind: OpticsKind.telescope,
    apertureMm: 70,
    focalLengthMm: 700,
    lightLossMag: 0.25,
    eyepieceFocalLengthsMm: <double>[25, 10],
  );

  static const EquipmentPreset refractor80Ed = EquipmentPreset(
    id: 'refractor_80_480_ed',
    opticsKind: OpticsKind.telescope,
    apertureMm: 80,
    focalLengthMm: 480,
    lightLossMag: 0.2,
    eyepieceFocalLengthsMm: <double>[25, 9],
  );

  static const EquipmentPreset refractor102Ed = EquipmentPreset(
    id: 'refractor_102_714_ed',
    opticsKind: OpticsKind.telescope,
    apertureMm: 102,
    focalLengthMm: 714,
    lightLossMag: 0.2,
    eyepieceFocalLengthsMm: <double>[28, 12, 6],
  );

  static const EquipmentPreset newtonian130 = EquipmentPreset(
    id: 'newtonian_130_650',
    opticsKind: OpticsKind.telescope,
    apertureMm: 130,
    focalLengthMm: 650,
    lightLossMag: 0.4,
    eyepieceFocalLengthsMm: <double>[25, 10],
  );

  static const EquipmentPreset dobsonian150 = EquipmentPreset(
    id: 'dobsonian_150_1200',
    opticsKind: OpticsKind.telescope,
    apertureMm: 150,
    focalLengthMm: 1200,
    lightLossMag: 0.4,
    eyepieceFocalLengthsMm: <double>[25, 10],
  );

  static const EquipmentPreset dobsonian200 = EquipmentPreset(
    id: 'dobsonian_200_1200',
    opticsKind: OpticsKind.telescope,
    apertureMm: 200,
    focalLengthMm: 1200,
    lightLossMag: 0.4,
    eyepieceFocalLengthsMm: <double>[25, 10],
  );

  static const EquipmentPreset sct203 = EquipmentPreset(
    id: 'sct_203_2032',
    opticsKind: OpticsKind.telescope,
    apertureMm: 203,
    focalLengthMm: 2032,
    lightLossMag: 0.45,
    eyepieceFocalLengthsMm: <double>[25, 12],
  );

  static const EquipmentPreset dobsonian254 = EquipmentPreset(
    id: 'dobsonian_254_1200',
    opticsKind: OpticsKind.telescope,
    apertureMm: 254,
    focalLengthMm: 1200,
    lightLossMag: 0.4,
    eyepieceFocalLengthsMm: <double>[30, 12, 6],
  );

  /// Compact 50mm f/5 smart telescope (e.g. Seestar S50 class).
  static const EquipmentPreset smart50 = EquipmentPreset(
    id: 'smart_50_250',
    opticsKind: OpticsKind.telescope,
    apertureMm: 50,
    focalLengthMm: 250,
    lightLossMag: 0.25,
    cameraSensorWidthMm: 5.57,
    cameraSensorHeightMm: 3.13,
    cameraPixelSizeUm: 2.9,
    filters: <ObservingFilter>{ObservingFilter.dualBand},
  );

  static const List<EquipmentPreset> all = <EquipmentPreset>[
    nakedEye,
    bino7x50,
    bino10x50,
    refractor70,
    refractor80Ed,
    refractor102Ed,
    newtonian130,
    dobsonian150,
    dobsonian200,
    sct203,
    dobsonian254,
    smart50,
  ];

  static EquipmentPreset? byId(String id) {
    for (final EquipmentPreset preset in all) {
      if (preset.id == id) {
        return preset;
      }
    }
    return null;
  }
}
