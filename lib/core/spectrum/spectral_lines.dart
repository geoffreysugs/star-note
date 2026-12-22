// Spectral classification parser, key absorption/emission line wavelengths,
// and reference continuum profiles for OBAFGKM and special spectral targets.

/// Primary Morgan–Keenan spectral classes in temperature sequence.
enum SpectralClass {
  o('O', 33000, -0.32),
  b('B', 18000, -0.18),
  a('A', 9500, 0.00),
  f('F', 6800, 0.35),
  g('G', 5750, 0.65),
  k('K', 4500, 1.05),
  m('M', 3400, 1.55);

  const SpectralClass(this.letter, this.typicalTempK, this.typicalBv);

  /// Single uppercase MK letter (`O`..`M`).
  final String letter;

  /// Representative effective temperature (K) for reference continuum plots.
  final int typicalTempK;

  /// Typical B−V colour index for the class.
  final double typicalBv;
}

/// Broad spectroscopic target group in the spectroscopy module.
enum SpectralTargetCategory {
  /// One representative bright star per O, B, A, F, G, K, M class.
  obafgkmTour,

  /// Rapidly rotating B-type stars with circumstellar Hα emission.
  beStar,

  /// Cool asymptotic giant branch stars with deep C₂ Swan molecular bands.
  carbonStar,

  /// Hot evolved massive stars with broad He II / C / N emission lines.
  wolfRayet,

  /// Cool red giants/supergiants with prominent TiO molecular absorption bands.
  mTypeStar,

  /// Planetary nebulae dominated by forbidden [O III] 500.7/495.9 nm & Balmer
  /// emission lines.
  planetaryNebula,

  /// Diffuse H II emission nebulae dominated by Hα, [O III], and Hβ.
  hiiRegion,

  /// Giant planets: reflected sunlight with methane absorption bands.
  planet,

  /// Moonlight: a reflected solar spectrum.
  moonlight;

  /// True for gaseous nebulae whose flux is concentrated in narrow emission
  /// lines rather than a stellar continuum.
  bool get isEmissionNebula =>
      this == SpectralTargetCategory.planetaryNebula ||
      this == SpectralTargetCategory.hiiRegion;
}

/// Physical character of a spectroscopic feature.
enum SpectralLineKind {
  /// Dark absorption trough in a stellar continuum (e.g. Balmer in A stars).
  absorption,

  /// Bright narrow or broad emission line (e.g. [O III] 500.7 nm, Be Hα).
  emission,

  /// Broad molecular absorption bandhead (e.g. TiO in M stars, C₂ Swan in C).
  molecularBand,

  /// Classic P Cygni wind profile: blue-shifted absorption + red-shifted
  /// emission (e.g. P Cygni Hα / Hβ).
  pCygni,
}

/// One notable spectroscopic feature with laboratory wavelength in nanometres.
class SpectralLine {
  const SpectralLine({
    required this.id,
    required this.label,
    required this.wavelengthNm,
    required this.kind,
    this.bandEndNm,
    this.widthNm,
    this.relativeStrength = 0.7,
    this.requiresHighRes = false,
  });

  /// Stable identifier for UI / localization lookup.
  final String id;

  /// Standard spectroscopic notation (e.g. `Hα`, `[O III]`, `TiO`, `C₂ Swan`).
  final String label;

  /// Rest wavelength (or bandhead start for molecular bands), nanometres.
  final double wavelengthNm;

  /// Optional end wavelength (nm) for broad molecular bands or blended regions.
  final double? bandEndNm;

  /// Width of a broad absorption feature centred on [wavelengthNm], or `null`
  /// for a narrow line.
  final double? widthNm;

  final SpectralLineKind kind;

  /// Normalized visual prominence `0..1` for reference spectrum rendering.
  final double relativeStrength;

  /// True when the feature generally needs R ≈ 1000+ to resolve cleanly,
  /// false when visible at R ≈ 100 with a transmission grating.
  final bool requiresHighRes;

