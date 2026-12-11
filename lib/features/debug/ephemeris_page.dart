import 'package:material_ui/material_ui.dart';

import '../../core/astro/night.dart';
import '../../core/astro/types.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'ephemeris_query.dart';
import 'ephemeris_report.dart';

/// Debug page: Sun, Moon and planet data for a typed-in time and place, so
/// reviewers can compare the engine with Stellarium or JPL Horizons.
class EphemerisPage extends StatefulWidget {
  const EphemerisPage({super.key, this.initialTime, this.initialUtcOffset});

  /// Moment to show first. Defaults to now; tests pin it.
  final DateTime? initialTime;

  /// Offset of the initial local time. Defaults to the device offset.
  final Duration? initialUtcOffset;

  @override
  State<EphemerisPage> createState() => _EphemerisPageState();
}

/// A reference site used by the engine's comparison tests.
typedef _Site = ({
  String Function(AppLocalizations) name,
  String lat,
  String lon,
  String elev,
  String offset,
});

final List<_Site> _sites = <_Site>[
  (
    name: (AppLocalizations l) => l.placeTaipei,
    lat: '25.033',
    lon: '121.565',
    elev: '10',
    offset: '+8',
  ),
  (
    name: (AppLocalizations l) => l.placeSydney,
    lat: '-33.868',
    lon: '151.209',
    elev: '20',
    offset: '+11',
  ),
  (
    name: (AppLocalizations l) => l.placeTromso,
    lat: '69.649',
    lon: '18.956',
    elev: '10',
    offset: '+1',
  ),
];

class _EphemerisPageState extends State<EphemerisPage> {
  late final TextEditingController _date;
  late final TextEditingController _time;
  late final TextEditingController _offset;
  final TextEditingController _lat = TextEditingController();
  final TextEditingController _lon = TextEditingController();
  final TextEditingController _elev = TextEditingController();

  QueryField? _error;
  EphemerisReport? _report;
  Duration _shownOffset = Duration.zero;

