/// The colour a star shows to the eye, from catalogue data only.
enum StarColour {
  blue,
  blueWhite,
  white,
  yellowWhite,
  yellow,
  orange,
  red;

  static final RegExp _class = RegExp(r'^(?:esd|sd|d|g)?([OBAFGKM])');

  /// From a spectral type such as `K3II`; `null` when the type does not start
  /// with a main class (carbon, Wolf-Rayet, metallic-line notation and so on).
  static StarColour? fromSpectralType(String? type) {
    final String? letter = _class.firstMatch(type?.trim() ?? '')?.group(1);
    return switch (letter) {
      'O' => blue,
      'B' => blueWhite,
      'A' => white,
      'F' => yellowWhite,
      'G' => yellow,
      'K' => orange,
      'M' => red,
      _ => null,
    };
  }

  /// From the B−V colour index. The boundaries are the approximate B−V of the
  /// main spectral classes.
  static StarColour? fromColorIndex(double? bv) {
    if (bv == null || !bv.isFinite) return null;
    if (bv < -0.3) return blue;
    if (bv < 0) return blueWhite;
    if (bv < 0.3) return white;
    if (bv < 0.58) return yellowWhite;
    if (bv < 0.81) return yellow;
    if (bv < 1.4) return orange;
    return red;
  }

  /// Both colours of a pair whose catalogue type names both, as in
  /// `K3II+B9.5V`. The companion is `null` when only one type is given.
  static ({StarColour? primary, StarColour? companion}) ofPair(String? type) {
    final List<String> parts = (type ?? '').split('+');
    return (
      primary: fromSpectralType(parts.first),
      companion: parts.length > 1 ? fromSpectralType(parts[1]) : null,
    );
  }
}