  @override
  bool operator ==(Object other) =>
      other is SpectralLine &&
      other.id == id &&
      other.label == label &&
      other.wavelengthNm == wavelengthNm &&
      other.bandEndNm == bandEndNm &&
      other.widthNm == widthNm &&
      other.kind == kind &&
      other.relativeStrength == relativeStrength &&
      other.requiresHighRes == requiresHighRes;

  @override
  int get hashCode => Object.hash(
    id,
    label,
    wavelengthNm,
    bandEndNm,
    widthNm,
    kind,
    relativeStrength,
    requiresHighRes,
  );

  @override
  String toString() =>
      'SpectralLine($label @ ${wavelengthNm.toStringAsFixed(1)} nm, ${kind.name})';
}

/// Reference continuum temperature and key lines for plotting a synthetic
/// reference spectrum in the 380–720 nm visible window.
class SpectralReferenceProfile {
  const SpectralReferenceProfile({
    required this.effectiveTempK,
    required this.hasContinuum,
    required this.lines,
  });

  /// Representative blackbody temperature (K) for continuum slope, or `0` for
  /// pure emission-line nebulae with negligible continuum.
  final int effectiveTempK;

  /// False for planetary nebulae / H II regions whose spectrum is dominated by
  /// discrete emission lines over a near-zero continuum.
  final bool hasContinuum;

  /// Key spectral features ordered by wavelength.
  final List<SpectralLine> lines;
}

/// Curated laboratory wavelengths (air wavelengths in nm) and reference line
/// sets for standard MK classes and special spectroscopic targets.
abstract final class SpectralLines {
  // Visible spectrum bounds used for reference charts (nm).
  static const double visibleMinNm = 380.0;
  static const double visibleMaxNm = 720.0;

  // --- Hydrogen Balmer series ---
  static const SpectralLine hDeltaAbs = SpectralLine(
    id: 'h_delta_abs',
    label: 'Hδ',
    wavelengthNm: 410.2,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.65,
  );
  static const SpectralLine hGammaAbs = SpectralLine(
    id: 'h_gamma_abs',
    label: 'Hγ',
    wavelengthNm: 434.0,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.78,
  );
  static const SpectralLine hBetaAbs = SpectralLine(
    id: 'h_beta_abs',
    label: 'Hβ',
    wavelengthNm: 486.1,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.90,
  );
  static const SpectralLine hAlphaAbs = SpectralLine(
    id: 'h_alpha_abs',
    label: 'Hα',
    wavelengthNm: 656.3,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.85,
  );

  static const SpectralLine hGammaEm = SpectralLine(
    id: 'h_gamma_em',
    label: 'Hγ',
    wavelengthNm: 434.0,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.45,
  );
  static const SpectralLine hBetaEm = SpectralLine(
    id: 'h_beta_em',
    label: 'Hβ',
    wavelengthNm: 486.1,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.72,
  );
  static const SpectralLine hAlphaEm = SpectralLine(
    id: 'h_alpha_em',
    label: 'Hα',
    wavelengthNm: 656.3,
    kind: SpectralLineKind.emission,
    relativeStrength: 1.0,
  );
  static const SpectralLine hAlphaPCygni = SpectralLine(
    id: 'h_alpha_pcygni',
    label: 'Hα (P Cyg)',
    wavelengthNm: 656.3,
    kind: SpectralLineKind.pCygni,
    relativeStrength: 1.0,
  );
  static const SpectralLine hBetaPCygni = SpectralLine(
    id: 'h_beta_pcygni',
    label: 'Hβ (P Cyg)',
    wavelengthNm: 486.1,
    kind: SpectralLineKind.pCygni,
    relativeStrength: 0.75,
  );