  @override
  void initState() {
    super.initState();
    final DateTime now = (widget.initialTime ?? DateTime.now()).toUtc();
    final Duration offset =
        widget.initialUtcOffset ?? DateTime.now().timeZoneOffset;
    final DateTime local = now.add(offset);
    String two(int v) => v.toString().padLeft(2, '0');
    _date = TextEditingController(
      text: '${local.year}-${two(local.month)}-${two(local.day)}',
    );
    _time = TextEditingController(
      text: '${two(local.hour)}:${two(local.minute)}',
    );
    _offset = TextEditingController(
      text: SkyFormat.utcOffset(offset).substring(3),
    );
    _applySite(_sites.first, keepOffset: true);
    _compute();
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _date,
      _time,
      _offset,
      _lat,
      _lon,
      _elev,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _applySite(_Site site, {bool keepOffset = false}) {
    _lat.text = site.lat;
    _lon.text = site.lon;
    _elev.text = site.elev;
    if (!keepOffset) {
      _offset.text = site.offset;
    }
  }

  void _compute() {
    final ({EphemerisQuery? query, QueryField? error}) r = EphemerisQuery.parse(
      date: _date.text,
      time: _time.text,
      utcOffset: _offset.text,
      latitude: _lat.text,
      longitude: _lon.text,
      elevation: _elev.text,
    );
    final EphemerisQuery? q = r.query;
    setState(() {
      _error = r.error;
      if (q != null) {
        _report = EphemerisReport.compute(q.observer, q.utc, q.utcOffset);
        _shownOffset = q.utcOffset;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final EphemerisReport? report = _report;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.ephemerisTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: <Widget>[
          Text(
            l10n.ephemerisIntro,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          _form(context, l10n),
          if (report != null) ...<Widget>[
            const SizedBox(height: 24),
            _ReportView(report: report, utcOffset: _shownOffset),
          ],
        ],
      ),
    );
  }

  Widget _form(BuildContext context, AppLocalizations l10n) {
    Widget field(
      QueryField f,
      TextEditingController c,
      String label,
      double width,
    ) {
      return SizedBox(
        width: width,
        child: TextField(
          key: ValueKey<QueryField>(f),
          controller: c,
          style: StarNoteTheme.of(context).figures(),
          decoration: InputDecoration(
            labelText: label,
            errorText: _error == f ? l10n.ephemerisFieldInvalid : null,
            isDense: true,
          ),
          onSubmitted: (_) => _compute(),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 16,
          children: <Widget>[
            field(QueryField.date, _date, l10n.ephemerisFieldDate, 160),
            field(QueryField.time, _time, l10n.ephemerisFieldTime, 160),
            field(
              QueryField.utcOffset,
              _offset,
              l10n.ephemerisFieldUtcOffset,
              160,
            ),
            field(QueryField.latitude, _lat, l10n.ephemerisFieldLatitude, 160),
            field(
              QueryField.longitude,
              _lon,
              l10n.ephemerisFieldLongitude,
              160,
            ),
            field(
              QueryField.elevation,
              _elev,
              l10n.ephemerisFieldElevation,
              160,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: <Widget>[
            Text(
              l10n.ephemerisPresets,
              style: Theme.of(context).textTheme.labelMedium,
            ),
            for (final _Site s in _sites)
              TextButton(
                onPressed: () {
                  _applySite(s);
                  _compute();
                },
                child: Text(s.name(l10n)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton(onPressed: _compute, child: Text(l10n.ephemerisCompute)),
      ],
    );
  }
}

class _ReportView extends StatelessWidget {
  const _ReportView({required this.report, required this.utcOffset});

  final EphemerisReport report;
  final Duration utcOffset;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    final Observer o = report.observer;
    final DateTime local = report.time.add(utcOffset);
    String two(int v) => v.toString().padLeft(2, '0');

    final String stamp =
        '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)} '
        '${SkyFormat.utcOffset(utcOffset)}   '
        '${SkyFormat.signedDeg(o.latitudeDeg, digits: 3)} '
        '${SkyFormat.signedDeg(o.longitudeDeg, digits: 3)} '
        '${o.elevationM.round()} m';

    String clock(DateTime? t) => SkyFormat.dateClock(t, utcOffset);
    final NightWindow n = report.night;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(stamp, key: const ValueKey<String>('stamp'), style: sn.figures()),
        const SizedBox(height: 24),
        Text(l10n.ephemerisBodiesHeading, style: text.titleMedium),
        const SizedBox(height: 4),
        Text(l10n.ephemerisBodiesNote, style: text.bodySmall),
        const SizedBox(height: 8),
        _Table(
          columns: <_Col>[
            _Col(l10n.colBody, 96, numeric: false),
            _Col(l10n.colRa, 128),
            _Col(l10n.colDec, 120),
            _Col(l10n.colAzimuth, 72),
            _Col(l10n.colAltitude, 72),
            _Col(l10n.colDistance, 96),
            _Col(l10n.colMagnitude, 64),
            _Col(l10n.colIlluminated, 56),
            _Col(l10n.colRise, 112),
            _Col(l10n.colTransit, 112),
            _Col(l10n.colSet, 112),
          ],
          rows: <List<String>>[
            for (final EphemerisRow r in report.rows)
              <String>[
                bodyName(l10n, r.body),
                SkyFormat.ra(r.position.ofDate.raHours),
                SkyFormat.dec(r.position.ofDate.decDeg),
                SkyFormat.azimuth(r.position.horizontal.azimuthDeg),
                SkyFormat.signedDeg(r.position.horizontal.altitudeDeg),
                r.position.distanceAu.toStringAsFixed(6),
                SkyFormat.signed(r.magnitude),
                '${(r.illuminatedFraction * 100).round()}%',
                clock(r.nextRise),
                clock(r.nextTransit.time),
                clock(r.nextSet),
              ],
          ],
        ),
        const SizedBox(height: 32),
        Text(l10n.ephemerisNightHeading, style: text.titleMedium),
        const SizedBox(height: 8),
        _Table(
          columns: _labelValue,
          rows: <List<String>>[
            <String>[l10n.nightSunset, clock(n.sunset)],
            <String>[l10n.nightCivilDusk, clock(n.civilDusk)],
            <String>[l10n.nightNauticalDusk, clock(n.nauticalDusk)],
            <String>[l10n.nightAstronomicalDusk, clock(n.astronomicalDusk)],
            <String>[l10n.nightSolarMidnight, clock(n.solarMidnight)],
            <String>[l10n.nightAstronomicalDawn, clock(n.astronomicalDawn)],
            <String>[l10n.nightNauticalDawn, clock(n.nauticalDawn)],
            <String>[l10n.nightCivilDawn, clock(n.civilDawn)],
            <String>[l10n.nightSunrise, clock(n.sunrise)],
            <String>[
              l10n.nightSunLowest,
              SkyFormat.signedDeg(n.sunAltitudeAtMidnightDeg),
            ],
            <String>[l10n.nightDarkness, darknessName(l10n, n.darkness)],
          ],
          figuresFrom: 1,
        ),
        const SizedBox(height: 32),
        Text(l10n.ephemerisMoonHeading, style: text.titleMedium),
        const SizedBox(height: 8),
        _Table(
          columns: _labelValue,
          rows: <List<String>>[
            <String>[
              l10n.moonPhaseAngle,
              '${report.moon.phaseAngleDeg.toStringAsFixed(1)}°',
            ],
            <String>[
              l10n.moonIlluminated,
              '${(report.moon.illuminatedFraction * 100).toStringAsFixed(1)}%',
            ],
            <String>[
              l10n.moonNextQuarter,
              '${quarterName(l10n, report.nextQuarter.quarter)}  ${clock(report.nextQuarter.time)}',
            ],
          ],
          figuresFrom: 1,
        ),
      ],
    );
  }
}

/// Localised name of a solar-system body.
String bodyName(AppLocalizations l10n, Body body) => switch (body) {
  Body.sun => l10n.bodySun,
  Body.moon => l10n.bodyMoon,
  Body.mercury => l10n.bodyMercury,
  Body.venus => l10n.bodyVenus,
  Body.mars => l10n.bodyMars,
  Body.jupiter => l10n.bodyJupiter,
  Body.saturn => l10n.bodySaturn,
  Body.uranus => l10n.bodyUranus,
  Body.neptune => l10n.bodyNeptune,
  Body.pluto => l10n.bodyPluto,
};

/// Localised description of how dark a night gets.
String darknessName(AppLocalizations l10n, Darkness d) => switch (d) {
  Darkness.astronomical => l10n.darknessAstronomical,
  Darkness.nautical => l10n.darknessNautical,
  Darkness.civil => l10n.darknessCivil,
  Darkness.bright => l10n.darknessBright,
  Darkness.polarDay => l10n.darknessPolarDay,
};

/// Localised name of a principal lunar phase (0 new … 3 last quarter).
String quarterName(AppLocalizations l10n, int quarter) => switch (quarter) {
  0 => l10n.moonQuarterNew,
  1 => l10n.moonQuarterFirst,
  2 => l10n.moonQuarterFull,
  _ => l10n.moonQuarterLast,
};

/// Two-column label/value layout for the night and Moon tables.
const List<_Col> _labelValue = <_Col>[
  _Col('', 208, numeric: false),
  _Col('', 208, numeric: false),
];

class _Col {
  const _Col(this.label, this.width, {this.numeric = true});

  final String label;
  final double width;

  /// Numeric columns are right-aligned and set in figures.
  final bool numeric;
}

/// A plain ruled table in the star-catalogue style: hairlines between rows,
/// no cards, figures right-aligned. Scrolls sideways on narrow screens.
class _Table extends StatelessWidget {
  const _Table({required this.columns, required this.rows, this.figuresFrom});

  final List<_Col> columns;
  final List<List<String>> rows;

  /// When set, cells from this column on are set in figures even if the
  /// column is not numeric (label/value tables).
  final int? figuresFrom;

  static const double _rowHeight = 36;
  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final bool hasHeader = columns.any((_Col c) => c.label.isNotEmpty);

    Widget cell(_Col c, int index, String value, TextStyle? style) {
      return Container(
        width: c.width,
        height: _rowHeight,
        padding: EdgeInsets.only(right: index == columns.length - 1 ? 0 : _gap),
        alignment: c.numeric ? Alignment.centerRight : Alignment.centerLeft,
        child: Text(value, style: style, maxLines: 1, softWrap: false),
      );
    }

    // BorderSide's default width is the hairline (AppTheme.hairline).
    final Border rule = Border(bottom: BorderSide(color: p.rule));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (hasHeader)
            DecoratedBox(
              decoration: BoxDecoration(border: rule),
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < columns.length; i++)
                    cell(columns[i], i, columns[i].label, text.labelMedium),
                ],
              ),
            ),
          for (final List<String> r in rows)
            DecoratedBox(
              decoration: BoxDecoration(border: rule),
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < columns.length; i++)
                    cell(
                      columns[i],
                      i,
                      r[i],
                      columns[i].numeric ||
                              (figuresFrom != null && i >= figuresFrom!)
                          ? sn.figures()
                          : text.bodyMedium,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
