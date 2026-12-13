// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Star Note';

  @override
  String get appSubtitle => 'An observing notebook';

  @override
  String get languageSettingLabel => 'Language';

  @override
  String get languageSystem => 'Follow system';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTraditionalChinese => '繁體中文';

  @override
  String get ephemerisTitle => 'Ephemeris check';

  @override
  String get ephemerisOpen => 'Ephemeris check';

  @override
  String get ephemerisIntro =>
      'A check page for reviewers. Enter a local time and place, then compare the figures with Stellarium or JPL Horizons.';

  @override
  String get ephemerisFieldDate => 'Date (YYYY-MM-DD)';

  @override
  String get ephemerisFieldTime => 'Local time (HH:MM)';

  @override
  String get ephemerisFieldUtcOffset => 'UTC offset (+8, −3:30)';

  @override
  String get ephemerisFieldLatitude => 'Latitude (°, north +)';

  @override
  String get ephemerisFieldLongitude => 'Longitude (°, east +)';

  @override
  String get ephemerisFieldElevation => 'Elevation (m)';

  @override
  String get ephemerisFieldInvalid => 'Not a valid value';

  @override
  String get ephemerisCompute => 'Compute';

  @override
  String get ephemerisPresets => 'Test sites';

  @override
  String get placeTaipei => 'Taipei';

  @override
  String get placeSydney => 'Sydney';

  @override
  String get placeTromso => 'Tromsø';

  @override
  String get ephemerisBodiesHeading => 'Sun, Moon and planets';

  @override
  String get ephemerisBodiesNote =>
      'RA and Dec are apparent topocentric coordinates of date. Altitude includes refraction. Rise, transit and set are the next events after the entered time.';

  @override
  String get colBody => 'Body';

  @override
  String get colRa => 'RA';

  @override
  String get colDec => 'Dec';

  @override
  String get colAzimuth => 'Az';

  @override
  String get colAltitude => 'Alt';

  @override
  String get colDistance => 'Dist AU';

  @override
  String get colMagnitude => 'Mag';

  @override
  String get colIlluminated => 'Lit';

  @override
  String get colRise => 'Rise';

  @override
  String get colTransit => 'Transit';

  @override
  String get colSet => 'Set';

  @override
  String get bodySun => 'Sun';

  @override
  String get bodyMoon => 'Moon';

  @override
  String get bodyMercury => 'Mercury';

  @override
  String get bodyVenus => 'Venus';

  @override
  String get bodyMars => 'Mars';

  @override
  String get bodyJupiter => 'Jupiter';

  @override
  String get bodySaturn => 'Saturn';

  @override
  String get bodyUranus => 'Uranus';

  @override
  String get bodyNeptune => 'Neptune';

  @override
  String get bodyPluto => 'Pluto';

  @override
  String get ephemerisNightHeading => 'The night';

  @override
  String get nightSunset => 'Sunset';

  @override
  String get nightCivilDusk => 'Civil dusk (−6°)';

  @override
  String get nightNauticalDusk => 'Nautical dusk (−12°)';

  @override
  String get nightAstronomicalDusk => 'Astronomical dusk (−18°)';

  @override
  String get nightSolarMidnight => 'Solar midnight';

  @override
  String get nightAstronomicalDawn => 'Astronomical dawn (−18°)';

  @override
  String get nightNauticalDawn => 'Nautical dawn (−12°)';

  @override
  String get nightCivilDawn => 'Civil dawn (−6°)';

  @override
  String get nightSunrise => 'Sunrise';

  @override
  String get nightSunLowest => 'Sun at solar midnight';

  @override
  String get nightDarkness => 'Darkest sky';

  @override
  String get darknessAstronomical => 'Full astronomical night';

  @override
  String get darknessNautical => 'Nautical twilight all night';

  @override
  String get darknessCivil => 'Civil twilight all night';

  @override
  String get darknessBright => 'Bright twilight all night';

  @override
  String get darknessPolarDay => 'The Sun does not set';

  @override
  String get ephemerisMoonHeading => 'The Moon';

  @override
  String get moonPhaseAngle => 'Phase angle (0 new, 180 full)';

  @override
  String get moonIlluminated => 'Illuminated';

  @override
  String get moonNextQuarter => 'Next principal phase';

  @override
  String get moonQuarterNew => 'New moon';

  @override
  String get moonQuarterFirst => 'First quarter';

  @override
  String get moonQuarterFull => 'Full moon';

  @override
  String get moonQuarterLast => 'Last quarter';

  @override
  String get homeNoLocation => 'No location chosen';

  @override
  String get homeChooseLocation => 'Locations';

  @override
  String get locationsTitle => 'Locations';

  @override
  String get locationsAdd => 'Add';

  @override
  String get locationsEmpty =>
      'No saved locations yet. Add one with its latitude, longitude and elevation.';

  @override
  String get locationsInUse => 'in use';

  @override
  String get locationsEdit => 'Edit';

  @override
  String get locationsSaveFailed =>
      'The locations could not be saved. Try again.';

  @override
  String locationsSetAside(String path) {
    return 'The saved locations file could not be read, so it was kept aside as $path and the list starts empty.';
  }

  @override
  String get locationsReadFailed =>
      'The saved locations could not be opened this time (another program may be using the file). The file has not been touched. Changes made now will not be saved; restart the app to try again.';

  @override
  String get locationsSessionOnly =>
      'This device gave the app no folder to keep data in, so locations added now will be gone when the app closes.';

  @override
  String locationsZoneReplaced(String names) {
    return 'The time zone saved for $names is not in this version\'s time zone data, so one based on longitude is used for now. Open Edit to check it.';
  }

  @override
  String locationsZoneReplacedFromCoordinates(String entries) {
    return 'The saved time zone is not in this version\'s time zone data, so it was updated from the coordinates ($entries). Open Edit to check it.';
  }

  @override
  String locationsZoneUpdatedEntry(String name, String zone) {
    return '$name → $zone';
  }

  @override
  String get listSeparator => ', ';

  @override
  String get siteNewTitle => 'New location';

  @override
  String get siteEditTitle => 'Edit location';

  @override
  String get siteName => 'Name';

  @override
  String get siteNameHint => 'e.g. Back garden, Hehuan Mountain';

  @override
  String get siteLatitude => 'Latitude';

  @override
  String get siteLongitude => 'Longitude';

  @override
  String get siteCoordinateHelp =>
      'Decimal (24.137) or degrees, minutes, seconds (24°08′13″N). South and west are negative.';

  @override
  String get siteElevation => 'Elevation (m)';

  @override
  String get siteTimeZone => 'Time zone';

  @override
  String get siteTimeZoneAuto => 'Found from the coordinates.';

  @override
  String get siteTimeZoneLoading => 'Loading time zone data…';

  @override
  String get siteTimeZonePending => 'Shown once the coordinates are filled in.';

  @override
  String get siteTimeZoneManual => 'Set the time zone by hand';

  @override
  String get siteTimeZoneField => 'IANA zone, e.g. Asia/Taipei';

  @override
  String get siteSave => 'Save';

  @override
  String get siteDelete => 'Delete this location';

  @override
  String siteDeleteConfirm(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get siteDeleteBody => 'This cannot be undone.';

  @override
  String get siteDeleteAction => 'Delete';

  @override
  String get dialogCancel => 'Cancel';

  @override
  String get siteErrorName => 'Enter a name.';

  @override
  String siteErrorNameLong(int max) {
    return 'At most $max characters.';
  }

  @override
  String get siteErrorLatitude => 'Not a latitude between −90° and 90°.';

  @override
  String get siteErrorLongitude => 'Not a longitude between −180° and 180°.';

  @override
  String get siteErrorElevation => 'Elevation must be between −500 and 9000 m.';

  @override
  String get siteErrorTimeZone => 'Not a known time zone.';

  @override
  String get placeSearchOpen => 'Find by place name';

  @override
  String get placeSearchTitle => 'Find a place';

  @override
  String get placeSearchField => 'Place name';

  @override
  String get placeSearchHint => 'e.g. Hehuanshan, Mauna Kea';

  @override
  String get placeSearchAction => 'Search';

  @override
  String get placeSearchPrivacy =>
      'Searching sends the text you typed and the app\'s language to OpenStreetMap\'s Nominatim service, which also sees your network (IP) address. Nothing is sent while you type.';

  @override
  String get placeSearching => 'Searching…';

  @override
  String get placeNoResults =>
      'Nothing found. Try a shorter name, or add the county or country.';

  @override
  String get placeErrorNetwork =>
      'Could not reach the search service. Check the connection and try again.';

  @override
  String get placeErrorRefused =>
      'The search service is busy or refused the request. Wait a minute before trying again.';

  @override
  String get placeErrorResponse =>
      'The search service sent an answer that could not be read.';

  @override
  String get placeAttribution =>
      'Place data © OpenStreetMap contributors, ODbL. Search by Nominatim.';

  @override
  String get placeFilled =>
      'Coordinates filled in from OpenStreetMap. Check them, and enter the elevation yourself.';

  @override
  String get mapPickOpen => 'Pick on map';

  @override
  String get mapPickTitle => 'Pick on map';

  @override
  String get mapPickPrivacy =>
      'Map tiles are fetched from OpenStreetMap, which sees your network (IP) address and the area you view.';

  @override
  String get mapPickPrompt => 'Tap the map to choose an observing spot.';

  @override
  String get mapPickConfirm => 'Use these coordinates';

  @override
  String get mapTileAttribution =>
      'Map tiles © OpenStreetMap contributors, ODbL.';

  @override
  String get mapTileError =>
      'Some map tiles could not load. You can still tap to pick coordinates, or go back and enter them by hand.';

  @override
  String get mapPicked =>
      'Coordinates filled in from the map. Check them, and enter the elevation yourself.';

  @override
  String get mapZoomIn => 'Zoom in';

  @override
  String get mapZoomOut => 'Zoom out';

  @override
  String get mapRecenter => 'Center on chosen point';
}