  // --- Helium lines (O, B, Wolf-Rayet) ---
  static const SpectralLine heII454Abs = SpectralLine(
    id: 'he2_454_abs',
    label: 'He II',
    wavelengthNm: 454.2,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.45,
    requiresHighRes: true,
  );
  static const SpectralLine heII469Abs = SpectralLine(
    id: 'he2_469_abs',
    label: 'He II',
    wavelengthNm: 468.6,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.55,
  );
  static const SpectralLine heII469Em = SpectralLine(
    id: 'he2_469_em',
    label: 'He II',
    wavelengthNm: 468.6,
    kind: SpectralLineKind.emission,
    relativeStrength: 1.0,
  );
  static const SpectralLine heI447Abs = SpectralLine(
    id: 'he1_447_abs',
    label: 'He I',
    wavelengthNm: 447.1,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.55,
  );
  static const SpectralLine heI588Abs = SpectralLine(
    id: 'he1_588_abs',
    label: 'He I',
    wavelengthNm: 587.6,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.55,
  );
  static const SpectralLine heI588Em = SpectralLine(
    id: 'he1_588_em',
    label: 'He I',
    wavelengthNm: 587.6,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.65,
  );
  static const SpectralLine heI668Em = SpectralLine(
    id: 'he1_668_em',
    label: 'He I',
    wavelengthNm: 667.8,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.45,
    requiresHighRes: true,
  );

  // --- Metal lines (F, G, K, M) ---
  static const SpectralLine caIIK = SpectralLine(
    id: 'ca2_k',
    label: 'Ca II K',
    wavelengthNm: 393.4,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.85,
  );
  static const SpectralLine caIIH = SpectralLine(
    id: 'ca2_h',
    label: 'Ca II H',
    wavelengthNm: 396.8,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.85,
  );
  static const SpectralLine caI423 = SpectralLine(
    id: 'ca1_423',
    label: 'Ca I',
    wavelengthNm: 422.7,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.65,
  );
  static const SpectralLine gBandCH = SpectralLine(
    id: 'g_band_ch',
    label: 'G-band (CH)',
    wavelengthNm: 430.4,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.72,
  );
  static const SpectralLine mgB = SpectralLine(
    id: 'mg_b',
    label: 'Mg b',
    wavelengthNm: 517.5,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.72,
  );
  static const SpectralLine feI527 = SpectralLine(
    id: 'fe1_527',
    label: 'Fe I',
    wavelengthNm: 527.0,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.55,
    requiresHighRes: true,
  );
  static const SpectralLine naD = SpectralLine(
    id: 'na_d',
    label: 'Na D',
    wavelengthNm: 589.3,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.80,
  );

  // --- Molecular bands: TiO (M-type stars) ---
  static const SpectralLine tio495 = SpectralLine(
    id: 'tio_495',
    label: 'TiO',
    wavelengthNm: 495.5,
    bandEndNm: 516.0,
    kind: SpectralLineKind.molecularBand,
    relativeStrength: 0.65,
  );
  static const SpectralLine tio545 = SpectralLine(
    id: 'tio_545',
    label: 'TiO',
    wavelengthNm: 544.8,
    bandEndNm: 560.0,
    kind: SpectralLineKind.molecularBand,
    relativeStrength: 0.72,
  );
  static const SpectralLine tio616 = SpectralLine(
    id: 'tio_616',
    label: 'TiO',
    wavelengthNm: 615.9,
    bandEndNm: 635.0,
    kind: SpectralLineKind.molecularBand,
    relativeStrength: 0.88,
  );
  static const SpectralLine tio705 = SpectralLine(
    id: 'tio_705',
    label: 'TiO',
    wavelengthNm: 705.4,
    bandEndNm: 719.0,
    kind: SpectralLineKind.molecularBand,
    relativeStrength: 0.95,
  );

  // --- Molecular bands: C₂ Swan (Carbon stars) ---
  static const SpectralLine c2Swan474 = SpectralLine(
    id: 'c2_474',
    label: 'C₂ Swan',
    wavelengthNm: 473.7,
    bandEndNm: 467.0,
    kind: SpectralLineKind.molecularBand,
    relativeStrength: 0.80,
  );
  static const SpectralLine c2Swan517 = SpectralLine(
    id: 'c2_517',
    label: 'C₂ Swan',
    wavelengthNm: 516.5,
    bandEndNm: 506.0,
    kind: SpectralLineKind.molecularBand,
    relativeStrength: 0.95,
  );
  static const SpectralLine c2Swan564 = SpectralLine(
    id: 'c2_564',
    label: 'C₂ Swan',
    wavelengthNm: 563.6,
    bandEndNm: 550.0,
    kind: SpectralLineKind.molecularBand,
    relativeStrength: 0.90,
  );
  static const SpectralLine cn692 = SpectralLine(
    id: 'cn_692',
    label: 'CN',
    wavelengthNm: 692.5,
    bandEndNm: 710.0,
    kind: SpectralLineKind.molecularBand,
    relativeStrength: 0.72,
  );

