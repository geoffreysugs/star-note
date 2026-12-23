import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/geo/coordinate_input.dart';
import '../../core/geo/device_location.dart';
import '../../core/geo/horizon_profile.dart';
import '../../core/geo/map_tiles.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/place_search.dart';
import '../../core/geo/time_zone_grid.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/sky/sky_brightness.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'horizon_editor_page.dart';
import 'horizon_scanner_page.dart';
import 'map_picker_page.dart';
import 'place_search_page.dart';
import 'site_controller.dart';

/// Fields of the editor, for error placement and test keys.
enum SiteField { name, latitude, longitude, elevation, timeZone }

/// Adds a location, or edits / deletes [site].
class SiteEditorPage extends StatefulWidget {
  const SiteEditorPage({super.key, this.site, this.now});

  final ObservingSite? site;

  /// Instant used for the UTC offset shown; defaults to the current time.
  final DateTime? now;

  @override
  State<SiteEditorPage> createState() => _SiteEditorPageState();
}

class _SiteEditorPageState extends State<SiteEditorPage> {
  late final TextEditingController _name;
  late final TextEditingController _lat;
  late final TextEditingController _lon;
  late final TextEditingController _elev;
  late final TextEditingController _zone;
  late final ScrollController _scroll;
  late bool _manual;
  HorizonProfile? _horizon;

  /// Atlas (automatic), a Bortle class or a meter reading.
  late SkyBrightnessSource _skySource;
  late int _bortle;
  late final TextEditingController _sqm;

  TimeZoneGrid? _grid;
  bool _gridRequested = false;

  /// Errors are only shown after the first save attempt, then kept live.
  bool _showErrors = false;
  bool _saving = false;
  bool _locating = false;
  DeviceLocationFailureKind? _gpsFailure;

  @override
  void initState() {
    super.initState();
    final ObservingSite? s = widget.site;
    _name = TextEditingController(text: s?.name ?? '');
    _lat = TextEditingController(
      text: s == null ? '' : CoordinateInput.plain(s.latitudeDeg),
    );
    _lon = TextEditingController(
      text: s == null ? '' : CoordinateInput.plain(s.longitudeDeg),
    );
    _elev = TextEditingController(
      text: s == null ? '' : s.elevationM.round().toString(),
    );
    _zone = TextEditingController(text: s?.timeZoneId ?? '');
    _scroll = ScrollController();
    _manual = s?.timeZoneManual ?? false;
    _horizon = s?.horizon;
    final SkyBrightness? sky = s?.skyOverride;
    _skySource = sky?.source ?? SkyBrightnessSource.atlas;
    _bortle = sky?.bortle ?? 4;
    _sqm = TextEditingController(
      text: sky?.source == SkyBrightnessSource.userSqm ? '${sky!.mpsas}' : '',
    );
    _opened = _form;
  }

  /// Everything the user can change, to notice unsaved input.
  Object get _form => (
    _name.text,
    _lat.text,
    _lon.text,
    _elev.text,
    _manual ? _zone.text : null,
    _horizon,
    _skySource,
    _skySource == SkyBrightnessSource.userBortle ? _bortle : null,
    _sqm.text,
  );

  late final Object _opened;

