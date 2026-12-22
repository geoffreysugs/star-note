// Every data source, online service and bundled library the app credits.
// Facts come from assets/data/ATTRIBUTION.md, assets/geo/ATTRIBUTION.md, the
// licence files next to the fonts and the engine, and the source files that
// use each one. test/features/settings/about_page_test.dart checks this list
// against the two ATTRIBUTION files.

import '../../l10n/generated/app_localizations.dart';

enum CreditGroup { data, online, software }

class Credit {
  const Credit({
    required this.group,
    required this.name,
    required this.note,
    this.licence,
    this.licenceUrl,
    this.urls = const <String>[],
  });

  final CreditGroup group;

  /// Proper name of the source; not translated.
  final String name;

  /// What the app uses it for, plus any wording the source asks for.
  final String Function(AppLocalizations l10n) note;

  /// Short licence name, or null when the project has none on record.
  final String? licence;
  final String? licenceUrl;
  final List<String> urls;
}

const String _ccBySa = 'https://creativecommons.org/licenses/by-sa/4.0/';
const String _ofl = 'https://scripts.sil.org/OFL';

final List<Credit> kCredits = <Credit>[
  Credit(
    group: CreditGroup.data,
    name: 'OpenNGC (Mattia Verga), v20260501',
    note: (AppLocalizations l) => l.creditOpenNgc,
    licence: 'CC BY-SA 4.0',
    licenceUrl: _ccBySa,
    urls: const <String>['https://github.com/mattiaverga/OpenNGC'],
  ),
  Credit(
    group: CreditGroup.data,
    name: 'HYG Database (David Nash, astronexus), v4.1',
    note: (AppLocalizations l) => l.creditHyg,
    licence: 'CC BY-SA 4.0',
    licenceUrl: _ccBySa,
    urls: const <String>['https://github.com/astronexus/HYG-Database'],
  ),
  Credit(
    group: CreditGroup.data,
    name: 'Stellarium v26.3, skycultures/chinese',
    note: (AppLocalizations l) => l.creditStellarium,
    licence: 'CC BY-SA 4.0',
    licenceUrl: _ccBySa,
    urls: const <String>['https://github.com/Stellarium/stellarium'],
  ),
  Credit(
    group: CreditGroup.data,
    name: 'Bright Star Catalogue, 5th Revised Ed. (Hoffleit & Warren 1991)',
    note: (AppLocalizations l) => l.creditBsc,
  ),
  Credit(
    group: CreditGroup.data,
    name: 'Washington Double Star Catalog (Mason, B. D. et al.)',
    note: (AppLocalizations l) => l.creditWds,
    urls: const <String>[
      'https://vizier.cfa.harvard.edu/viz-bin/VizieR?-source=B/wds/wds',
    ],
  ),
  Credit(
    group: CreditGroup.data,
    name: 'AAVSO International Variable Star Index, VSX (Watson, C. L. et al.)',
    note: (AppLocalizations l) => l.creditVsx,
    urls: const <String>[
      'https://vizier.cfa.harvard.edu/viz-bin/VizieR?-source=B/vsx/vsx',
    ],
  ),
  Credit(
    group: CreditGroup.data,
    name: 'VizieR, CDS, Strasbourg',
    note: (AppLocalizations l) => l.creditVizier,
  ),
  Credit(
    group: CreditGroup.data,
    name:
        'Falchi et al. (2016), World Atlas of Artificial Night Sky Brightness',
    note: (AppLocalizations l) => l.creditSkyGlow,
    licence: 'CC BY-NC 4.0',
    licenceUrl: 'https://creativecommons.org/licenses/by-nc/4.0/',
    urls: const <String>[
      'https://doi.org/10.5880/GFZ.1.4.2016.001',
      'https://doi.org/10.1126/sciadv.1600377',
    ],
  ),
  Credit(
    group: CreditGroup.data,
    name: 'timezone-boundary-builder, 2026f',
    note: (AppLocalizations l) => l.creditTimeZoneBoundaries,
    licence: 'ODbL 1.0',
    licenceUrl: 'https://opendatacommons.org/licenses/odbl/1-0/',
    urls: const <String>[
      'https://github.com/evansiroky/timezone-boundary-builder',
      'https://www.openstreetmap.org/copyright',
    ],
  ),
  Credit(
    group: CreditGroup.data,
    name: 'IANA time zone database',
    note: (AppLocalizations l) => l.creditIana,
    licence: 'Public domain',
  ),
  Credit(
    group: CreditGroup.data,
    name: 'IMO Working List of Meteor Showers',
    note: (AppLocalizations l) => l.creditImo,
  ),
  Credit(
    group: CreditGroup.data,
    name: 'Herschel 400 (Saguaro Astronomy Club; Astronomical League)',
    note: (AppLocalizations l) => l.creditHerschel,
  ),
  Credit(
    group: CreditGroup.data,
    name: 'Wikimedia Commons (NASA, ESA/Hubble, ESO, NOIRLab and others)',
    note: (AppLocalizations l) => l.creditTargetPhotos,
    licence: 'Public domain, CC0, CC BY, CC BY-SA',
    licenceUrl: _ccBySa,
    urls: const <String>['https://commons.wikimedia.org/'],
  ),
  Credit(
    group: CreditGroup.online,
    name: 'OpenStreetMap',
    note: (AppLocalizations l) => l.creditOsm,
    licence: 'ODbL',
    licenceUrl: 'https://www.openstreetmap.org/copyright',
    urls: const <String>[
      'https://operations.osmfoundation.org/policies/tiles/',
    ],
  ),
  Credit(
    group: CreditGroup.online,
    name: 'Nominatim',
    note: (AppLocalizations l) => l.creditNominatim,
    licence: 'ODbL',
    licenceUrl: 'https://www.openstreetmap.org/copyright',
    urls: const <String>[
      'https://operations.osmfoundation.org/policies/nominatim/',
    ],
  ),
  Credit(
    group: CreditGroup.online,
    name: 'Open-Meteo',
    note: (AppLocalizations l) => l.creditOpenMeteo,
    licence: 'CC BY 4.0',
    licenceUrl: 'https://creativecommons.org/licenses/by/4.0/',
    urls: const <String>[
      'https://open-meteo.com/',
      'https://api.open-meteo.com/v1/forecast',
    ],
  ),
  Credit(
    group: CreditGroup.online,
    name: 'NOAA SWPC',
    note: (AppLocalizations l) => l.creditNoaa,
    urls: const <String>['https://www.swpc.noaa.gov/'],
  ),
  Credit(
    group: CreditGroup.online,
    name: 'NASA SDO',
    note: (AppLocalizations l) => l.creditSdo,
    urls: const <String>['https://sdo.gsfc.nasa.gov/'],
  ),
  Credit(
    group: CreditGroup.online,
    name: 'NSO GONG',
    note: (AppLocalizations l) => l.creditGong,
    urls: const <String>['https://gong2.nso.edu/'],
  ),
  Credit(
    group: CreditGroup.online,
    name: 'CelesTrak',
    note: (AppLocalizations l) => l.creditCelesTrak,
    urls: const <String>['https://celestrak.org/'],
  ),
  Credit(
    group: CreditGroup.online,
    name: 'Minor Planet Center (MPC)',
    note: (AppLocalizations l) => l.creditMpc,
    urls: const <String>['https://www.minorplanetcenter.net/'],
  ),
  Credit(
    group: CreditGroup.online,
    name: 'Anthropic Claude API',
    note: (AppLocalizations l) => l.creditClaude,
    urls: const <String>['https://www.anthropic.com/'],
  ),
  Credit(
    group: CreditGroup.software,
    name: 'Astronomy Engine (Don Cross)',
    note: (AppLocalizations l) => l.creditAstronomyEngine,
    licence: 'MIT',
    urls: const <String>['https://github.com/cosinekitty/astronomy'],
  ),
  Credit(
    group: CreditGroup.software,
    name: 'SGP4 (Vallado et al., Revisiting Spacetrack Report #3, 2006)',
    note: (AppLocalizations l) => l.creditSgp4,
  ),
  Credit(
    group: CreditGroup.software,
    name: 'Fraunces',
    note: (AppLocalizations l) => l.creditFontFraunces,
    licence: 'SIL OFL 1.1',
    licenceUrl: _ofl,
    urls: const <String>['https://github.com/undercasetype/Fraunces'],
  ),
  Credit(
    group: CreditGroup.software,
    name: 'IBM Plex Sans, IBM Plex Mono (IBM Corp.)',
    note: (AppLocalizations l) => l.creditFontPlex,
    licence: 'SIL OFL 1.1',
    licenceUrl: _ofl,
  ),
  Credit(
    group: CreditGroup.software,
    name: 'Noto Serif TC (Google)',
    note: (AppLocalizations l) => l.creditFontNotoSerif,
    licence: 'SIL OFL 1.1',
    licenceUrl: _ofl,
  ),
];