  // --- Wolf-Rayet broad emission blends (WC vs WN) ---
  static const SpectralLine cIII465Em = SpectralLine(
    id: 'c3_465_em',
    label: 'C III / C IV',
    wavelengthNm: 465.0,
    bandEndNm: 469.0,
    kind: SpectralLineKind.emission,
    relativeStrength: 1.0,
  );
  static const SpectralLine cIII569Em = SpectralLine(
    id: 'c3_569_em',
    label: 'C III',
    wavelengthNm: 569.6,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.90,
  );
  static const SpectralLine cIV581Em = SpectralLine(
    id: 'c4_581_em',
    label: 'C IV',
    wavelengthNm: 580.8,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.92,
  );
  static const SpectralLine cIII674Em = SpectralLine(
    id: 'c3_674_em',
    label: 'C III',
    wavelengthNm: 674.0,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.65,
  );
  static const SpectralLine nIII464Em = SpectralLine(
    id: 'n3_464_em',
    label: 'N III / N V',
    wavelengthNm: 464.0,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.82,
  );
  static const SpectralLine heII541Em = SpectralLine(
    id: 'he2_541_em',
    label: 'He II',
    wavelengthNm: 541.2,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.65,
  );
  static const SpectralLine heII656Em = SpectralLine(
    id: 'he2_656_em',
    label: 'He II / Hα',
    wavelengthNm: 656.0,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.78,
  );

  // --- Nebular forbidden emission lines (PN & H II) ---
  static const SpectralLine oIII4959 = SpectralLine(
    id: 'o3_4959',
    label: '[O III]',
    wavelengthNm: 495.9,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.68,
  );
  static const SpectralLine oIII5007 = SpectralLine(
    id: 'o3_5007',
    label: '[O III]',
    wavelengthNm: 500.7,
    kind: SpectralLineKind.emission,
    relativeStrength: 1.0,
  );
  static const SpectralLine nII6584 = SpectralLine(
    id: 'n2_6584',
    label: '[N II]',
    wavelengthNm: 658.4,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.55,
    requiresHighRes: true,
  );
  static const SpectralLine sII6724 = SpectralLine(
    id: 's2_6724',
    label: '[S II]',
    wavelengthNm: 672.4,
    kind: SpectralLineKind.emission,
    relativeStrength: 0.42,
    requiresHighRes: true,
  );