  Future<void> _leave() async {
    if (_saving) {
      return;
    }
    if (_form != _opened) {
      final AppLocalizations l10n = AppLocalizations.of(context);
      final bool? discard = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) => AlertDialog(
          title: Text(l10n.journalDiscardTitle),
          content: Text(l10n.siteDiscardBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.journalKeepEditing),
            ),
            TextButton(
              key: const ValueKey<String>('site-discard'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.journalDiscard),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) {
        return;
      }
    }
    Navigator.of(context).pop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_gridRequested) {
      _gridRequested = true;
      unawaited(
        LocationScope.of(context).timeZones.grid.then((TimeZoneGrid g) {
          if (mounted) {
            setState(() => _grid = g);
          }
        }),
      );
    }
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _name,
      _lat,
      _lon,
      _elev,
      _zone,
      _sqm,
    ]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  double? get _sqmValue {
    final double? v = double.tryParse(_sqm.text.trim().replaceAll(',', '.'));
    return v != null && v > 10 && v < 23 ? v : null;
  }

  double? get _latValue => CoordinateInput.latitude(_lat.text);
  double? get _lonValue => CoordinateInput.longitude(_lon.text);

  /// Zone found from the coordinates, or null until both are readable and
  /// the grid is loaded.
  String? get _autoZone {
    final TimeZoneGrid? g = _grid;
    final double? lat = _latValue;
    final double? lon = _lonValue;
    if (g == null || lat == null || lon == null) {
      return null;
    }
    return g.zoneAt(latitudeDeg: lat, longitudeDeg: lon);
  }

  String? get _zoneValue => _manual ? _zone.text.trim() : _autoZone;

  /// Every invalid field with its message; empty when the form can be saved.
  Map<SiteField, String> _errors(AppLocalizations l10n) {
    final Map<SiteField, String> e = <SiteField, String>{};
    final String name = _name.text.trim();
    if (name.isEmpty) {
      e[SiteField.name] = l10n.siteErrorName;
    } else if (name.length > ObservingSite.maxNameLength) {
      e[SiteField.name] = l10n.siteErrorNameLong(ObservingSite.maxNameLength);
    }
    if (_latValue == null) {
      e[SiteField.latitude] = l10n.siteErrorLatitude;
    }
    if (_lonValue == null) {
      e[SiteField.longitude] = l10n.siteErrorLongitude;
    }
    final double? elev = CoordinateInput.elevation(_elev.text);
    if (elev == null ||
        elev < ObservingSite.minElevationM ||
        elev > ObservingSite.maxElevationM) {
      e[SiteField.elevation] = l10n.siteErrorElevation;
    }
    if (_manual && !TimeZoneRules.isKnown(_zone.text.trim())) {
      e[SiteField.timeZone] = l10n.siteErrorTimeZone;
    }
    return e;
  }

  /// Fills the coordinates (and an empty name) from a place found by name.
  /// Elevation is not part of the answer, so the user is reminded of it.
  Future<void> _findPlace() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final PlaceResult? r = await Navigator.of(context).push<PlaceResult>(
      MaterialPageRoute<PlaceResult>(
        builder: (BuildContext _) =>
            PlaceSearchPage(initialQuery: _name.text.trim()),
      ),
    );
    if (r == null || !mounted) {
      return;
    }
    setState(() {
      _gpsFailure = null;
      _lat.text = CoordinateInput.plain(r.latitudeDeg);
      _lon.text = CoordinateInput.plain(r.longitudeDeg);
      if (_name.text.trim().isEmpty) {
        final String n = r.shortName;
        _name.text = n.length > ObservingSite.maxNameLength
            ? n.substring(0, ObservingSite.maxNameLength)
            : n;
      }
    });
    messenger.showSnackBar(SnackBar(content: Text(l10n.placeFilled)));
  }

  /// Opens the map picker seeded with any valid coordinates already typed.
  Future<void> _pickOnMap() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final PickedCoordinates? picked = await Navigator.of(context)
        .push<PickedCoordinates>(
          MaterialPageRoute<PickedCoordinates>(
            builder: (BuildContext _) => MapPickerPage(
              initialLatitudeDeg: _latValue,
              initialLongitudeDeg: _lonValue,
            ),
          ),
        );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _gpsFailure = null;
      _lat.text = CoordinateInput.plain(picked.latitudeDeg);
      _lon.text = CoordinateInput.plain(picked.longitudeDeg);
    });
    messenger.showSnackBar(SnackBar(content: Text(l10n.mapPicked)));
  }

  /// Opens the interactive panoramic horizon obstruction editor.
  Future<void> _editHorizon() async {
    final HorizonProfile? edited = await Navigator.of(context)
        .push<HorizonProfile>(
          MaterialPageRoute<HorizonProfile>(
            builder: (BuildContext _) => HorizonEditorPage(
              initialProfile: _horizon,
              siteName: _name.text.trim(),
              latitudeDeg: _latValue,
              longitudeDeg: _lonValue,
              elevationM: CoordinateInput.elevation(_elev.text) ?? 0.0,
            ),
          ),
        );
    if (edited == null || !mounted) {
      return;
    }
    setState(() {
      _horizon = edited.hasObstructions ? edited : null;
    });
  }

  /// Opens the guided 360° phone horizon scanner.
  Future<void> _scanHorizon() async {
    final HorizonProfile? scanned = await Navigator.of(context)
        .push<HorizonProfile>(
          MaterialPageRoute<HorizonProfile>(
            builder: (BuildContext _) => HorizonScannerPage(
              initialProfile: _horizon,
              siteName: _name.text.trim(),
              latitudeDeg: _latValue,
              longitudeDeg: _lonValue,
              elevationM: CoordinateInput.elevation(_elev.text) ?? 0.0,
            ),
          ),
        );
    if (scanned == null || !mounted) {
      return;
    }
    setState(() {
      _horizon = scanned.hasObstructions ? scanned : null;
    });
  }

  /// Reads one on-demand GPS fix after explaining why location is needed.
  Future<void> _useCurrentLocation() async {
    if (_locating) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final DeviceLocationService gps = LocationScope.of(context).deviceLocation;
    if (!gps.isSupported) {
      return;
    }

    setState(() => _gpsFailure = null);
    final LocationPermissionState status = await gps.checkPermission();
    if (!mounted) {
      return;
    }

    if (status == LocationPermissionState.permanentlyDenied) {
      setState(
        () =>
            _gpsFailure = DeviceLocationFailureKind.permissionPermanentlyDenied,
      );
      return;
    }

    if (status != LocationPermissionState.granted) {
      final bool? proceed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          title: Text(l10n.gpsRationaleTitle),
          content: Text(l10n.gpsRationaleBody),
          actions: <Widget>[
            TextButton(
              key: const ValueKey<String>('gpsRationaleCancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.dialogCancel),
            ),
            FilledButton(
              key: const ValueKey<String>('gpsRationaleContinue'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.gpsRationaleContinue),
            ),
          ],
        ),
      );
      if (!mounted || proceed != true) {
        return;
      }
      final LocationPermissionState requested = await gps.requestPermission();
      if (!mounted) {
        return;
      }
      if (requested == LocationPermissionState.permanentlyDenied) {
        setState(
          () => _gpsFailure =
              DeviceLocationFailureKind.permissionPermanentlyDenied,
        );
        return;
      }
      if (requested != LocationPermissionState.granted) {
        setState(
          () => _gpsFailure = DeviceLocationFailureKind.permissionDenied,
        );
        return;
      }
    }

    setState(() {
      _locating = true;
      _gpsFailure = null;
    });
    final DeviceLocationResult result = await gps.currentPosition();
    if (!mounted) {
      return;
    }
    final DevicePosition? pos = result.position;
    if (pos == null) {
      setState(() {
        _locating = false;
        _gpsFailure = result.failure ?? DeviceLocationFailureKind.unavailable;
      });
      return;
    }
    setState(() {
      _locating = false;
      _gpsFailure = null;
      _lat.text = CoordinateInput.plain(pos.latitudeDeg);
      _lon.text = CoordinateInput.plain(pos.longitudeDeg);
      _elev.text = pos.elevationM != null
          ? pos.elevationM!.round().toString()
          : '';
    });
    final String message = switch ((pos.approximate, pos.elevationM != null)) {
      (true, true) => l10n.gpsFilledApproximate,
      (true, false) => l10n.gpsFilledApproximateNoElevation,
      (false, true) => l10n.gpsFilled,
      (false, false) => l10n.gpsFilledNoElevation,
    };
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  String _gpsFailureMessage(
    AppLocalizations l10n,
    DeviceLocationFailureKind kind,
  ) => switch (kind) {
    DeviceLocationFailureKind.permissionDenied => l10n.gpsPermissionDenied,
    DeviceLocationFailureKind.permissionPermanentlyDenied =>
      l10n.gpsPermissionPermanentlyDenied,
    DeviceLocationFailureKind.serviceDisabled => l10n.gpsServiceDisabled,
    DeviceLocationFailureKind.timeout => l10n.gpsTimeout,
    DeviceLocationFailureKind.unavailable ||
    DeviceLocationFailureKind.unsupported => l10n.gpsUnavailable,
  };

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SiteController sites = LocationScope.of(context).sites;
    final NavigatorState nav = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _showErrors = true);
    final Map<SiteField, String> errors = _errors(l10n);
    if (_skySource == SkyBrightnessSource.userSqm && _sqmValue == null) {
      return;
    }
    if (errors.isNotEmpty) {
      if (_scroll.hasClients &&
          errors.keys.any((SiteField f) => f != SiteField.timeZone)) {
        _scroll.jumpTo(0);
      }
      return;
    }
    setState(() => _saving = true);
    if (!_manual && _grid == null) {
      final TimeZoneGrid g = await LocationScope.of(context).timeZones.grid;
      if (!mounted) {
        return;
      }
      _grid = g;
    }
    final ObservingSite site = ObservingSite(
      id: widget.site?.id ?? sites.newId(),
      name: _name.text.trim(),
      latitudeDeg: _latValue!,
      longitudeDeg: _lonValue!,
      elevationM: CoordinateInput.elevation(_elev.text)!,
      timeZoneId: _zoneValue!,
      timeZoneManual: _manual,
      horizon: _horizon,
      skyOverride: switch (_skySource) {
        SkyBrightnessSource.atlas => null,
        SkyBrightnessSource.userBortle => SkyBrightness.fromBortle(_bortle),
        SkyBrightnessSource.userSqm => SkyBrightness.fromSqm(_sqmValue!),
      },
    );
    try {
      await sites.put(site);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.locationsSaveFailed)));
      if (mounted) {
        setState(() => _saving = false);
      }
      return;
    }
    nav.pop();
  }

  Future<void> _delete() async {
    final ObservingSite site = widget.site!;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SiteController sites = LocationScope.of(context).sites;
    final NavigatorState nav = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.siteDeleteConfirm(site.name)),
        content: Text(l10n.siteDeleteBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.dialogCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.siteDeleteAction),
          ),
        ],
      ),
    );
    if (ok != true) {
      return;
    }
    try {
      await sites.remove(site.id);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.locationsSaveFailed)));
      return;
    }
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Map<SiteField, String> errors = _showErrors
        ? _errors(l10n)
        : const <SiteField, String>{};

    Widget field(
      SiteField f,
      TextEditingController c,
      String label, {
      String? hint,
      bool figures = true,
      TextInputType? keyboard,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextField(
          key: ValueKey<SiteField>(f),
          controller: c,
          style: figures ? sn.figures() : text.bodyLarge,
          keyboardType: keyboard,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            errorText: errors[f],
            errorMaxLines: 2,
          ),
          onChanged: (_) => setState(() {}),
        ),
      );
    }

    final DateTime now = (widget.now ?? DateTime.now()).toUtc();
    final String? zone = _zoneValue;
    final bool zoneKnown = zone != null && TimeZoneRules.isKnown(zone);
    final String zoneLine = zoneKnown
        ? '$zone  ${SkyFormat.utcOffset(TimeZoneRules.offsetAt(zone, now))}'
        : SkyFormat.none;
    final String zoneNote = _manual
        ? ''
        : _grid == null
        ? l10n.siteTimeZoneLoading
        : zone == null
        ? l10n.siteTimeZonePending
        : l10n.siteTimeZoneAuto;

    // Latin letters and digits: with a Chinese keyboard, plain text would open
    // Bopomofo, while a number pad has no ° ′ ″ N S for sexagesimal input.
    const TextInputType coordinateKeyboard = TextInputType.visiblePassword;
    final DeviceLocationService gps = LocationScope.of(context).deviceLocation;
    final DeviceLocationFailureKind? gpsFailure = _gpsFailure;

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) {
          unawaited(_leave());
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.site == null ? l10n.siteNewTitle : l10n.siteEditTitle,
          ),
        ),
        body: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: <Widget>[
                    TextButton(
                      key: const ValueKey<String>('findPlace'),
                      onPressed: _findPlace,
                      child: Text(l10n.placeSearchOpen),
                    ),
                    TextButton(
                      key: const ValueKey<String>('pickOnMap'),
                      onPressed: _pickOnMap,
                      child: Text(l10n.mapPickOpen),
                    ),
                    if (gps.isSupported)
                      TextButton(
                        key: const ValueKey<String>('useGps'),
                        onPressed: _locating ? null : _useCurrentLocation,
                        child: Text(
                          _locating ? l10n.gpsLocating : l10n.gpsUseCurrent,
                        ),
                      ),
                  ],
                ),
                if (gpsFailure != null) ...<Widget>[
                  const SizedBox(height: 8),
                  _GpsNotice(
                    message: _gpsFailureMessage(l10n, gpsFailure),
                    warning:
                        gpsFailure ==
                            DeviceLocationFailureKind.permissionDenied ||
                        gpsFailure ==
                            DeviceLocationFailureKind
                                .permissionPermanentlyDenied ||
                        gpsFailure == DeviceLocationFailureKind.serviceDisabled,
                    actionLabel: switch (gpsFailure) {
                      DeviceLocationFailureKind.permissionPermanentlyDenied =>
                        l10n.gpsOpenAppSettings,
                      DeviceLocationFailureKind.serviceDisabled =>
                        l10n.gpsOpenLocationSettings,
                      _ => null,
                    },
                    actionKey: switch (gpsFailure) {
                      DeviceLocationFailureKind.permissionPermanentlyDenied =>
                        const ValueKey<String>('gpsOpenAppSettings'),
                      DeviceLocationFailureKind.serviceDisabled =>
                        const ValueKey<String>('gpsOpenLocationSettings'),
                      _ => null,
                    },
                    onAction: switch (gpsFailure) {
                      DeviceLocationFailureKind.permissionPermanentlyDenied =>
                        () => unawaited(gps.openAppSettings()),
                      DeviceLocationFailureKind.serviceDisabled =>
                        () => unawaited(gps.openLocationSettings()),
                      _ => null,
                    },
                  ),
                ],
                const SizedBox(height: 8),
                field(
                  SiteField.name,
                  _name,
                  l10n.siteName,
                  hint: l10n.siteNameHint,
                  figures: false,
                ),
                field(
                  SiteField.latitude,
                  _lat,
                  l10n.siteLatitude,
                  keyboard: coordinateKeyboard,
                ),
                field(
                  SiteField.longitude,
                  _lon,
                  l10n.siteLongitude,
                  keyboard: coordinateKeyboard,
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(l10n.siteCoordinateHelp, style: text.bodySmall),
                ),
                field(
                  SiteField.elevation,
                  _elev,
                  l10n.siteElevation,
                  keyboard: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 8),
                Text(l10n.siteTimeZone, style: text.labelMedium),
                const SizedBox(height: 4),
                Text(
                  zoneLine,
                  key: const ValueKey<String>('zoneLine'),
                  style: sn.figures(),
                ),
                if (zoneNote.isNotEmpty) Text(zoneNote, style: text.bodySmall),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.siteTimeZoneManual,
                        style: text.bodyMedium,
                      ),
                    ),
                    Switch(
                      key: const ValueKey<String>('manualZone'),
                      value: _manual,
                      onChanged: (bool v) => setState(() {
                        _manual = v;
                        final String? auto = _autoZone;
                        if (v && _zone.text.trim().isEmpty && auto != null) {
                          _zone.text = auto;
                        }
                      }),
                    ),
                  ],
                ),
                if (_manual) ...<Widget>[
                  const SizedBox(height: 8),
                  field(
                    SiteField.timeZone,
                    _zone,
                    l10n.siteTimeZoneField,
                    keyboard: coordinateKeyboard,
                  ),
                ],
                const SizedBox(height: 16),
                Divider(color: p.rule, height: 1, thickness: AppTheme.hairline),
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l10n.siteHorizonTitle, style: text.labelMedium),
                    const SizedBox(height: 2),
                    Text(
                      _horizon == null
                          ? l10n.siteHorizonClear
                          : l10n.siteHorizonSummary(
                              _horizon!.maxObstructionDeg.round(),
                              _horizon!.meanObstructionDeg.round(),
                            ),
                      key: const ValueKey<String>('siteHorizonSummary'),
                      style: _horizon == null
                          ? text.bodySmall
                          : sn.figures(size: 12).copyWith(color: p.accent),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: <Widget>[
                        TextButton(
                          key: const ValueKey<String>('editHorizon'),
                          onPressed: _editHorizon,
                          child: Text(l10n.siteHorizonEdit),
                        ),
                        TextButton(
                          key: const ValueKey<String>('scanHorizon'),
                          onPressed: _scanHorizon,
                          child: Text(l10n.horizonScanOpen),
                        ),
                      ],
                    ),
                  ],
                ),
                if (_horizon != null) ...<Widget>[
                  const SizedBox(height: 8),
                  HorizonProfilePreview(
                    key: const ValueKey<String>('siteHorizonPreview'),
                    profile: _horizon!,
                  ),
                ],
                const SizedBox(height: 16),
                Divider(color: p.rule, height: 1, thickness: AppTheme.hairline),
                const SizedBox(height: 16),
                Text(l10n.siteSkyTitle, style: text.labelMedium),
                const SizedBox(height: 2),
                Text(l10n.siteSkyHelp, style: text.bodySmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final (
                          SkyBrightnessSource source,
                          String key,
                          String label,
                        )
                        in <(SkyBrightnessSource, String, String)>[
                          (
                            SkyBrightnessSource.atlas,
                            'sky-auto',
                            l10n.siteSkyAuto,
                          ),
                          (
                            SkyBrightnessSource.userBortle,
                            'sky-bortle',
                            l10n.siteSkyBortle,
                          ),
                          (
                            SkyBrightnessSource.userSqm,
                            'sky-sqm',
                            l10n.siteSkySqm,
                          ),
                        ])
                      ChoiceChip(
                        key: ValueKey<String>(key),
                        label: Text(label),
                        selected: _skySource == source,
                        showCheckmark: false,
                        side: BorderSide(
                          color: _skySource == source ? p.accent : p.rule,
                        ),
                        onSelected: (_) => setState(() => _skySource = source),
                      ),
                  ],
                ),
                if (_skySource == SkyBrightnessSource.userBortle) ...<Widget>[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      for (int n = 1; n <= 9; n++)
                        ChoiceChip(
                          key: ValueKey<String>('sky-bortle-$n'),
                          label: Text(l10n.tonightSkyBortle(n)),
                          selected: _bortle == n,
                          showCheckmark: false,
                          side: BorderSide(
                            color: _bortle == n ? p.accent : p.rule,
                          ),
                          onSelected: (_) => setState(() => _bortle = n),
                        ),
                    ],
                  ),
                ],
                if (_skySource == SkyBrightnessSource.userSqm) ...<Widget>[
                  const SizedBox(height: 8),
                  TextField(
                    key: const ValueKey<String>('sky-sqm-field'),
                    controller: _sqm,
                    style: sn.figures(),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.siteSkySqmField,
                      errorText: _showErrors && _sqmValue == null
                          ? l10n.siteSkySqmError
                          : null,
                      errorMaxLines: 2,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.siteSave),
                  ),
                ),
                if (widget.site != null) ...<Widget>[
                  const SizedBox(height: 32),
                  Divider(
                    color: p.rule,
                    height: 1,
                    thickness: AppTheme.hairline,
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: _delete,
                      style: TextButton.styleFrom(foregroundColor: p.signal),
                      child: Text(l10n.siteDelete),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GpsNotice extends StatelessWidget {
  const _GpsNotice({
    required this.message,
    required this.warning,
    this.actionLabel,
    this.actionKey,
    this.onAction,
  });

  final String message;
  final bool warning;
  final String? actionLabel;
  final Key? actionKey;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    return DecoratedBox(
      key: const ValueKey<String>('gpsNotice'),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: warning ? p.signal : p.rule),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(message, style: text.bodySmall?.copyWith(color: p.text)),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 4),
              TextButton(
                key: actionKey,
                onPressed: onAction,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
