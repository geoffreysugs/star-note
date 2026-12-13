import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('zh', 'TW'),
    Locale('en'),
    Locale('zh'),
  ];

  /// Product name shown in the window title, task switcher and launcher.
  ///
  /// In en, this message translates to:
  /// **'Star Note'**
  String get appTitle;

  /// Short tagline under the product name.
  ///
  /// In en, this message translates to:
  /// **'An observing notebook'**
  String get appSubtitle;

  /// Label of the language preference.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSettingLabel;

  /// Language option that uses the operating system language.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get languageSystem;

  /// Language option: English. Always written in English.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Language option: Traditional Chinese. Always written in Chinese.
  ///
  /// In en, this message translates to:
  /// **'繁體中文'**
  String get languageTraditionalChinese;

  /// Title of the debug page that lists Sun, Moon and planet data for a time and place, used to compare against other software.
  ///
  /// In en, this message translates to:
  /// **'Ephemeris check'**
  String get ephemerisTitle;

  /// Text button on the temporary home screen that opens the ephemeris check page.
  ///
  /// In en, this message translates to:
  /// **'Ephemeris check'**
  String get ephemerisOpen;

  /// Explains what the debug ephemeris page is for.
  ///
  /// In en, this message translates to:
  /// **'A check page for reviewers. Enter a local time and place, then compare the figures with Stellarium or JPL Horizons.'**
  String get ephemerisIntro;

  /// Label of the date input.
  ///
  /// In en, this message translates to:
  /// **'Date (YYYY-MM-DD)'**
  String get ephemerisFieldDate;

  /// Label of the local clock time input, 24-hour.
  ///
  /// In en, this message translates to:
  /// **'Local time (HH:MM)'**
  String get ephemerisFieldTime;

  /// Label of the time-zone offset input, with examples.
  ///
  /// In en, this message translates to:
  /// **'UTC offset (+8, −3:30)'**
  String get ephemerisFieldUtcOffset;

  /// Label of the latitude input; north is positive.
  ///
  /// In en, this message translates to:
  /// **'Latitude (°, north +)'**
  String get ephemerisFieldLatitude;

  /// Label of the longitude input; east is positive.
  ///
  /// In en, this message translates to:
  /// **'Longitude (°, east +)'**
  String get ephemerisFieldLongitude;

  /// Label of the height above sea level input, in metres.
  ///
  /// In en, this message translates to:
  /// **'Elevation (m)'**
  String get ephemerisFieldElevation;

  /// Error shown under an input field that could not be read.
  ///
  /// In en, this message translates to:
  /// **'Not a valid value'**
  String get ephemerisFieldInvalid;

  /// Button that runs the calculation.
  ///
  /// In en, this message translates to:
  /// **'Compute'**
  String get ephemerisCompute;

  /// Label before the quick-fill buttons for reference locations.
  ///
  /// In en, this message translates to:
  /// **'Test sites'**
  String get ephemerisPresets;

  /// City name.
  ///
  /// In en, this message translates to:
  /// **'Taipei'**
  String get placeTaipei;

  /// City name.
  ///
  /// In en, this message translates to:
  /// **'Sydney'**
  String get placeSydney;

  /// City name (Norway, inside the Arctic Circle).
  ///
  /// In en, this message translates to:
  /// **'Tromsø'**
  String get placeTromso;

  /// Heading of the table of solar-system bodies.
  ///
  /// In en, this message translates to:
  /// **'Sun, Moon and planets'**
  String get ephemerisBodiesHeading;

  /// Explains the reference frame of the table, so reviewers pick the matching settings in other software.
  ///
  /// In en, this message translates to:
  /// **'RA and Dec are apparent topocentric coordinates of date. Altitude includes refraction. Rise, transit and set are the next events after the entered time.'**
  String get ephemerisBodiesNote;

  /// Table column: name of the celestial body.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get colBody;

  /// Table column: right ascension (abbreviation).
  ///
  /// In en, this message translates to:
  /// **'RA'**
  String get colRa;

  /// Table column: declination (abbreviation).
  ///
  /// In en, this message translates to:
  /// **'Dec'**
  String get colDec;

  /// Table column: azimuth (abbreviation).
  ///
  /// In en, this message translates to:
  /// **'Az'**
  String get colAzimuth;

  /// Table column: altitude above the horizon (abbreviation).
  ///
  /// In en, this message translates to:
  /// **'Alt'**
  String get colAltitude;

  /// Table column: distance in astronomical units.
  ///
  /// In en, this message translates to:
  /// **'Dist AU'**
  String get colDistance;

  /// Table column: apparent magnitude (abbreviation).
  ///
  /// In en, this message translates to:
  /// **'Mag'**
  String get colMagnitude;

  /// Table column: illuminated fraction of the disc, in percent.
  ///
  /// In en, this message translates to:
  /// **'Lit'**
  String get colIlluminated;

  /// Table column: next rise time.
  ///
  /// In en, this message translates to:
  /// **'Rise'**
  String get colRise;

  /// Table column: next meridian transit time.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get colTransit;

  /// Table column: next set time.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get colSet;

  /// The Sun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get bodySun;

  /// The Moon.
  ///
  /// In en, this message translates to:
  /// **'Moon'**
  String get bodyMoon;

  /// Planet name.
  ///
  /// In en, this message translates to:
  /// **'Mercury'**
  String get bodyMercury;

  /// Planet name.
  ///
  /// In en, this message translates to:
  /// **'Venus'**
  String get bodyVenus;

  /// Planet name.
  ///
  /// In en, this message translates to:
  /// **'Mars'**
  String get bodyMars;

  /// Planet name.
  ///
  /// In en, this message translates to:
  /// **'Jupiter'**
  String get bodyJupiter;

  /// Planet name.
  ///
  /// In en, this message translates to:
  /// **'Saturn'**
  String get bodySaturn;

  /// Planet name.
  ///
  /// In en, this message translates to:
  /// **'Uranus'**
  String get bodyUranus;

  /// Planet name.
  ///
  /// In en, this message translates to:
  /// **'Neptune'**
  String get bodyNeptune;

  /// Dwarf planet name.
  ///
  /// In en, this message translates to:
  /// **'Pluto'**
  String get bodyPluto;

  /// Heading of the twilight timetable for the night containing the entered time.
  ///
  /// In en, this message translates to:
  /// **'The night'**
  String get ephemerisNightHeading;

  /// Twilight timetable row.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get nightSunset;

  /// Twilight timetable row: end of evening civil twilight.
  ///
  /// In en, this message translates to:
  /// **'Civil dusk (−6°)'**
  String get nightCivilDusk;

  /// Twilight timetable row: end of evening nautical twilight.
  ///
  /// In en, this message translates to:
  /// **'Nautical dusk (−12°)'**
  String get nightNauticalDusk;

  /// Twilight timetable row: end of evening astronomical twilight, start of full darkness.
  ///
  /// In en, this message translates to:
  /// **'Astronomical dusk (−18°)'**
  String get nightAstronomicalDusk;

  /// Twilight timetable row: the Sun's lowest point.
  ///
  /// In en, this message translates to:
  /// **'Solar midnight'**
  String get nightSolarMidnight;

  /// Twilight timetable row: start of morning astronomical twilight.
  ///
  /// In en, this message translates to:
  /// **'Astronomical dawn (−18°)'**
  String get nightAstronomicalDawn;

  /// Twilight timetable row: start of morning nautical twilight.
  ///
  /// In en, this message translates to:
  /// **'Nautical dawn (−12°)'**
  String get nightNauticalDawn;

  /// Twilight timetable row: start of morning civil twilight.
  ///
  /// In en, this message translates to:
  /// **'Civil dawn (−6°)'**
  String get nightCivilDawn;

  /// Twilight timetable row.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get nightSunrise;

  /// Twilight timetable row: the Sun's geometric altitude at its lowest point.
  ///
  /// In en, this message translates to:
  /// **'Sun at solar midnight'**
  String get nightSunLowest;

  /// Twilight timetable row: how dark the night gets.
  ///
  /// In en, this message translates to:
  /// **'Darkest sky'**
  String get nightDarkness;

  /// The Sun goes below −18°.
  ///
  /// In en, this message translates to:
  /// **'Full astronomical night'**
  String get darknessAstronomical;

  /// The Sun bottoms out between −18° and −12°.
  ///
  /// In en, this message translates to:
  /// **'Nautical twilight all night'**
  String get darknessNautical;

  /// The Sun bottoms out between −12° and −6°.
  ///
  /// In en, this message translates to:
  /// **'Civil twilight all night'**
  String get darknessCivil;

  /// The Sun sets but stays above −6° (white night).
  ///
  /// In en, this message translates to:
  /// **'Bright twilight all night'**
  String get darknessBright;

  /// Polar day.
  ///
  /// In en, this message translates to:
  /// **'The Sun does not set'**
  String get darknessPolarDay;

  /// Heading of the Moon details section.
  ///
  /// In en, this message translates to:
  /// **'The Moon'**
  String get ephemerisMoonHeading;

  /// Row label: ecliptic longitude difference between Moon and Sun.
  ///
  /// In en, this message translates to:
  /// **'Phase angle (0 new, 180 full)'**
  String get moonPhaseAngle;

  /// Row label: lit fraction of the Moon's disc.
  ///
  /// In en, this message translates to:
  /// **'Illuminated'**
  String get moonIlluminated;

  /// Row label: the next new moon, first quarter, full moon or last quarter.
  ///
  /// In en, this message translates to:
  /// **'Next principal phase'**
  String get moonNextQuarter;

  /// Lunar phase name.
  ///
  /// In en, this message translates to:
  /// **'New moon'**
  String get moonQuarterNew;

  /// Lunar phase name.
  ///
  /// In en, this message translates to:
  /// **'First quarter'**
  String get moonQuarterFirst;

  /// Lunar phase name.
  ///
  /// In en, this message translates to:
  /// **'Full moon'**
  String get moonQuarterFull;

  /// Lunar phase name.
  ///
  /// In en, this message translates to:
  /// **'Last quarter'**
  String get moonQuarterLast;

  /// Home screen line when the user has not saved any observing location.
  ///
  /// In en, this message translates to:
  /// **'No location chosen'**
  String get homeNoLocation;

  /// Home screen button that opens the list of saved observing locations.
  ///
  /// In en, this message translates to:
  /// **'Locations'**
  String get homeChooseLocation;

  /// Title of the page listing saved observing locations.
  ///
  /// In en, this message translates to:
  /// **'Locations'**
  String get locationsTitle;

  /// App bar button that starts a new observing location.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get locationsAdd;

  /// Shown on the locations page when the list is empty.
  ///
  /// In en, this message translates to:
  /// **'No saved locations yet. Add one with its latitude, longitude and elevation.'**
  String get locationsEmpty;

  /// Small tag next to the location the lists are computed for.
  ///
  /// In en, this message translates to:
  /// **'in use'**
  String get locationsInUse;

  /// Row button that opens a saved location for editing.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get locationsEdit;

  /// Snackbar when writing the saved locations file fails.
  ///
  /// In en, this message translates to:
  /// **'The locations could not be saved. Try again.'**
  String get locationsSaveFailed;

  /// Notice when the saved file is corrupt and was renamed instead of deleted.
  ///
  /// In en, this message translates to:
  /// **'The saved locations file could not be read, so it was kept aside as {path} and the list starts empty.'**
  String locationsSetAside(String path);

  /// Notice when the saved locations file exists but could not be read (locked or no permission).
  ///
  /// In en, this message translates to:
  /// **'The saved locations could not be opened this time (another program may be using the file). The file has not been touched. Changes made now will not be saved; restart the app to try again.'**
  String get locationsReadFailed;

  /// Notice when there is no storage folder and locations are kept in memory only.
  ///
  /// In en, this message translates to:
  /// **'This device gave the app no folder to keep data in, so locations added now will be gone when the app closes.'**
  String get locationsSessionOnly;

  /// Notice when saved locations had an unknown time zone that was replaced by a longitude-based zone.
  ///
  /// In en, this message translates to:
  /// **'The time zone saved for {names} is not in this version\'s time zone data, so one based on longitude is used for now. Open Edit to check it.'**
  String locationsZoneReplaced(String names);

  /// Notice when saved locations had an unknown time zone that was looked up again from coordinates.
  ///
  /// In en, this message translates to:
  /// **'The saved time zone is not in this version\'s time zone data, so it was updated from the coordinates ({entries}). Open Edit to check it.'**
  String locationsZoneReplacedFromCoordinates(String entries);

  /// One site and its new IANA time zone inside locationsZoneReplacedFromCoordinates.
  ///
  /// In en, this message translates to:
  /// **'{name} → {zone}'**
  String locationsZoneUpdatedEntry(String name, String zone);

  /// Goes between items when names are listed inline in a sentence.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get listSeparator;

  /// Title of the editor when adding a location.
  ///
  /// In en, this message translates to:
  /// **'New location'**
  String get siteNewTitle;

  /// Title of the editor for an existing location.
  ///
  /// In en, this message translates to:
  /// **'Edit location'**
  String get siteEditTitle;

  /// Field label: the user's name for the location.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get siteName;

  /// Example names for a location.
  ///
  /// In en, this message translates to:
  /// **'e.g. Back garden, Hehuan Mountain'**
  String get siteNameHint;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get siteLatitude;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get siteLongitude;

  /// Explains the accepted coordinate formats.
  ///
  /// In en, this message translates to:
  /// **'Decimal (24.137) or degrees, minutes, seconds (24°08′13″N). South and west are negative.'**
  String get siteCoordinateHelp;

  /// Field label: height above sea level in metres.
  ///
  /// In en, this message translates to:
  /// **'Elevation (m)'**
  String get siteElevation;

  /// Section label.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get siteTimeZone;

  /// Note under the time zone when it was looked up from latitude and longitude.
  ///
  /// In en, this message translates to:
  /// **'Found from the coordinates.'**
  String get siteTimeZoneAuto;

  /// Shown while the coordinate-to-time-zone data is read.
  ///
  /// In en, this message translates to:
  /// **'Loading time zone data…'**
  String get siteTimeZoneLoading;

  /// Time zone placeholder before valid coordinates are entered.
  ///
  /// In en, this message translates to:
  /// **'Shown once the coordinates are filled in.'**
  String get siteTimeZonePending;

  /// Switch label; for places near a border or that keep a different clock.
  ///
  /// In en, this message translates to:
  /// **'Set the time zone by hand'**
  String get siteTimeZoneManual;

  /// Label of the manual time zone field.
  ///
  /// In en, this message translates to:
  /// **'IANA zone, e.g. Asia/Taipei'**
  String get siteTimeZoneField;

  /// Saves the location.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get siteSave;

  /// Button in the editor of an existing location.
  ///
  /// In en, this message translates to:
  /// **'Delete this location'**
  String get siteDelete;

  /// Title of the delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String siteDeleteConfirm(String name);

  /// Body of the delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get siteDeleteBody;

  /// Confirms deletion.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get siteDeleteAction;

  /// Generic dialog cancel button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dialogCancel;

  /// Validation error.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get siteErrorName;

  /// Validation error.
  ///
  /// In en, this message translates to:
  /// **'At most {max} characters.'**
  String siteErrorNameLong(int max);

  /// Validation error.
  ///
  /// In en, this message translates to:
  /// **'Not a latitude between −90° and 90°.'**
  String get siteErrorLatitude;

  /// Validation error.
  ///
  /// In en, this message translates to:
  /// **'Not a longitude between −180° and 180°.'**
  String get siteErrorLongitude;

  /// Validation error.
  ///
  /// In en, this message translates to:
  /// **'Elevation must be between −500 and 9000 m.'**
  String get siteErrorElevation;

  /// Validation error for the manual time zone field.
  ///
  /// In en, this message translates to:
  /// **'Not a known time zone.'**
  String get siteErrorTimeZone;

  /// Button in the location editor that opens the place-name search.
  ///
  /// In en, this message translates to:
  /// **'Find by place name'**
  String get placeSearchOpen;

  /// Title of the place-name search page.
  ///
  /// In en, this message translates to:
  /// **'Find a place'**
  String get placeSearchTitle;

  /// Label of the search box.
  ///
  /// In en, this message translates to:
  /// **'Place name'**
  String get placeSearchField;

  /// Example searches.
  ///
  /// In en, this message translates to:
  /// **'e.g. Hehuanshan, Mauna Kea'**
  String get placeSearchHint;

  /// Button that sends the search. Searches are only sent on this button or Enter.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get placeSearchAction;

  /// Explains what leaves the device when searching.
  ///
  /// In en, this message translates to:
  /// **'Searching sends the text you typed and the app\'s language to OpenStreetMap\'s Nominatim service, which also sees your network (IP) address. Nothing is sent while you type.'**
  String get placeSearchPrivacy;

  /// Status while waiting for the search service.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get placeSearching;

  /// Status when the search returns no places.
  ///
  /// In en, this message translates to:
  /// **'Nothing found. Try a shorter name, or add the county or country.'**
  String get placeNoResults;

  /// Status when the request fails for network reasons.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the search service. Check the connection and try again.'**
  String get placeErrorNetwork;

  /// Status on HTTP 429/403 from Nominatim.
  ///
  /// In en, this message translates to:
  /// **'The search service is busy or refused the request. Wait a minute before trying again.'**
  String get placeErrorRefused;

  /// Status on an unexpected reply.
  ///
  /// In en, this message translates to:
  /// **'The search service sent an answer that could not be read.'**
  String get placeErrorResponse;

  /// Required attribution for OpenStreetMap data; keep the '© OpenStreetMap contributors' wording.
  ///
  /// In en, this message translates to:
  /// **'Place data © OpenStreetMap contributors, ODbL. Search by Nominatim.'**
  String get placeAttribution;

  /// Snackbar after a found place fills the editor; elevation is not part of the search answer.
  ///
  /// In en, this message translates to:
  /// **'Coordinates filled in from OpenStreetMap. Check them, and enter the elevation yourself.'**
  String get placeFilled;

  /// Button in the location editor that opens the interactive map picker.
  ///
  /// In en, this message translates to:
  /// **'Pick on map'**
  String get mapPickOpen;

  /// Title of the map coordinate picker page.
  ///
  /// In en, this message translates to:
  /// **'Pick on map'**
  String get mapPickTitle;

  /// Explains what leaves the device when viewing the map.
  ///
  /// In en, this message translates to:
  /// **'Map tiles are fetched from OpenStreetMap, which sees your network (IP) address and the area you view.'**
  String get mapPickPrivacy;

  /// Shown in the map footer before the user has tapped a coordinate.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to choose an observing spot.'**
  String get mapPickPrompt;

  /// Button confirming the tapped map coordinates.
  ///
  /// In en, this message translates to:
  /// **'Use these coordinates'**
  String get mapPickConfirm;

  /// Required attribution for OpenStreetMap raster tiles; keep the '© OpenStreetMap contributors' wording.
  ///
  /// In en, this message translates to:
  /// **'Map tiles © OpenStreetMap contributors, ODbL.'**
  String get mapTileAttribution;

  /// Notice when OpenStreetMap tiles fail to load (offline or blocked).
  ///
  /// In en, this message translates to:
  /// **'Some map tiles could not load. You can still tap to pick coordinates, or go back and enter them by hand.'**
  String get mapTileError;

  /// Snackbar after picking coordinates on the map; elevation is not provided by the map.
  ///
  /// In en, this message translates to:
  /// **'Coordinates filled in from the map. Check them, and enter the elevation yourself.'**
  String get mapPicked;

  /// Tooltip for the map zoom-in button.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get mapZoomIn;

  /// Tooltip for the map zoom-out button.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get mapZoomOut;

  /// Tooltip for the button that pans the map back to the chosen reticle.
  ///
  /// In en, this message translates to:
  /// **'Center on chosen point'**
  String get mapRecenter;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.countryCode) {
          case 'TW':
            return AppLocalizationsZhTw();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