  // --- Methane (CH₄) bands of the giant planets ---
  //
  // Source: F. Joos and H. M. Schmid, "Limb polarization of Uranus and
  // Neptune. II. Spectropolarimetric observations", A&A (2007),
  // https://arxiv.org/abs/astro-ph/0612213, Table 1. The intervals chosen
  // there for the strong methane bands (in ångström) are M1 5368–5459, M2
  // 5732–5788, M3 6180–6200, M4 6627–6699 and M5 7174–7358; each entry below
  // is the middle and width of one interval. Jupiter and Saturn show the same
  // molecule's bands near 619 and 727 nm more weakly and 890 nm (outside this
  // chart) strongly: NASA/JPL PIA02865,
  // https://www.jpl.nasa.gov/images/pia02865-jupiter-clouds-in-depth/.
  // [relativeStrength] only sets how deep the chart draws a band; it follows
  // the order of the band albedos in Table 1 and is not a measured depth.
  static const SpectralLine ch4Ice541 = SpectralLine(
    id: 'ch4_541',
    label: 'CH₄',
    wavelengthNm: 541.4,
    widthNm: 9.1,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.45,
  );
  static const SpectralLine ch4Ice576 = SpectralLine(
    id: 'ch4_576',
    label: 'CH₄',
    wavelengthNm: 576.0,
    widthNm: 5.6,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.45,
  );
  static const SpectralLine ch4Ice619 = SpectralLine(
    id: 'ch4_619',
    label: 'CH₄',
    wavelengthNm: 619.0,
    widthNm: 2.0,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.85,
  );
  static const SpectralLine ch4Ice666 = SpectralLine(
    id: 'ch4_666',
    label: 'CH₄',
    wavelengthNm: 666.3,
    widthNm: 7.2,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.75,
  );
  static const SpectralLine ch4Ice727 = SpectralLine(
    id: 'ch4_727',
    label: 'CH₄',
    wavelengthNm: 726.6,
    widthNm: 18.4,
    kind: SpectralLineKind.absorption,
    relativeStrength: 1.0,
  );
  static const SpectralLine ch4Gas619 = SpectralLine(
    id: 'ch4_619_gas',
    label: 'CH₄',
    wavelengthNm: 619.0,
    widthNm: 2.0,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.45,
  );
  static const SpectralLine ch4Gas727 = SpectralLine(
    id: 'ch4_727_gas',
    label: 'CH₄',
    wavelengthNm: 726.6,
    widthNm: 18.4,
    kind: SpectralLineKind.absorption,
    relativeStrength: 0.80,
  );

  /// Moonlight: the Sun's main absorption lines (a G-type spectrum).
  static const List<SpectralLine> moonlightLines = <SpectralLine>[
    caIIK,
    caIIH,
    gBandCH,
    hBetaAbs,
    mgB,
    feI527,
    naD,
    hAlphaAbs,
  ];

  /// Jupiter and Saturn: solar lines plus methane.
  static const List<SpectralLine> gasGiantLines = <SpectralLine>[
    caIIK,
    caIIH,
    gBandCH,
    hBetaAbs,
    mgB,
    naD,
    ch4Gas619,
    hAlphaAbs,
    ch4Gas727,
  ];

  /// Uranus and Neptune: deep methane bands on the solar spectrum.
  static const List<SpectralLine> iceGiantLines = <SpectralLine>[
    gBandCH,
    hBetaAbs,
    mgB,
    ch4Ice541,
    ch4Ice576,
    naD,
    ch4Ice619,
    ch4Ice666,
    ch4Ice727,
  ];

  /// Key lines for a standard OBAFGKM spectral class.
  static List<SpectralLine> forClass(SpectralClass cls) => switch (cls) {
    SpectralClass.o => const <SpectralLine>[
      hGammaAbs,
      heI447Abs,
      heII454Abs,
      heII469Abs,
      hBetaAbs,
      heI588Abs,
      hAlphaAbs,
    ],
    SpectralClass.b => const <SpectralLine>[
      hDeltaAbs,
      hGammaAbs,
      heI447Abs,
      hBetaAbs,
      heI588Abs,
      hAlphaAbs,
    ],
    SpectralClass.a => const <SpectralLine>[
      hDeltaAbs,
      hGammaAbs,
      hBetaAbs,
      hAlphaAbs,
    ],
    SpectralClass.f => const <SpectralLine>[
      caIIK,
      caIIH,
      hDeltaAbs,
      gBandCH,
      hGammaAbs,
      hBetaAbs,
      mgB,
      naD,
      hAlphaAbs,
    ],
    SpectralClass.g => const <SpectralLine>[
      caIIK,
      caIIH,
      gBandCH,
      hBetaAbs,
      mgB,
      feI527,
      naD,
      hAlphaAbs,
    ],
    SpectralClass.k => const <SpectralLine>[
      caIIK,
      caIIH,
      caI423,
      gBandCH,
      mgB,
      feI527,
      naD,
    ],
    SpectralClass.m => const <SpectralLine>[
      caI423,
      tio495,
      tio545,
      naD,
      tio616,
      tio705,
    ],
  };

