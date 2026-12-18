import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/journal/journal.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';

final ObservingSite journalSite = ObservingSite(
  id: 'hehuan',
  name: '合歡山昆陽',
  latitudeDeg: 24.122,
  longitudeDeg: 121.273,
  elevationM: 3070,
  timeZoneId: 'Asia/Taipei',
);

/// 21:30 Taipei on the night of 2026-12-14.
final DateTime journalNow = DateTime.utc(2026, 12, 14, 13, 30);

List<CatalogCandidate> journalCandidates() => <CatalogCandidate>[
  CatalogCandidate.fromBody(Body.jupiter),
  const CatalogCandidate(
    id: 'NGC1976',
    designation: 'M42',
    secondaryDesignation: 'NGC 1976',
    englishName: 'Orion Nebula',
    chineseName: '獵戶座大星雲',
    category: TargetCategory.nebula,
    dsoType: 'HII',
    constellation: 'Ori',
    raHours: 5.588,
    decDeg: -5.391,
    photometry: TargetPhotometry(
      magnitude: 4.0,
      majorArcmin: 85,
      minorArcmin: 60,
    ),
    messierNumber: 42,
  ),
  const CatalogCandidate(
    id: 'NGC0224',
    designation: 'M31',
    secondaryDesignation: 'NGC 224',
    englishName: 'Andromeda Galaxy',
    chineseName: '仙女座星系',
    category: TargetCategory.galaxy,
    dsoType: 'G',
    constellation: 'And',
    raHours: 0.712,
    decDeg: 41.269,
    photometry: TargetPhotometry(
      magnitude: 3.4,
      majorArcmin: 178,
      minorArcmin: 63,
    ),
    messierNumber: 31,
  ),
];

TonightPlan buildPlan() => TonightPlanner.build(
  site: journalSite,
  eveningDate: const LocalDate(2026, 12, 14),
  instrument: Instrument.telescope(apertureMm: 150),
  darkSky: SkyBrightness.fromBortle(3),
  candidates: journalCandidates(),
);

/// A complete entry without touching the ephemeris.
JournalEntry journalEntry({
  required String id,
  DateTime? at,
  String targetId = 'NGC1976',
  String designation = 'M42',
  String? englishName = 'Orion Nebula',
  String? chineseName = '獵戶座大星雲',
  int? seeing,
  int? transparency,
  double? sky = 21.4,
  String notes = '',
  List<JournalAttachment> attachments = const <JournalAttachment>[],
}) => JournalEntry(
  id: id,
  observedAtUtc: at ?? journalNow,
  target: JournalTarget(
    id: targetId,
    designation: designation,
    englishName: englishName,
    chineseName: chineseName,
    category: TargetCategory.nebula,
  ),
  site: JournalSiteSnapshot.fromSite(journalSite),
  equipment: JournalEquipmentSnapshot(
    name: '150 mm f/5',
    opticsKind: OpticsKind.telescope,
    apertureMm: 150,
  ),
  moon: JournalMoonSnapshot(
    phaseAngleDeg: 300,
    illuminatedFraction: 0.27,
    isWaxing: false,
    isUp: false,
    altitudeDeg: -20,
  ),
  weather: JournalWeatherSnapshot(cloudCoverPct: 10, relativeHumidityPct: 70),
  seeingRating: seeing,
  transparencyRating: transparency,
  skyMpsas: sky,
  notes: notes,
  attachments: attachments,
);