  /// Key lines for a Be emission-line star.
  static const List<SpectralLine> beStarLines = <SpectralLine>[
    hGammaAbs,
    heI447Abs,
    hBetaEm,
    heI588Em,
    hAlphaEm,
  ];

  /// Key lines for P Cygni (luminous blue variable with P Cygni wind profiles).
  static const List<SpectralLine> pCygniLines = <SpectralLine>[
    heI447Abs,
    hBetaPCygni,
    heI588Em,
    hAlphaPCygni,
    heI668Em,
  ];

  /// Key lines for a carbon star (C₂ Swan bands + Na D + CN).
  static const List<SpectralLine> carbonStarLines = <SpectralLine>[
    c2Swan474,
    c2Swan517,
    c2Swan564,
    naD,
    cn692,
  ];

  /// Key lines for a carbon-sequence Wolf-Rayet (WC) star.
  static const List<SpectralLine> wolfRayetWcLines = <SpectralLine>[
    cIII465Em,
    cIII569Em,
    cIV581Em,
    cIII674Em,
  ];

  /// Key lines for a nitrogen-sequence Wolf-Rayet (WN) star.
  static const List<SpectralLine> wolfRayetWnLines = <SpectralLine>[
    nIII464Em,
    heII469Em,
    heII541Em,
    heI588Em,
    heII656Em,
  ];

  /// Key lines for a planetary nebula ([O III] 500.7/495.9 nm dominant).
  static const List<SpectralLine> planetaryNebulaLines = <SpectralLine>[
    hGammaEm,
    hBetaEm,
    oIII4959,
    oIII5007,
    hAlphaEm,
    nII6584,
  ];

  /// Key lines for an H II emission nebula (Hα + [O III] + Hβ).
  static const List<SpectralLine> hiiRegionLines = <SpectralLine>[
    hGammaEm,
    hBetaEm,
    oIII4959,
    oIII5007,
    hAlphaEm,
    nII6584,
    sII6724,
  ];

  /// Returns a [SpectralReferenceProfile] suitable for plotting a target's
  /// reference spectrum in the visible range.
  static SpectralReferenceProfile referenceProfile({
    required SpectralTargetCategory category,
    SpectralClass? spectralClass,
    String? spectralType,
    List<SpectralLine>? customLines,
  }) {
    if (category.isEmissionNebula) {
      return SpectralReferenceProfile(
        effectiveTempK: 0,
        hasContinuum: false,
        lines:
            customLines ??
            (category == SpectralTargetCategory.planetaryNebula
                ? planetaryNebulaLines
                : hiiRegionLines),
      );
    }
    final int tempK = switch (category) {
      SpectralTargetCategory.obafgkmTour =>
        (spectralClass ?? SpectralClass.a).typicalTempK,
      SpectralTargetCategory.beStar => 20000,
      SpectralTargetCategory.carbonStar => 2900,
      SpectralTargetCategory.wolfRayet => 40000,
      SpectralTargetCategory.mTypeStar => SpectralClass.m.typicalTempK,
      SpectralTargetCategory.planetaryNebula ||
      SpectralTargetCategory.hiiRegion => 0,
      // Reflected sunlight.
      SpectralTargetCategory.planet ||
      SpectralTargetCategory.moonlight => SpectralClass.g.typicalTempK,
    };
    final List<SpectralLine> lines =
        customLines ??
        switch (category) {
          SpectralTargetCategory.obafgkmTour => forClass(
            spectralClass ?? SpectralClass.a,
          ),
          SpectralTargetCategory.beStar => beStarLines,
          SpectralTargetCategory.carbonStar => carbonStarLines,
          SpectralTargetCategory.wolfRayet =>
            (spectralType != null &&
                    spectralType.toUpperCase().startsWith('WN'))
                ? wolfRayetWnLines
                : wolfRayetWcLines,
          SpectralTargetCategory.mTypeStar => forClass(SpectralClass.m),
          SpectralTargetCategory.planetaryNebula => planetaryNebulaLines,
          SpectralTargetCategory.hiiRegion => hiiRegionLines,
          SpectralTargetCategory.planet => gasGiantLines,
          SpectralTargetCategory.moonlight => moonlightLines,
        };
    return SpectralReferenceProfile(
      effectiveTempK: tempK,
      hasContinuum: true,
      lines: lines,
    );
  }
}

/// Parses Morgan–Keenan spectral type strings as formatted in the HYG catalog.
abstract final class SpectralTypeParser {
  static final RegExp _a0vPattern = RegExp(
    r'^A0(?:\.0)?\s*V(?![I])(?:\b|n|nn|s|var|:|\s|$)',
  );

  /// Extracts the primary [SpectralClass] (`O`..`M`) from a HYG `sp` string,
  /// or `null` for non-OBAFGKM stars (Wolf-Rayet `W*`, Carbon `C*`, white
  /// dwarfs `D*`, subdwarfs `sd*`, S-stars, or empty/unknown strings).
  static SpectralClass? primaryClass(String? sp) {
    if (sp == null) {
      return null;
    }
    final String s = sp.trim();
    if (s.isEmpty) {
      return null;
    }
    // Reject prefixes like `sdB`, `DA2`, `WC8`, `C5II`, `S4`, `R`, `N`.
    final String first = s[0];
    return switch (first) {
      'O' => SpectralClass.o,
      'B' => SpectralClass.b,
      'A' => SpectralClass.a,
      'F' => SpectralClass.f,
      'G' => SpectralClass.g,
      'K' => SpectralClass.k,
      'M' => SpectralClass.m,
      _ => null,
    };
  }

  /// Extracts the numeric subtype (`0.0`..`9.5`) immediately following the
  /// primary spectral letter, or `null` when absent (e.g. `"O..."`).
  static double? subtype(String? sp) {
    if (primaryClass(sp) == null) {
      return null;
    }
    final String rest = sp!.trim().substring(1);
    final RegExpMatch? m = RegExp(r'^([0-9](?:\.[0-9])?)').firstMatch(rest);
    if (m == null) {
      return null;
    }
    return double.tryParse(m.group(1)!);
  }

  /// True when [sp] denotes a clean A0V main-sequence calibration standard
  /// (suitable for flux / instrument-response calibration).
  ///
  /// Accepts standard A0V notations such as `A0V`, `A0Vn`, `A0Vvar`, `A0V SB`,
  /// `A0V:`, while rejecting giants/subgiants (`A0IV`, `A0III`), chemically
  /// peculiar or metallic-line stars (`A0p`, `A0m`, `A0Vp`), emission stars
  /// (`A0Ve`), and composite spectra (`A0V + ...`).
  static bool isA0VStandard(String? sp) {
    if (sp == null) {
      return false;
    }
    final String s = sp.trim();
    if (!_a0vPattern.hasMatch(s)) {
      return false;
    }
    if (s.contains('+')) {
      return false;
    }
    // Check suffix after `A0V` (ignoring `var` / `SB` / `n` / `s` / `:`).
    final int vIndex = s.indexOf('V');
    final String suffix = s.substring(vIndex + 1).toLowerCase();
    // Reject peculiar (`p`), metallic (`m`), emission (`e`), shell (`sh`),
    // composite (`comp`).
    if (suffix.contains('p') ||
        suffix.contains('m') ||
        suffix.contains('e') ||
        suffix.contains('sh') ||
        suffix.contains('comp')) {
      return false;
    }
    return true;
  }

  /// True when [sp] indicates a peculiar, emission, composite, or uncertain
  /// spectrum that is less ideal as a textbook OBAFGKM tour representative
  /// (used as a tie-breaker preference, not a hard exclusion).
  static bool isPeculiarOrComposite(String? sp) {
    if (sp == null || sp.trim().isEmpty) {
      return true;
    }
    final String s = sp.trim();
    if (s.contains('+') || s.contains('comp') || s.contains('...')) {
      return true;
    }
    final String lower = s.toLowerCase();
    // Look after the spectral letter + subtype to avoid matching `O` or `M`.
    final String tail = lower.length > 2 ? lower.substring(2) : '';
    return tail.contains('e') || tail.contains('p') || tail.contains('m');
  }
}
