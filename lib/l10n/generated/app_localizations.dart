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

  /// Screen-reader summary of the night timeline header.
  ///
  /// In en, this message translates to:
  /// **'Night timeline, {start} to {end}'**
  String timelineSemanticsTitle(String start, String end);

  /// Screen-reader label for one target row on the night timeline.
  ///
  /// In en, this message translates to:
  /// **'{name}: visible {windows}'**
  String timelineTrackVisible(String name, String windows);

  /// Screen-reader label for a target row that also has a scheduled or highlighted observing window.
  ///
  /// In en, this message translates to:
  /// **'{name}: visible {windows}, scheduled {scheduled}'**
  String timelineTrackScheduled(String name, String windows, String scheduled);

  /// Screen-reader label for a target row with no visible interval in the displayed time span.
  ///
  /// In en, this message translates to:
  /// **'{name}: not visible in this window'**
  String timelineTrackNotVisible(String name);

  /// Screen-reader label for an altitude sparkline when no clock time is attached.
  ///
  /// In en, this message translates to:
  /// **'Altitude curve, highest {altitude}'**
  String sparklineSemanticsPeak(String altitude);

  /// Screen-reader label for an altitude sparkline with the time of highest altitude.
  ///
  /// In en, this message translates to:
  /// **'Altitude curve, highest {altitude} at {time}'**
  String sparklineSemanticsPeakAt(String altitude, String time);

  /// Screen-reader label for an altitude sparkline whose curve stays at or below 0°.
  ///
  /// In en, this message translates to:
  /// **'Below the horizon all night'**
  String get sparklineSemanticsBelowHorizon;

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

  /// Shown on home when no equipment profile has been saved yet.
  ///
  /// In en, this message translates to:
  /// **'No equipment selected (naked eye)'**
  String get homeNoEquipment;

  /// Button on home that opens the equipment profiles page.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get homeChooseEquipment;

  /// Button on home that opens the three-step setup wizard.
  ///
  /// In en, this message translates to:
  /// **'Setup wizard'**
  String get homeOpenWizard;

  /// Title of the equipment profiles page.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get equipmentTitle;

  /// AppBar button to add a new equipment profile.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get equipmentAdd;

  /// Button to launch the setup wizard from the equipment page.
  ///
  /// In en, this message translates to:
  /// **'Setup wizard'**
  String get equipmentWizardAction;

  /// Shown when the equipment list is empty.
  ///
  /// In en, this message translates to:
  /// **'No equipment profiles saved yet. Scoring defaults to the unaided eye until you add a setup or pick one from the common list.'**
  String get equipmentEmpty;

  /// Badge marking the currently selected equipment profile.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get equipmentInUse;

  /// Button on an equipment row to edit that profile.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get equipmentEdit;

  /// Snackbar when saving equipment fails.
  ///
  /// In en, this message translates to:
  /// **'Could not save equipment changes. Try again.'**
  String get equipmentSaveFailed;

  /// Notice when a corrupt equipment.json was moved aside.
  ///
  /// In en, this message translates to:
  /// **'The saved equipment file could not be read. It was renamed to {path}, and the list started empty.'**
  String equipmentSetAside(String path);

  /// Notice when equipment.json could not be opened.
  ///
  /// In en, this message translates to:
  /// **'Could not open the saved equipment file (it may be in use by another program). The file was left untouched; changes made now will not be saved.'**
  String get equipmentReadFailed;

  /// Notice when equipment is kept in memory only.
  ///
  /// In en, this message translates to:
  /// **'This device did not provide a private storage folder. Equipment changes will be lost when the app closes.'**
  String get equipmentSessionOnly;

  /// Title of the equipment editor when creating a new profile.
  ///
  /// In en, this message translates to:
  /// **'Add equipment'**
  String get equipmentNewTitle;

  /// Title of the equipment editor when editing an existing profile.
  ///
  /// In en, this message translates to:
  /// **'Edit equipment'**
  String get equipmentEditTitle;

  /// Heading for the list of common equipment presets.
  ///
  /// In en, this message translates to:
  /// **'Common instruments'**
  String get equipmentPresetsHeading;

  /// Button in the editor to pick a preset and prefill fields.
  ///
  /// In en, this message translates to:
  /// **'Fill from common list'**
  String get equipmentPresetFill;

  /// Snackbar after filling the editor from a preset.
  ///
  /// In en, this message translates to:
  /// **'Specifications filled from preset. Adjust any field if your setup differs.'**
  String get equipmentPresetFilled;

  /// Label of the equipment profile name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get equipmentName;

  /// Hint text for the equipment name field.
  ///
  /// In en, this message translates to:
  /// **'e.g. 8-inch Dobsonian, 10×50 binoculars'**
  String get equipmentNameHint;

  /// Heading for choosing naked eye, binoculars, or telescope.
  ///
  /// In en, this message translates to:
  /// **'Instrument type'**
  String get equipmentOpticsKind;

  /// Optics kind: unaided eye.
  ///
  /// In en, this message translates to:
  /// **'Naked eye'**
  String get opticsNakedEye;

  /// Optics kind: binoculars.
  ///
  /// In en, this message translates to:
  /// **'Binoculars'**
  String get opticsBinoculars;

  /// Optics kind: telescope.
  ///
  /// In en, this message translates to:
  /// **'Telescope'**
  String get opticsTelescope;

  /// Label for objective aperture in millimetres.
  ///
  /// In en, this message translates to:
  /// **'Aperture (mm)'**
  String get equipmentAperture;

  /// Label for binocular magnification.
  ///
  /// In en, this message translates to:
  /// **'Magnification (×)'**
  String get equipmentMagnification;

  /// Label for telescope focal length in millimetres.
  ///
  /// In en, this message translates to:
  /// **'Focal length (mm, optional)'**
  String get equipmentFocalLength;

  /// Label for telescope eyepiece focal lengths.
  ///
  /// In en, this message translates to:
  /// **'Eyepieces (mm, comma-separated, optional)'**
  String get equipmentEyepieces;

  /// Hint for eyepiece focal lengths input.
  ///
  /// In en, this message translates to:
  /// **'e.g. 25, 10, 6'**
  String get equipmentEyepiecesHint;

  /// Section heading for optional imaging camera fields.
  ///
  /// In en, this message translates to:
  /// **'Camera (optional)'**
  String get equipmentCameraHeading;

  /// Label for camera sensor width in millimetres.
  ///
  /// In en, this message translates to:
  /// **'Sensor width (mm)'**
  String get equipmentSensorWidth;

  /// Label for camera sensor height in millimetres.
  ///
  /// In en, this message translates to:
  /// **'Sensor height (mm)'**
  String get equipmentSensorHeight;

  /// Label for camera pixel pitch in micrometres.
  ///
  /// In en, this message translates to:
  /// **'Pixel size (µm)'**
  String get equipmentPixelSize;

  /// Section heading for mount and guider switches.
  ///
  /// In en, this message translates to:
  /// **'Mount and guiding'**
  String get equipmentMountHeading;

  /// Checkbox label for an equatorial mount.
  ///
  /// In en, this message translates to:
  /// **'Equatorial tracking mount'**
  String get equipmentEquatorialMount;

  /// Checkbox label for an autoguider.
  ///
  /// In en, this message translates to:
  /// **'Autoguider'**
  String get equipmentGuider;

  /// Section heading for optical filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get equipmentFiltersHeading;

  /// Subheading for solar filters.
  ///
  /// In en, this message translates to:
  /// **'Solar filters'**
  String get equipmentSolarFiltersSubheading;

  /// Safety note shown next to solar filter checkboxes.
  ///
  /// In en, this message translates to:
  /// **'Only tick a solar filter if you have a certified, undamaged filter that covers the front of the objective (or is built into a dedicated solar telescope). Eyepiece \"sun filters\" are not safe and do not count. Without a proper filter, never point a telescope, binoculars or finder at the Sun.'**
  String get equipmentSolarFilterWarning;

  /// Subheading for night-sky filters.
  ///
  /// In en, this message translates to:
  /// **'Night-sky filters'**
  String get equipmentNightFiltersSubheading;

  /// Solar filter: white-light objective film or glass.
  ///
  /// In en, this message translates to:
  /// **'White-light solar film'**
  String get filterSolarWhiteLight;

  /// Solar filter: dedicated narrowband H-alpha solar etalon.
  ///
  /// In en, this message translates to:
  /// **'Solar H-alpha'**
  String get filterSolarHAlpha;

  /// Solar filter: Calcium-K solar filter.
  ///
  /// In en, this message translates to:
  /// **'Solar Ca-K'**
  String get filterSolarCaK;

  /// Night-sky filter: broadband light-pollution reduction.
  ///
  /// In en, this message translates to:
  /// **'Light pollution (CLS / broadband)'**
  String get filterLightPollution;

  /// Night-sky filter: Ultra High Contrast nebula filter.
  ///
  /// In en, this message translates to:
  /// **'UHC'**
  String get filterUhc;

  /// Night-sky filter: doubly ionized oxygen narrowband.
  ///
  /// In en, this message translates to:
  /// **'OIII'**
  String get filterOiii;

  /// Night-sky filter: dual narrowband for colour cameras.
  ///
  /// In en, this message translates to:
  /// **'Dual-band (Hα + OIII)'**
  String get filterDualBand;

  /// Night-sky filter: deep-sky H-alpha narrowband.
  ///
  /// In en, this message translates to:
  /// **'H-alpha (deep-sky)'**
  String get filterHAlpha;

  /// Night-sky filter: sulfur II narrowband.
  ///
  /// In en, this message translates to:
  /// **'SII'**
  String get filterSii;

  /// Section heading for spectroscopic equipment.
  ///
  /// In en, this message translates to:
  /// **'Spectroscopy'**
  String get equipmentSpectrographHeading;

  /// No spectrograph attached.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get spectrographNone;

  /// Low-resolution grating such as Star Analyser 100.
  ///
  /// In en, this message translates to:
  /// **'Transmission grating (R ≈ 100)'**
  String get spectrographGrating;

  /// Medium- or high-resolution slit spectrograph.
  ///
  /// In en, this message translates to:
  /// **'Slit spectrograph (R ≈ 1000+)'**
  String get spectrographHighRes;

  /// Heading for the live-computed optical parameters strip.
  ///
  /// In en, this message translates to:
  /// **'Optical summary'**
  String get equipmentSummaryHeading;

  /// Short label for point-source limiting magnitude gain over naked eye.
  ///
  /// In en, this message translates to:
  /// **'Mag gain'**
  String get equipmentGainLabel;

  /// Short label for telescope focal ratio.
  ///
  /// In en, this message translates to:
  /// **'Focal ratio'**
  String get equipmentFocalRatioLabel;

  /// Short label for calculated eyepiece magnifications.
  ///
  /// In en, this message translates to:
  /// **'Eyepiece powers'**
  String get equipmentPowersLabel;

  /// Short label for calculated camera field of view.
  ///
  /// In en, this message translates to:
  /// **'Camera FOV'**
  String get equipmentCameraFovLabel;

  /// Short badge indicating a profile has a solar filter configured.
  ///
  /// In en, this message translates to:
  /// **'Solar filter'**
  String get equipmentSolarSafeTag;

  /// Primary save button in the equipment editor.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get equipmentSave;

  /// Button to delete the equipment profile being edited.
  ///
  /// In en, this message translates to:
  /// **'Delete this profile'**
  String get equipmentDelete;

  /// Title of the delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String equipmentDeleteConfirm(String name);

  /// Body of the equipment delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get equipmentDeleteBody;

  /// Confirm button in the equipment delete dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get equipmentDeleteAction;

  /// Validation error when equipment name is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get equipmentErrorName;

  /// Validation error when equipment name is too long.
  ///
  /// In en, this message translates to:
  /// **'Name can be at most {max} characters.'**
  String equipmentErrorNameLong(int max);

  /// Validation error for aperture.
  ///
  /// In en, this message translates to:
  /// **'Aperture must be between 7 and 2000 mm.'**
  String get equipmentErrorAperture;

  /// Validation error for binocular magnification.
  ///
  /// In en, this message translates to:
  /// **'Magnification must be between 1 and 200×.'**
  String get equipmentErrorMagnification;

  /// Validation error for telescope focal length.
  ///
  /// In en, this message translates to:
  /// **'Focal length must be between 50 and 20000 mm.'**
  String get equipmentErrorFocalLength;

  /// Validation error for eyepiece list.
  ///
  /// In en, this message translates to:
  /// **'Enter eyepiece focal lengths in mm (1–100), separated by commas.'**
  String get equipmentErrorEyepieces;

  /// Validation error when only some camera fields are filled.
  ///
  /// In en, this message translates to:
  /// **'Fill all three camera fields, or leave them all blank.'**
  String get equipmentErrorCameraIncomplete;

  /// Validation error for camera sensor dimensions.
  ///
  /// In en, this message translates to:
  /// **'Sensor width and height must be between 1 and 100 mm.'**
  String get equipmentErrorCameraSensor;

  /// Validation error for camera pixel size.
  ///
  /// In en, this message translates to:
  /// **'Pixel size must be between 0.5 and 50 µm.'**
  String get equipmentErrorCameraPixel;

  /// Preset name: unaided eye.
  ///
  /// In en, this message translates to:
  /// **'Naked eye'**
  String get presetNakedEye;

  /// Preset name: 7x50 binoculars.
  ///
  /// In en, this message translates to:
  /// **'7×50 binoculars'**
  String get presetBino7x50;

  /// Preset name: 10x50 binoculars.
  ///
  /// In en, this message translates to:
  /// **'10×50 binoculars'**
  String get presetBino10x50;

  /// Preset name: 70mm f/10 entry refractor.
  ///
  /// In en, this message translates to:
  /// **'70mm f/10 refractor'**
  String get presetRefractor70;

  /// Preset name: 80mm f/6 ED refractor.
  ///
  /// In en, this message translates to:
  /// **'80mm f/6 ED refractor'**
  String get presetRefractor80Ed;

  /// Preset name: 102mm f/7 ED refractor.
  ///
  /// In en, this message translates to:
  /// **'102mm f/7 ED refractor'**
  String get presetRefractor102Ed;

  /// Preset name: 130mm f/5 Newtonian reflector.
  ///
  /// In en, this message translates to:
  /// **'130mm f/5 Newtonian'**
  String get presetNewtonian130;

  /// Preset name: 6-inch Dobsonian.
  ///
  /// In en, this message translates to:
  /// **'150mm f/8 Dobsonian (6\")'**
  String get presetDobsonian150;

  /// Preset name: 8-inch Dobsonian.
  ///
  /// In en, this message translates to:
  /// **'200mm f/6 Dobsonian (8\")'**
  String get presetDobsonian200;

  /// Preset name: 8-inch Schmidt-Cassegrain.
  ///
  /// In en, this message translates to:
  /// **'203mm f/10 SCT (8\")'**
  String get presetSct203;

  /// Preset name: 10-inch Dobsonian.
  ///
  /// In en, this message translates to:
  /// **'254mm f/4.7 Dobsonian (10\")'**
  String get presetDobsonian254;

  /// Preset name: 50mm f/5 compact smart telescope.
  ///
  /// In en, this message translates to:
  /// **'50mm f/5 smart telescope'**
  String get presetSmart50;

  /// Heading for selecting beginner or advanced mode.
  ///
  /// In en, this message translates to:
  /// **'Experience level'**
  String get experienceHeading;

  /// Beginner experience level label.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get experienceBeginner;

  /// Description of beginner mode.
  ///
  /// In en, this message translates to:
  /// **'Plain-language directions, difficulty ratings, and essential times. You can switch to advanced mode anytime.'**
  String get experienceBeginnerDesc;

  /// Advanced experience level label.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get experienceAdvanced;

  /// Description of advanced mode.
  ///
  /// In en, this message translates to:
  /// **'Full coordinates, airmass, surface brightness, limiting magnitude margins, and scoring parameters.'**
  String get experienceAdvancedDesc;

  /// Title of the three-step setup wizard.
  ///
  /// In en, this message translates to:
  /// **'Setup wizard'**
  String get wizardTitle;

  /// Step counter in the setup wizard.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String wizardStepCounter(int current, int total);

  /// Setup wizard step 1 title.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get wizardStepLocation;

  /// Explanation for step 1 of the setup wizard.
  ///
  /// In en, this message translates to:
  /// **'Choose where you observe from so rise, set, twilight, and light-pollution figures match your sky.'**
  String get wizardStepLocationIntro;

  /// Label above the currently selected site in the wizard.
  ///
  /// In en, this message translates to:
  /// **'Current observing site'**
  String get wizardLocationCurrent;

  /// Button in wizard step 1 to add a new location.
  ///
  /// In en, this message translates to:
  /// **'Add a location'**
  String get wizardLocationAdd;

  /// Button in wizard step 1 to open the locations page.
  ///
  /// In en, this message translates to:
  /// **'Choose or edit locations'**
  String get wizardLocationManage;

  /// Setup wizard step 2 title.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get wizardStepEquipment;

  /// Explanation for step 2 of the setup wizard.
  ///
  /// In en, this message translates to:
  /// **'Pick a common instrument to start, or add your own. This filters out targets too faint for your aperture.'**
  String get wizardStepEquipmentIntro;

  /// Button in wizard step 2 to open the custom equipment editor.
  ///
  /// In en, this message translates to:
  /// **'Add custom equipment'**
  String get wizardEquipmentCustom;

  /// Setup wizard step 3 title.
  ///
  /// In en, this message translates to:
  /// **'Experience'**
  String get wizardStepExperience;

  /// Explanation for step 3 of the setup wizard.
  ///
  /// In en, this message translates to:
  /// **'Choose how much detail you want on the observing list. Both modes use the same calculations and can be switched anytime.'**
  String get wizardStepExperienceIntro;

  /// Button to return to the previous wizard step.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get wizardBack;

  /// Button to advance to the next wizard step.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get wizardNext;

  /// Primary button on the final wizard step.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get wizardFinish;

  /// Button to shift the observing plan to the previous evening.
  ///
  /// In en, this message translates to:
  /// **'Previous night'**
  String get tonightPrevNight;

  /// Button to shift the observing plan to the next evening.
  ///
  /// In en, this message translates to:
  /// **'Next night'**
  String get tonightNextNight;

  /// Button to jump back to tonight's observing plan.
  ///
  /// In en, this message translates to:
  /// **'Tonight'**
  String get tonightJumpTonight;

  /// Status message while the nightly plan is computing.
  ///
  /// In en, this message translates to:
  /// **'Calculating tonight’s sky…'**
  String get tonightCalculating;

  /// Error message when building the nightly plan fails.
  ///
  /// In en, this message translates to:
  /// **'Could not build the observing list. Check your location and try again.'**
  String get tonightLoadFailed;

  /// Button to retry building the nightly plan.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get tonightRetry;

  /// Empty-state heading when no observing site is saved yet.
  ///
  /// In en, this message translates to:
  /// **'Set your observing site to begin'**
  String get tonightSetupPromptTitle;

  /// Empty-state body when no observing site is saved yet.
  ///
  /// In en, this message translates to:
  /// **'Choose a location and instrument so Star Note can calculate twilight, sky darkness, and what you can actually see tonight.'**
  String get tonightSetupPromptBody;

  /// Label when no equipment profile is saved and naked-eye defaults are used.
  ///
  /// In en, this message translates to:
  /// **'Naked eye (default)'**
  String get tonightDefaultEquipment;

  /// Heading of the summary card at the top of the Tonight screen.
  ///
  /// In en, this message translates to:
  /// **'Tonight’s sky'**
  String get tonightSummaryHeading;

  /// Overall suitability rating for a dark, low-moon night.
  ///
  /// In en, this message translates to:
  /// **'Excellent night'**
  String get tonightSuitabilityExcellent;

  /// Overall suitability rating for a good observing night.
  ///
  /// In en, this message translates to:
  /// **'Good conditions'**
  String get tonightSuitabilityGood;

  /// Overall suitability rating for a moderate observing night.
  ///
  /// In en, this message translates to:
  /// **'Fair conditions'**
  String get tonightSuitabilityFair;

  /// Overall suitability rating for a bright or heavily moonlit night.
  ///
  /// In en, this message translates to:
  /// **'Challenging sky'**
  String get tonightSuitabilityPoor;

  /// Overall suitability rating during polar day.
  ///
  /// In en, this message translates to:
  /// **'No astronomical night'**
  String get tonightSuitabilityDaylight;

  /// Summary metric label for the darkest observing window.
  ///
  /// In en, this message translates to:
  /// **'Darkness'**
  String get tonightDarkWindow;

  /// Displayed when there is no dark period (polar day).
  ///
  /// In en, this message translates to:
  /// **'Sun stays up'**
  String get tonightDarkWindowNone;

  /// Summary metric label for lunar illumination.
  ///
  /// In en, this message translates to:
  /// **'Moon'**
  String get tonightMoonLabel;

  /// Moon illumination percentage while waxing.
  ///
  /// In en, this message translates to:
  /// **'{pct}% waxing'**
  String tonightMoonWaxing(int pct);

  /// Moon illumination percentage while waning.
  ///
  /// In en, this message translates to:
  /// **'{pct}% waning'**
  String tonightMoonWaning(int pct);

  /// Note when the Moon does not rise during the darkest window.
  ///
  /// In en, this message translates to:
  /// **'Below horizon during dark hours'**
  String get tonightMoonBelowDark;

  /// Summary metric label for site light pollution.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get tonightSkyLabel;

  /// Bortle dark-sky class label.
  ///
  /// In en, this message translates to:
  /// **'Bortle {bortle}'**
  String tonightSkyBortle(int bortle);

  /// Subheading for the top three recommended targets in the summary card.
  ///
  /// In en, this message translates to:
  /// **'Top picks'**
  String get tonightTopPicks;

  /// Shown when no targets reach the visibility threshold.
  ///
  /// In en, this message translates to:
  /// **'No targets clear the visibility threshold with the current setup.'**
  String get tonightTopPicksNone;

  /// Screen reader label for a top-pick target chip in the tonight summary card.
  ///
  /// In en, this message translates to:
  /// **'{designation} {name}, best at {time}, score {score}'**
  String tonightTopPickSemantics(
    String designation,
    String name,
    String time,
    String score,
  );

  /// Filter chip showing all target categories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tonightCategoryAll;

  /// Filter chip for planets and the Moon.
  ///
  /// In en, this message translates to:
  /// **'Solar System'**
  String get tonightCategoryPlanet;

  /// Filter chip for pinned comets and asteroids.
  ///
  /// In en, this message translates to:
  /// **'Comets & Asteroids'**
  String get tonightCategoryMinorBody;

  /// Compact solar safety warning shown on Tonight list rows for targets within 20 degrees of the Sun.
  ///
  /// In en, this message translates to:
  /// **'Near the Sun: aim only while the Sun is below the horizon, stop before sunrise, never sweep across the Sun'**
  String get tonightNearSunWarning;

  /// Filter chip for galaxies.
  ///
  /// In en, this message translates to:
  /// **'Galaxies'**
  String get tonightCategoryGalaxy;

  /// Filter chip for nebulae.
  ///
  /// In en, this message translates to:
  /// **'Nebulae'**
  String get tonightCategoryNebula;

  /// Filter chip for open and globular clusters.
  ///
  /// In en, this message translates to:
  /// **'Clusters'**
  String get tonightCategoryCluster;

  /// Filter chip for bright stars.
  ///
  /// In en, this message translates to:
  /// **'Stars'**
  String get tonightCategoryStar;

  /// Filter toggle keeping only targets visible with the current instrument.
  ///
  /// In en, this message translates to:
  /// **'Visible only'**
  String get tonightFilterVisibleOnly;

  /// Filter toggle showing all above-horizon targets including faint ones.
  ///
  /// In en, this message translates to:
  /// **'Include faint'**
  String get tonightFilterShowAll;

  /// Filter toggle leaving out targets already in the observing journal.
  ///
  /// In en, this message translates to:
  /// **'Hide logged'**
  String get tonightFilterHideLogged;

  /// How many targets of the current list are hidden because they are in the journal.
  ///
  /// In en, this message translates to:
  /// **'{count} logged hidden'**
  String tonightHiddenCount(int count);

  /// Empty state when hiding logged targets leaves nothing to show.
  ///
  /// In en, this message translates to:
  /// **'Everything in this list is already in your journal ({count} hidden).'**
  String tonightAllLoggedHidden(int count);

  /// Button that turns off hiding logged targets.
  ///
  /// In en, this message translates to:
  /// **'Show logged targets'**
  String get tonightShowLogged;

  /// Summary card message when hiding logged targets leaves no top pick.
  ///
  /// In en, this message translates to:
  /// **'No top picks left after hiding logged targets.'**
  String get tonightTopPicksAllLogged;

  /// Button opening the score weight sliders.
  ///
  /// In en, this message translates to:
  /// **'Score weights'**
  String get scoreWeightsButton;

  /// Same button when the weights differ from the default.
  ///
  /// In en, this message translates to:
  /// **'Score weights: custom'**
  String get scoreWeightsCustomButton;

  /// Title of the score weights page.
  ///
  /// In en, this message translates to:
  /// **'Score weights'**
  String get scoreWeightsTitle;

  /// Explains the sliders.
  ///
  /// In en, this message translates to:
  /// **'1 is the normal score, 0 ignores that part, 2 counts it twice. A target the model says you cannot see is never scored higher than normal. Beginner mode always uses the normal score.'**
  String get scoreWeightsIntro;

  /// Shown on the weights page when not default.
  ///
  /// In en, this message translates to:
  /// **'Scores are using your weights.'**
  String get scoreWeightsCustomNotice;

  /// Weight name.
  ///
  /// In en, this message translates to:
  /// **'Altitude and air mass'**
  String get scoreWeightAltitude;

  /// Weight explanation.
  ///
  /// In en, this message translates to:
  /// **'Penalty for targets low in the sky.'**
  String get scoreWeightAltitudeHelp;

  /// Weight name.
  ///
  /// In en, this message translates to:
  /// **'Sky brightness'**
  String get scoreWeightSky;

  /// Weight explanation.
  ///
  /// In en, this message translates to:
  /// **'Light pollution, moonlight and twilight.'**
  String get scoreWeightSkyHelp;

  /// Weight name.
  ///
  /// In en, this message translates to:
  /// **'Equipment capability'**
  String get scoreWeightEquipment;

  /// Weight explanation.
  ///
  /// In en, this message translates to:
  /// **'How easily your instrument shows the target under a dark sky.'**
  String get scoreWeightEquipmentHelp;

  /// Weight name.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get scoreWeightWeather;

  /// Weight explanation.
  ///
  /// In en, this message translates to:
  /// **'Cloud, transparency and seeing. Full overcast still scores 0.'**
  String get scoreWeightWeatherHelp;

  /// Weight name.
  ///
  /// In en, this message translates to:
  /// **'Prefer easy targets'**
  String get scoreWeightDifficulty;

  /// Weight explanation.
  ///
  /// In en, this message translates to:
  /// **'Lowers targets that are only just visible. 0 is off.'**
  String get scoreWeightDifficultyHelp;

  /// Button restoring the default weights.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get scoreWeightsReset;

  /// Label for the target sort control.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get tonightSortLabel;

  /// Sort option: scheduled observing order first.
  ///
  /// In en, this message translates to:
  /// **'Observing order'**
  String get tonightSortSchedule;

  /// Sort option: highest observability score first.
  ///
  /// In en, this message translates to:
  /// **'Observability'**
  String get tonightSortScore;

  /// Sort option: highest peak altitude first.
  ///
  /// In en, this message translates to:
  /// **'Highest altitude'**
  String get tonightSortAltitude;

  /// Sort option: brightest visual magnitude first.
  ///
  /// In en, this message translates to:
  /// **'Brightest'**
  String get tonightSortMagnitude;

  /// Sort option: earliest best observing time first.
  ///
  /// In en, this message translates to:
  /// **'Best time'**
  String get tonightSortBestTime;

  /// Count of targets currently matching the active filters.
  ///
  /// In en, this message translates to:
  /// **'{count} targets'**
  String tonightTargetCount(int count);

  /// Shown when the active filters yield an empty target list.
  ///
  /// In en, this message translates to:
  /// **'No targets match this filter. Try another category or include faint targets.'**
  String get tonightEmptyFilter;

  /// Badge showing the scheduled observing slot for a target.
  ///
  /// In en, this message translates to:
  /// **'Scheduled {window}'**
  String tonightScheduledSlot(String window);

  /// Time of best observability for a target.
  ///
  /// In en, this message translates to:
  /// **'Best {time}'**
  String tonightBestAt(String time);

  /// Time window during which a target is visible.
  ///
  /// In en, this message translates to:
  /// **'Visible {window}'**
  String tonightVisibleWindow(String window);

  /// Separator placed between multiple disjoint visible time spans for one target.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get tonightVisibleWindowSeparator;

  /// Appends the count of additional visible time spans when more than two disjoint intervals exist.
  ///
  /// In en, this message translates to:
  /// **'{windows} (+{count})'**
  String tonightVisibleWindowMore(String windows, int count);

  /// Plain-language sky direction and height in beginner mode.
  ///
  /// In en, this message translates to:
  /// **'Look {direction}, about {fists} fists high'**
  String tonightBeginnerDirection(String direction, int fists);

  /// Plain-language sky direction when target is very low.
  ///
  /// In en, this message translates to:
  /// **'Low toward {direction}, near the horizon'**
  String tonightBeginnerHorizon(String direction);

  /// Plain-language sky direction when target is near the zenith.
  ///
  /// In en, this message translates to:
  /// **'Nearly overhead ({direction})'**
  String tonightBeginnerOverhead(String direction);

  /// Beginner visibility verdict for high-scoring targets.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get tonightDifficultyEasy;

  /// Beginner visibility verdict for medium-scoring targets.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get tonightDifficultyModerate;

  /// Beginner visibility verdict for borderline targets.
  ///
  /// In en, this message translates to:
  /// **'Challenging'**
  String get tonightDifficultyHard;

  /// Beginner visibility verdict for targets below the visibility threshold.
  ///
  /// In en, this message translates to:
  /// **'Hard to see'**
  String get tonightDifficultyFaint;

  /// Limiting factor: target stays too low.
  ///
  /// In en, this message translates to:
  /// **'Low altitude'**
  String get tonightLimitingAltitude;

  /// Limiting factor: sky is still bright with twilight.
  ///
  /// In en, this message translates to:
  /// **'Bright twilight'**
  String get tonightLimitingTwilight;

  /// Limiting factor: scattered moonlight washes out the target.
  ///
  /// In en, this message translates to:
  /// **'Moonlight'**
  String get tonightLimitingMoonlight;

  /// Limiting factor: light pollution limits contrast.
  ///
  /// In en, this message translates to:
  /// **'Light pollution'**
  String get tonightLimitingSky;

  /// Limiting factor: target is too faint for the current instrument.
  ///
  /// In en, this message translates to:
  /// **'Needs larger aperture'**
  String get tonightLimitingAperture;

  /// Compass direction north.
  ///
  /// In en, this message translates to:
  /// **'north'**
  String get compassN;

  /// Compass direction northeast.
  ///
  /// In en, this message translates to:
  /// **'northeast'**
  String get compassNE;

  /// Compass direction east.
  ///
  /// In en, this message translates to:
  /// **'east'**
  String get compassE;

  /// Compass direction southeast.
  ///
  /// In en, this message translates to:
  /// **'southeast'**
  String get compassSE;

  /// Compass direction south.
  ///
  /// In en, this message translates to:
  /// **'south'**
  String get compassS;

  /// Compass direction southwest.
  ///
  /// In en, this message translates to:
  /// **'southwest'**
  String get compassSW;

  /// Compass direction west.
  ///
  /// In en, this message translates to:
  /// **'west'**
  String get compassW;

  /// Compass direction northwest.
  ///
  /// In en, this message translates to:
  /// **'northwest'**
  String get compassNW;

  /// Advanced-mode label for observability score.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get tonightAdvScore;

  /// Advanced-mode label for visual magnitude.
  ///
  /// In en, this message translates to:
  /// **'Mag'**
  String get tonightAdvMag;

  /// Advanced-mode label for surface brightness.
  ///
  /// In en, this message translates to:
  /// **'SB'**
  String get tonightAdvSb;

  /// Advanced-mode label for altitude and azimuth.
  ///
  /// In en, this message translates to:
  /// **'Alt / Az'**
  String get tonightAdvAltAz;

  /// Advanced-mode label for atmospheric airmass.
  ///
  /// In en, this message translates to:
  /// **'Airmass'**
  String get tonightAdvAirmass;

  /// Advanced-mode label for visibility margin in magnitudes.
  ///
  /// In en, this message translates to:
  /// **'Margin'**
  String get tonightAdvMargin;

  /// Advanced-mode label for local sky surface brightness.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get tonightAdvSky;

  /// Advanced-mode label for J2000 equatorial coordinates.
  ///
  /// In en, this message translates to:
  /// **'RA / Dec'**
  String get tonightAdvRaDec;

  /// Object subtype label for a galaxy.
  ///
  /// In en, this message translates to:
  /// **'Galaxy'**
  String get targetTypeGalaxy;

  /// Object subtype label for a galaxy pair.
  ///
  /// In en, this message translates to:
  /// **'Galaxy pair'**
  String get targetTypeGalaxyPair;

  /// Object subtype label for a galaxy group or triplet.
  ///
  /// In en, this message translates to:
  /// **'Galaxy group'**
  String get targetTypeGalaxyGroup;

  /// Object subtype label for an open star cluster.
  ///
  /// In en, this message translates to:
  /// **'Open cluster'**
  String get targetTypeOpenCluster;

  /// Object subtype label for a globular star cluster.
  ///
  /// In en, this message translates to:
  /// **'Globular cluster'**
  String get targetTypeGlobularCluster;

  /// Object subtype label for a planetary nebula.
  ///
  /// In en, this message translates to:
  /// **'Planetary nebula'**
  String get targetTypePlanetaryNebula;

  /// Object subtype label for an HII region or emission nebula.
  ///
  /// In en, this message translates to:
  /// **'Emission nebula'**
  String get targetTypeEmissionNebula;

  /// Object subtype label for a reflection nebula.
  ///
  /// In en, this message translates to:
  /// **'Reflection nebula'**
  String get targetTypeReflectionNebula;

  /// Object subtype label for a supernova remnant.
  ///
  /// In en, this message translates to:
  /// **'Supernova remnant'**
  String get targetTypeSupernovaRemnant;

  /// Object subtype label for a dark nebula.
  ///
  /// In en, this message translates to:
  /// **'Dark nebula'**
  String get targetTypeDarkNebula;

  /// Object subtype label for a star cluster embedded in nebulosity.
  ///
  /// In en, this message translates to:
  /// **'Cluster with nebulosity'**
  String get targetTypeClusterNebula;

  /// Generic object subtype label for a nebula.
  ///
  /// In en, this message translates to:
  /// **'Nebula'**
  String get targetTypeNebula;

  /// Object subtype label for an asterism.
  ///
  /// In en, this message translates to:
  /// **'Asterism'**
  String get targetTypeAsterism;

  /// Object subtype label for a star.
  ///
  /// In en, this message translates to:
  /// **'Bright star'**
  String get targetTypeStar;

  /// Object subtype label for a solar-system planet.
  ///
  /// In en, this message translates to:
  /// **'Planet'**
  String get targetTypePlanet;

  /// Object subtype label for Earth's Moon.
  ///
  /// In en, this message translates to:
  /// **'Moon'**
  String get targetTypeMoon;

  /// Section heading for the plain-language observing note on the target detail page.
  ///
  /// In en, this message translates to:
  /// **'Observing note'**
  String get targetDetailNoteHeading;

  /// Section heading for the single-target timeline and altitude curve.
  ///
  /// In en, this message translates to:
  /// **'Tonight’s visibility & altitude'**
  String get targetDetailTimelineHeading;

  /// Label for the target's horizon rise time.
  ///
  /// In en, this message translates to:
  /// **'Rises'**
  String get targetDetailRise;

  /// Label for the target's highest altitude (transit) time.
  ///
  /// In en, this message translates to:
  /// **'Culminates'**
  String get targetDetailTransit;

  /// Shown in the culmination cell when the target does not culminate during dark hours tonight.
  ///
  /// In en, this message translates to:
  /// **'Not tonight'**
  String get targetDetailTransitOutside;

  /// Label for the target's horizon set time.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get targetDetailSet;

  /// Shown when a circumpolar target stays above the horizon throughout the night.
  ///
  /// In en, this message translates to:
  /// **'Above horizon all night'**
  String get targetDetailAlwaysUp;

  /// Row label for all time spans when the target clears the visibility threshold.
  ///
  /// In en, this message translates to:
  /// **'Visible windows'**
  String get targetDetailVisibleWindows;

  /// Shown when the target has no time span clearing the visibility threshold.
  ///
  /// In en, this message translates to:
  /// **'Below threshold tonight'**
  String get targetDetailVisibleNone;

  /// Row label for the target's scheduled observing slot.
  ///
  /// In en, this message translates to:
  /// **'Scheduled slot'**
  String get targetDetailScheduled;

  /// Scheduled slot time range and dwell duration in minutes.
  ///
  /// In en, this message translates to:
  /// **'{window} · {minutes} min'**
  String targetDetailScheduledDetail(String window, int minutes);

  /// Section heading for beginner-mode observing details on the target detail page.
  ///
  /// In en, this message translates to:
  /// **'Observing details'**
  String get targetDetailConditionsHeading;

  /// Section heading for advanced-mode catalogue and sky parameters.
  ///
  /// In en, this message translates to:
  /// **'Catalogue & sky data'**
  String get targetDetailCatalogueHeading;

  /// Row label for sky direction at the effective observing time.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get targetDetailDirection;

  /// Row label for the target's highest altitude tonight.
  ///
  /// In en, this message translates to:
  /// **'Peak altitude'**
  String get targetDetailPeakAlt;

  /// Row label for the target's highest altitude during dark hours when it does not culminate at night.
  ///
  /// In en, this message translates to:
  /// **'Highest after dark'**
  String get targetDetailDarkPeakAlt;

  /// Row label for integrated visual magnitude.
  ///
  /// In en, this message translates to:
  /// **'Visual magnitude'**
  String get targetDetailMagnitude;

  /// Row label for mean surface brightness of an extended object.
  ///
  /// In en, this message translates to:
  /// **'Surface brightness'**
  String get targetDetailSurfaceBrightness;

  /// Row label for apparent angular dimensions.
  ///
  /// In en, this message translates to:
  /// **'Angular size'**
  String get targetDetailAngularSize;

  /// Row label for stellar spectral classification.
  ///
  /// In en, this message translates to:
  /// **'Spectral type'**
  String get targetDetailSpectralType;

  /// Row label for IAU constellation code.
  ///
  /// In en, this message translates to:
  /// **'Constellation'**
  String get targetDetailConstellation;

  /// Row label for the active observing instrument.
  ///
  /// In en, this message translates to:
  /// **'Active setup'**
  String get targetDetailEquipment;

  /// Row label for the observing site and dark-sky rating.
  ///
  /// In en, this message translates to:
  /// **'Site & sky'**
  String get targetDetailSiteSky;

  /// Row label for tonight's lunar conditions.
  ///
  /// In en, this message translates to:
  /// **'Moon tonight'**
  String get targetDetailMoon;

  /// Row label for the main limiting factor on observability.
  ///
  /// In en, this message translates to:
  /// **'Main constraint'**
  String get targetDetailLimiting;

  /// Shown when no single limiting factor degrades the target.
  ///
  /// In en, this message translates to:
  /// **'Clear of major limits'**
  String get targetDetailLimitingNone;

  /// Section heading for the hourly altitude, azimuth, airmass and score table.
  ///
  /// In en, this message translates to:
  /// **'Nightly ephemeris'**
  String get targetDetailHourlyHeading;

  /// Table column header: local time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get targetDetailColTime;

  /// Table column header: apparent altitude.
  ///
  /// In en, this message translates to:
  /// **'Alt'**
  String get targetDetailColAlt;

  /// Table column header: azimuth.
  ///
  /// In en, this message translates to:
  /// **'Az'**
  String get targetDetailColAz;

  /// Table column header: atmospheric airmass.
  ///
  /// In en, this message translates to:
  /// **'Airmass'**
  String get targetDetailColAirmass;

  /// Table column header: observability score.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get targetDetailColScore;

  /// Peak altitude with outstretched-fist height cue for beginner mode.
  ///
  /// In en, this message translates to:
  /// **'{deg} (about {fists} fists)'**
  String targetDetailPeakFists(String deg, int fists);

  /// Angular size accompanied by a full-Moon diameter comparison.
  ///
  /// In en, this message translates to:
  /// **'{size} (about {ratio}× full Moon)'**
  String targetDetailSizeMoonCompare(String size, String ratio);

  /// Observer note opening sentence for a scheduled target.
  ///
  /// In en, this message translates to:
  /// **'Scheduled for {window}; reaches {peakAlt} around {peakTime}, when the airmass is lowest.'**
  String targetNoteScheduled(String window, String peakAlt, String peakTime);

  /// Observer note opening sentence for a scheduled target that does not culminate during dark hours.
  ///
  /// In en, this message translates to:
  /// **'Scheduled for {window}; highest after dark at {peakTime} ({peakAlt}).'**
  String targetNoteScheduledDark(
    String window,
    String peakAlt,
    String peakTime,
  );

  /// Observer note opening sentence for an unscheduled visible target.
  ///
  /// In en, this message translates to:
  /// **'Best around {bestTime}, peaking at {peakAlt} near {peakTime}.'**
  String targetNoteBestTime(String bestTime, String peakAlt, String peakTime);

  /// Observer note opening sentence for an unscheduled visible target that does not culminate during dark hours.
  ///
  /// In en, this message translates to:
  /// **'Best around {bestTime}; highest after dark at {peakTime} ({peakAlt}).'**
  String targetNoteBestTimeDark(
    String bestTime,
    String peakAlt,
    String peakTime,
  );

  /// Observer note opening sentence for a target below the visibility threshold.
  ///
  /// In en, this message translates to:
  /// **'Peaks at {peakAlt} near {peakTime}, but remains below the visibility threshold for the current setup.'**
  String targetNoteFaint(String peakAlt, String peakTime);

  /// Observer note opening sentence for a below-threshold target that does not culminate during dark hours.
  ///
  /// In en, this message translates to:
  /// **'Highest after dark {peakAlt} at {peakTime}, but remains below the visibility threshold for the current setup.'**
  String targetNoteFaintDark(String peakAlt, String peakTime);

  /// Visual expectation note for planets.
  ///
  /// In en, this message translates to:
  /// **'Bright enough to hold steady magnification; let the optics reach ambient temperature for sharper detail.'**
  String get targetExpectPlanet;

  /// Visual expectation note for the Moon.
  ///
  /// In en, this message translates to:
  /// **'High-contrast surface detail along the terminator; lower magnification frames the full disc cleanly.'**
  String get targetExpectMoon;

  /// Visual expectation note for bright stars.
  ///
  /// In en, this message translates to:
  /// **'Clean point source; notice its colour tint and check focus against nearby field stars.'**
  String get targetExpectStar;

  /// Visual expectation note for high-scoring deep-sky objects.
  ///
  /// In en, this message translates to:
  /// **'Stands out clearly with the current setup; direct vision shows the core and main structure.'**
  String get targetExpectDsoEasy;

  /// Visual expectation note for moderate deep-sky objects.
  ///
  /// In en, this message translates to:
  /// **'Shows as a soft glow against the sky background; allow 15–20 minutes of dark adaptation and try averted vision.'**
  String get targetExpectDsoModerate;

  /// Visual expectation note for challenging deep-sky objects.
  ///
  /// In en, this message translates to:
  /// **'Near the detection limit; wait for peak altitude, shield stray light, and use averted vision.'**
  String get targetExpectDsoHard;

  /// Visual expectation note for targets below the visibility threshold.
  ///
  /// In en, this message translates to:
  /// **'Likely unresolved with the current instrument and sky; a darker site or larger aperture is needed.'**
  String get targetExpectBelowLimit;

  /// Calm explanation when low altitude is the main constraint.
  ///
  /// In en, this message translates to:
  /// **'Stays low in the sky, so thick atmosphere dims and blurs the view.'**
  String get targetLimitExplainAltitude;

  /// Calm explanation when twilight is the main constraint.
  ///
  /// In en, this message translates to:
  /// **'Highest while twilight still brightens the sky background.'**
  String get targetLimitExplainTwilight;

  /// Calm explanation when moonlight is the main constraint.
  ///
  /// In en, this message translates to:
  /// **'Scattered moonlight raises sky brightness and lowers contrast.'**
  String get targetLimitExplainMoonlight;

  /// Calm explanation when light pollution is the main constraint.
  ///
  /// In en, this message translates to:
  /// **'Local light pollution washes out faint outer structure.'**
  String get targetLimitExplainSky;

  /// Calm explanation when instrument aperture is the main constraint.
  ///
  /// In en, this message translates to:
  /// **'Fainter than the comfortable reach of the active aperture.'**
  String get targetLimitExplainAperture;

  /// One-line summary shown on a target card in the tonight list.
  ///
  /// In en, this message translates to:
  /// **'{type} · Peaks {peakAlt} at {peakTime}'**
  String targetCardSummary(String type, String peakAlt, String peakTime);

  /// One-line summary shown on a target card when the target does not culminate during dark hours.
  ///
  /// In en, this message translates to:
  /// **'{type} · Highest after dark {peakAlt} at {peakTime}'**
  String targetCardSummaryDark(String type, String peakAlt, String peakTime);

  /// One-line summary with angular size shown on a target card.
  ///
  /// In en, this message translates to:
  /// **'{type} · {size} · Peaks {peakAlt} at {peakTime}'**
  String targetCardSummarySize(
    String type,
    String size,
    String peakAlt,
    String peakTime,
  );

  /// One-line summary with angular size shown on a target card when the target does not culminate during dark hours.
  ///
  /// In en, this message translates to:
  /// **'{type} · {size} · Highest after dark {peakAlt} at {peakTime}'**
  String targetCardSummarySizeDark(
    String type,
    String size,
    String peakAlt,
    String peakTime,
  );

  /// Semantic hint for opening the target detail page from a list row.
  ///
  /// In en, this message translates to:
  /// **'View target details'**
  String get targetCardOpenTooltip;

  /// Title and navigation label for the display settings page (appearance, red-light mode, text size).
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get displayTitle;

  /// Tooltip for the quick red-light mode button when red-light mode is off.
  ///
  /// In en, this message translates to:
  /// **'Switch to red-light mode'**
  String get displayRedLightToggleOn;

  /// Tooltip for the quick red-light mode button when red-light mode is active.
  ///
  /// In en, this message translates to:
  /// **'Exit red-light mode'**
  String get displayRedLightToggleOff;

  /// Section heading for choosing night, day paper, or red-light appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get displayAppearanceHeading;

  /// Night appearance option name.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get displayAppearanceNight;

  /// Short description of the night appearance.
  ///
  /// In en, this message translates to:
  /// **'Warm paper text on near-black ink to reduce glare.'**
  String get displayAppearanceNightDesc;

  /// Daylight paper appearance option name.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get displayAppearanceDay;

  /// Short description of the daylight paper appearance.
  ///
  /// In en, this message translates to:
  /// **'Paper background for planning at a desk in daylight.'**
  String get displayAppearanceDayDesc;

  /// Red-light appearance option name.
  ///
  /// In en, this message translates to:
  /// **'Red light'**
  String get displayAppearanceRed;

  /// Short description of the red-light appearance.
  ///
  /// In en, this message translates to:
  /// **'Pure red on black with zero green or blue output to preserve dark adaptation.'**
  String get displayAppearanceRedDesc;

  /// Label for the red-light output brightness slider.
  ///
  /// In en, this message translates to:
  /// **'Red-light brightness'**
  String get displayRedBrightnessHeading;

  /// Formatted red-light brightness percentage.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String displayRedBrightnessValue(int percent);

  /// Quick preset label for dim red-light brightness (40%) at a dark-sky site.
  ///
  /// In en, this message translates to:
  /// **'Dark site'**
  String get displayRedBrightnessDarkSite;

  /// Quick preset label for medium red-light brightness (70%).
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get displayRedBrightnessMedium;

  /// Quick preset label for maximum red-light brightness (100%).
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get displayRedBrightnessFull;

  /// Field note explaining how red-light mode protects dark adaptation.
  ///
  /// In en, this message translates to:
  /// **'Every pixel is restricted to the red channel; maps and images are filtered to monochrome red. Lower this slider or your screen brightness if the display still feels bright at the eyepiece.'**
  String get displayRedLightNote;

  /// Section heading for the app language choice.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get displayLanguageHeading;

  /// Language option: follow the system language.
  ///
  /// In en, this message translates to:
  /// **'Same as this device'**
  String get displayLanguageSystem;

  /// Explains the follow-the-system language option.
  ///
  /// In en, this message translates to:
  /// **'Chinese if the device is set to Chinese, otherwise English.'**
  String get displayLanguageSystemDesc;

  /// This language's name in this language.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get displayLanguageOwnName;

  /// Section heading for observing text size presets.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get displayTextSizeHeading;

  /// Standard text size option (100%).
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get displayTextSizeStandard;

  /// Short description of standard text size.
  ///
  /// In en, this message translates to:
  /// **'Default notebook density (100%). Follows system text size.'**
  String get displayTextSizeStandardDesc;

  /// Large observing text size option (125%).
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get displayTextSizeLarge;

  /// Short description of large observing text size.
  ///
  /// In en, this message translates to:
  /// **'Observing mode (125%) for easier reading in the dark.'**
  String get displayTextSizeLargeDesc;

  /// Extra-large observing text size option (145%).
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get displayTextSizeExtraLarge;

  /// Short description of extra-large observing text size.
  ///
  /// In en, this message translates to:
  /// **'High legibility at the eyepiece (145%).'**
  String get displayTextSizeExtraLargeDesc;

  /// Section heading for the live typography and appearance preview block.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get displayPreviewHeading;

  /// Sample target name shown in the display settings preview.
  ///
  /// In en, this message translates to:
  /// **'Orion Nebula'**
  String get displayPreviewName;

  /// Sample time, altitude, and magnitude line shown in the display settings preview.
  ///
  /// In en, this message translates to:
  /// **'22:40 · 61° · mag 4.0'**
  String get displayPreviewFigures;

  /// Sample observing note shown in the display settings preview.
  ///
  /// In en, this message translates to:
  /// **'Best near 22:40 at 61° altitude. Look for the Trapezium at the core.'**
  String get displayPreviewNote;

  /// Banner shown when reading display settings from disk failed due to an I/O error.
  ///
  /// In en, this message translates to:
  /// **'Saved display settings could not be read. Changes made now will not be saved, so the existing file is not overwritten.'**
  String get displayReadFailed;

  /// Banner shown when writing display settings to disk failed.
  ///
  /// In en, this message translates to:
  /// **'Could not save display settings. Try again.'**
  String get displaySaveFailed;

  /// Banner shown when display settings cannot be persisted across runs.
  ///
  /// In en, this message translates to:
  /// **'This device did not provide a storage folder, so display changes will reset when you close the app.'**
  String get displaySessionOnly;

  /// Button in the location editor that fills coordinates from device GPS on Android.
  ///
  /// In en, this message translates to:
  /// **'Use current location'**
  String get gpsUseCurrent;

  /// Button label while waiting for a GPS fix.
  ///
  /// In en, this message translates to:
  /// **'Locating…'**
  String get gpsLocating;

  /// Title of the dialog shown before requesting Android location permission.
  ///
  /// In en, this message translates to:
  /// **'Location permission'**
  String get gpsRationaleTitle;

  /// Plain-language privacy and purpose explanation before requesting Android location permission.
  ///
  /// In en, this message translates to:
  /// **'Star Note reads your coordinates and elevation once when you tap this button so sky altitudes and twilight times match where you stand. Your location stays on this device, is never uploaded, and is never read in the background.'**
  String get gpsRationaleBody;

  /// Confirm button in the location permission rationale dialog.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get gpsRationaleContinue;

  /// Inline notice when the user denies location permission.
  ///
  /// In en, this message translates to:
  /// **'Location permission was not granted. You can try again, or enter coordinates by hand, search by place name, or pick on the map.'**
  String get gpsPermissionDenied;

  /// Inline notice when location permission is permanently denied.
  ///
  /// In en, this message translates to:
  /// **'Location permission is turned off in Android settings. Open app settings to allow it, or enter coordinates by hand, search by place name, or pick on the map.'**
  String get gpsPermissionPermanentlyDenied;

  /// Action button to open Android app settings when location permission is permanently denied.
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get gpsOpenAppSettings;

  /// Inline notice when Android location services are disabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are turned off on this device. Turn them on in settings to read GPS, or enter coordinates another way.'**
  String get gpsServiceDisabled;

  /// Action button to open Android location settings when GPS is disabled.
  ///
  /// In en, this message translates to:
  /// **'Open location settings'**
  String get gpsOpenLocationSettings;

  /// Inline notice when waiting for a GPS fix timed out.
  ///
  /// In en, this message translates to:
  /// **'Could not get a GPS fix in time. Move to an open sky and try again, or use place search or the map.'**
  String get gpsTimeout;

  /// Inline notice when device location is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not read the current location on this device. Enter coordinates by hand, search by place name, or pick on the map.'**
  String get gpsUnavailable;

  /// SnackBar shown after GPS fills precise coordinates and elevation.
  ///
  /// In en, this message translates to:
  /// **'Coordinates and elevation filled from GPS. Check them and name this site.'**
  String get gpsFilled;

  /// SnackBar shown after GPS fills precise coordinates without elevation.
  ///
  /// In en, this message translates to:
  /// **'Coordinates filled from GPS. Elevation was not reported; enter it if known.'**
  String get gpsFilledNoElevation;

  /// SnackBar shown after Android coarse location fills approximate coordinates and elevation.
  ///
  /// In en, this message translates to:
  /// **'Approximate coordinates and elevation filled. You can refine the position on the map.'**
  String get gpsFilledApproximate;

  /// SnackBar shown after Android coarse location fills approximate coordinates without elevation.
  ///
  /// In en, this message translates to:
  /// **'Approximate coordinates filled. Elevation was not reported; you can refine the position on the map.'**
  String get gpsFilledApproximateNoElevation;

  /// Short navigation label for the solar observing screen.
  ///
  /// In en, this message translates to:
  /// **'Solar'**
  String get solarNavLabel;

  /// AppBar title of the solar observing screen.
  ///
  /// In en, this message translates to:
  /// **'Solar observing'**
  String get solarPageTitle;

  /// Title of the mandatory first-entry solar safety notice.
  ///
  /// In en, this message translates to:
  /// **'Solar observing safety notice'**
  String get solarSafetyNoticeHeading;

  /// Opening paragraph of the mandatory solar safety notice.
  ///
  /// In en, this message translates to:
  /// **'Looking at the Sun through a telescope, binoculars, finderscope, or camera lens without a certified front-mounted solar filter causes immediate, permanent eye injury. The retina has no pain receptors, so damage is not felt when it happens.'**
  String get solarSafetyNoticeLead;

  /// First mandatory solar safety checklist item.
  ///
  /// In en, this message translates to:
  /// **'Mount a certified solar filter on the front (objective) end of every optical tube before pointing at the Sun. Visual observing requires ND 5.0 white-light film or glass, or a complete solar H-alpha system.'**
  String get solarSafetyRule1;

  /// Second mandatory solar safety checklist item.
  ///
  /// In en, this message translates to:
  /// **'Never use eyepiece-mounted \"SUN\" filters, sunglasses, smoked glass, exposed film, CDs, or uncertified DIY filters. Concentrated sunlight can shatter an eyepiece filter in seconds.'**
  String get solarSafetyRule2;

  /// Third mandatory solar safety checklist item.
  ///
  /// In en, this message translates to:
  /// **'Inspect the filter indoors or away from the Sun before every session for pinholes, scratches, cracks, or loose mounting. Discard and replace any damaged filter.'**
  String get solarSafetyRule3;

  /// Fourth mandatory solar safety checklist item.
  ///
  /// In en, this message translates to:
  /// **'Remove or cap finderscopes, guide scopes, and unused optical openings. Align on the Sun using the tube\'s shadow rather than looking along the tube.'**
  String get solarSafetyRule4;

  /// Fifth mandatory solar safety checklist item.
  ///
  /// In en, this message translates to:
  /// **'Never leave a solar telescope unattended, especially when children or bystanders are nearby. Nighttime deep-sky H-alpha filters are not solar filters; Ca-K (393.4 nm) is intended for camera imaging rather than visual viewing.'**
  String get solarSafetyRule5;

  /// Checkbox label required before entering the solar observing screen.
  ///
  /// In en, this message translates to:
  /// **'I have read and understood these solar observing safety requirements.'**
  String get solarSafetyCheckboxLabel;

  /// Primary button confirming the solar safety notice.
  ///
  /// In en, this message translates to:
  /// **'Confirm and continue'**
  String get solarSafetyConfirmButton;

  /// Button opening the offline solar-safety tutorial.
  ///
  /// In en, this message translates to:
  /// **'Read Solar Safety Guide'**
  String get solarSafetyOpenGuide;

  /// AppBar title of the offline solar safety guide reader.
  ///
  /// In en, this message translates to:
  /// **'Solar safety guide'**
  String get solarSafetyGuideTitle;

  /// Error text when loading the solar-safety tutorial fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load the offline solar safety guide.'**
  String get solarSafetyGuideLoadError;

  /// Notice shown if persisting solar_safety.json fails.
  ///
  /// In en, this message translates to:
  /// **'Could not save your confirmation on this device. Your confirmation applies for this session.'**
  String get solarSafetySaveError;

  /// Section heading for daytime solar altitude and optimal observing span.
  ///
  /// In en, this message translates to:
  /// **'Daytime solar window'**
  String get solarDaytimeHeading;

  /// Daylight condition badge when the Sun rises above 20 degrees.
  ///
  /// In en, this message translates to:
  /// **'Good solar altitude'**
  String get solarDaylightNormal;

  /// Daylight condition badge when the Sun rises but stays below 20 degrees.
  ///
  /// In en, this message translates to:
  /// **'Low Sun all day'**
  String get solarDaylightLowSun;

  /// Daylight condition badge when the Sun never sets.
  ///
  /// In en, this message translates to:
  /// **'Polar day'**
  String get solarDaylightPolarDay;

  /// Daylight condition badge when the Sun stays below the horizon all day.
  ///
  /// In en, this message translates to:
  /// **'Polar night'**
  String get solarDaylightPolarNight;

  /// Metric label for sunrise time.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get solarMetricSunrise;

  /// Metric label for solar upper culmination.
  ///
  /// In en, this message translates to:
  /// **'Solar noon'**
  String get solarMetricNoon;

  /// Metric label for sunset time.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get solarMetricSunset;

  /// Metric label for the observing window with solar altitude at or above 20 degrees.
  ///
  /// In en, this message translates to:
  /// **'Above 20° window'**
  String get solarMetricOptimal;

  /// Detail text under solar noon showing maximum altitude.
  ///
  /// In en, this message translates to:
  /// **'Peak {alt}'**
  String solarMetricPeakAlt(String alt);

  /// Shown when a solar metric (sunrise, sunset, or optimal window) does not occur today.
  ///
  /// In en, this message translates to:
  /// **'None today'**
  String get solarMetricNoneToday;

  /// Summary line describing the >20 degree optimal solar observing window.
  ///
  /// In en, this message translates to:
  /// **'Sun stays at or above 20° for {duration}, reducing atmospheric dispersion and improving daytime seeing.'**
  String solarOptimalSummary(String duration);

  /// Summary line when the Sun stays below 20 degrees all day.
  ///
  /// In en, this message translates to:
  /// **'Peak altitude reaches {alt}, below the 20° seeing threshold. Expect stronger atmospheric shimmer.'**
  String solarLowSunSummary(String alt);

  /// Summary line during polar night.
  ///
  /// In en, this message translates to:
  /// **'The Sun remains below the horizon for this entire local day.'**
  String get solarPolarNightSummary;

  /// Label on the 20 degree reference line in the solar altitude chart.
  ///
  /// In en, this message translates to:
  /// **'20° optimal'**
  String get solarChartThresholdLabel;

  /// Section heading for the filter safety gate and solar observation targets.
  ///
  /// In en, this message translates to:
  /// **'Solar filter & observing targets'**
  String get solarFilterGateHeading;

  /// Signal warning title when no equipment profile exists.
  ///
  /// In en, this message translates to:
  /// **'No equipment profile configured'**
  String get solarBlockedNoEquipmentTitle;

  /// Signal warning title when the active equipment profile has no certified solar filter.
  ///
  /// In en, this message translates to:
  /// **'No certified solar filter configured'**
  String get solarBlockedNoFilterTitle;

  /// Signal warning body explaining why telescope solar recommendations are hidden.
  ///
  /// In en, this message translates to:
  /// **'Telescope solar recommendations are hidden until your active equipment profile lists a certified solar filter (white-light ND 5.0, solar H-alpha, or solar Ca-K). Without one, observe indirectly by pinhole projection or view live observatory imagery below.'**
  String get solarBlockedBody;

  /// Explicit warning when a profile has a nighttime H-alpha filter without a certified solar H-alpha filter.
  ///
  /// In en, this message translates to:
  /// **'Your profile includes a nighttime deep-sky H-alpha filter. That filter is NOT a solar filter and transmits dangerous heat and light; never point it at the Sun.'**
  String get solarNightHAlphaWarning;

  /// Button opening the equipment screen to add a certified solar filter.
  ///
  /// In en, this message translates to:
  /// **'Configure equipment'**
  String get solarOpenEquipment;

  /// Label above the active profile's certified solar filters.
  ///
  /// In en, this message translates to:
  /// **'Certified solar filters'**
  String get solarActiveFiltersLabel;

  /// Badge marking a Ca-K solar target as camera imaging only, not visual.
  ///
  /// In en, this message translates to:
  /// **'Camera imaging only'**
  String get solarImagingOnlyBadge;

  /// Explanatory note for Ca-K imaging-only solar targets.
  ///
  /// In en, this message translates to:
  /// **'Ca-K (393.4 nm) sits near ultraviolet where the eye has little sensitivity. Use with a camera only, not visual eyepieces.'**
  String get solarImagingOnlyNote;

  /// Solar white-light feature: sunspots.
  ///
  /// In en, this message translates to:
  /// **'Sunspots'**
  String get solarFeatureSunspots;

  /// Observing note for sunspots.
  ///
  /// In en, this message translates to:
  /// **'Dark umbrae and fibrous penumbrae in active regions on the photosphere.'**
  String get solarFeatureSunspotsNote;

  /// Solar white-light feature: faculae.
  ///
  /// In en, this message translates to:
  /// **'Faculae'**
  String get solarFeatureFaculae;

  /// Observing note for faculae.
  ///
  /// In en, this message translates to:
  /// **'Bright magnetic patches easiest to trace near the darkened solar limb.'**
  String get solarFeatureFaculaeNote;

  /// Solar white-light feature: granulation.
  ///
  /// In en, this message translates to:
  /// **'Granulation'**
  String get solarFeatureGranulation;

  /// Observing note for granulation.
  ///
  /// In en, this message translates to:
  /// **'Fine convection cells across the disc; needs steady morning seeing and medium power.'**
  String get solarFeatureGranulationNote;

  /// Solar white-light feature: limb darkening.
  ///
  /// In en, this message translates to:
  /// **'Limb darkening'**
  String get solarFeatureLimbDarkening;

  /// Observing note for limb darkening.
  ///
  /// In en, this message translates to:
  /// **'Gradual drop in photospheric brightness toward the edge of the disc.'**
  String get solarFeatureLimbDarkeningNote;

  /// Solar H-alpha feature: prominences.
  ///
  /// In en, this message translates to:
  /// **'Prominences'**
  String get solarFeatureProminences;

  /// Observing note for prominences.
  ///
  /// In en, this message translates to:
  /// **'Plasma loops and pillars projecting beyond the limb in 656.3 nm H-alpha.'**
  String get solarFeatureProminencesNote;

  /// Solar H-alpha feature: filaments.
  ///
  /// In en, this message translates to:
  /// **'Filaments'**
  String get solarFeatureFilaments;

  /// Observing note for filaments.
  ///
  /// In en, this message translates to:
  /// **'Dark ribbon-like prominences seen in absorption against the chromosphere.'**
  String get solarFeatureFilamentsNote;

  /// Solar H-alpha feature: plages.
  ///
  /// In en, this message translates to:
  /// **'Plages'**
  String get solarFeaturePlages;

  /// Observing note for plages.
  ///
  /// In en, this message translates to:
  /// **'Bright chromospheric regions surrounding active sunspot groups.'**
  String get solarFeaturePlagesNote;

  /// Solar H-alpha feature: spicules.
  ///
  /// In en, this message translates to:
  /// **'Spicules'**
  String get solarFeatureSpicules;

  /// Observing note for spicules.
  ///
  /// In en, this message translates to:
  /// **'Fine vertical jets along the limb, visible at higher magnification in steady seeing.'**
  String get solarFeatureSpiculesNote;

  /// Solar H-alpha feature: solar flares.
  ///
  /// In en, this message translates to:
  /// **'Solar flares'**
  String get solarFeatureFlares;

  /// Observing note for solar flares.
  ///
  /// In en, this message translates to:
  /// **'Sudden localized brightenings inside magnetically complex active regions.'**
  String get solarFeatureFlaresNote;

  /// Solar Ca-K feature: chromospheric network.
  ///
  /// In en, this message translates to:
  /// **'Chromospheric network'**
  String get solarFeatureChromosphericNetwork;

  /// Observing note for chromospheric network.
  ///
  /// In en, this message translates to:
  /// **'Cellular magnetic web across the lower chromosphere at 393.4 nm; capture with a monochrome camera.'**
  String get solarFeatureChromosphericNetworkNote;

  /// Solar Ca-K feature: calcium plages.
  ///
  /// In en, this message translates to:
  /// **'Calcium plages'**
  String get solarFeatureCalciumPlages;

  /// Observing note for calcium plages.
  ///
  /// In en, this message translates to:
  /// **'High-contrast bright fields around active regions; capture with a camera.'**
  String get solarFeatureCalciumPlagesNote;

  /// Solar Ca-K feature: active region brightening.
  ///
  /// In en, this message translates to:
  /// **'Active region brightening'**
  String get solarFeatureActiveRegionBrightening;

  /// Observing note for active region brightening.
  ///
  /// In en, this message translates to:
  /// **'Compact Ca-K brightenings tracing emerging flux; capture with a camera.'**
  String get solarFeatureActiveRegionBrighteningNote;

  /// Section heading for NOAA SWPC real-time solar activity.
  ///
  /// In en, this message translates to:
  /// **'Real-time solar activity'**
  String get solarActivityHeading;

  /// Button label to refresh live solar activity and imagery.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get solarRefreshAction;

  /// Status tag when solar data was freshly fetched.
  ///
  /// In en, this message translates to:
  /// **'Live · {time}'**
  String solarSourceLive(String time);

  /// Status tag when solar data is served from a fresh local cache.
  ///
  /// In en, this message translates to:
  /// **'Cached · {time}'**
  String solarSourceCached(String time);

  /// Status tag when offline and showing older cached solar data.
  ///
  /// In en, this message translates to:
  /// **'Offline · cached {time}'**
  String solarSourceStaleCache(String time);

  /// Status tag when offline with no local cache.
  ///
  /// In en, this message translates to:
  /// **'Offline · no cached data'**
  String get solarSourceUnavailable;

  /// Notice when only one of the two NOAA SWPC feeds succeeded.
  ///
  /// In en, this message translates to:
  /// **'One NOAA SWPC feed did not respond; showing available data from the remaining feed.'**
  String get solarActivityPartialNotice;

  /// Placeholder text when solar activity data is offline and uncached.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach NOAA SWPC right now and no local snapshot is cached. Connect to refresh sunspot counts, active regions, and GOES X-ray flare status.'**
  String get solarActivityOfflineBody;

  /// Metric label for Wolf relative sunspot number.
  ///
  /// In en, this message translates to:
  /// **'Sunspot number'**
  String get solarMetricSunspotNumber;

  /// Metric label for total individual sunspots.
  ///
  /// In en, this message translates to:
  /// **'Total spots'**
  String get solarMetricTotalSpots;

  /// Metric label for NOAA active region count.
  ///
  /// In en, this message translates to:
  /// **'Active regions'**
  String get solarMetricActiveRegions;

  /// Metric label for latest GOES X-ray flare.
  ///
  /// In en, this message translates to:
  /// **'Latest GOES flare'**
  String get solarMetricLatestFlare;

  /// Shown when no recent GOES X-ray flare is reported.
  ///
  /// In en, this message translates to:
  /// **'None reported'**
  String get solarNoRecentFlare;

  /// Subheading for the active regions table.
  ///
  /// In en, this message translates to:
  /// **'NOAA active regions'**
  String get solarRegionsTableHeading;

  /// Shown when NOAA reports zero active regions.
  ///
  /// In en, this message translates to:
  /// **'No numbered active regions reported on the solar disc.'**
  String get solarRegionsEmpty;

  /// Table column header: NOAA active region number.
  ///
  /// In en, this message translates to:
  /// **'AR'**
  String get solarColRegion;

  /// Table column header: heliographic coordinates.
  ///
  /// In en, this message translates to:
  /// **'Pos'**
  String get solarColLocation;

  /// Table column header: sunspot group area.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get solarColArea;

  /// Table column header: spot count.
  ///
  /// In en, this message translates to:
  /// **'Spots'**
  String get solarColSpots;

  /// Table column header: Mount Wilson magnetic class.
  ///
  /// In en, this message translates to:
  /// **'Mag'**
  String get solarColMagClass;

  /// Table column header: 24-hour C/M/X flare probabilities.
  ///
  /// In en, this message translates to:
  /// **'C / M / X'**
  String get solarColFlareProb;

  /// Section heading for SDO and GONG reference solar imagery.
  ///
  /// In en, this message translates to:
  /// **'SDO & GONG reference imagery'**
  String get solarImageryHeading;

  /// Reference imagery channel label: SDO HMI white-light continuum.
  ///
  /// In en, this message translates to:
  /// **'White-light'**
  String get solarImageryChannelWhiteLight;

  /// Reference imagery channel label: NSO GONG H-alpha.
  ///
  /// In en, this message translates to:
  /// **'GONG Hα'**
  String get solarImageryChannelHAlpha;

  /// Reference imagery channel label: SDO AIA 304 Angstrom.
  ///
  /// In en, this message translates to:
  /// **'AIA 304 Å'**
  String get solarImageryChannelAia304;

  /// Reference imagery channel label: SDO AIA 1600 Angstrom.
  ///
  /// In en, this message translates to:
  /// **'AIA 1600 Å'**
  String get solarImageryChannelAia1600;

  /// Reference imagery channel label: SDO AIA 171 Angstrom.
  ///
  /// In en, this message translates to:
  /// **'AIA 171 Å'**
  String get solarImageryChannelAia171;

  /// Reference imagery channel label: SDO HMI magnetogram.
  ///
  /// In en, this message translates to:
  /// **'Magnetogram'**
  String get solarImageryChannelMagnetogram;

  /// Placeholder text when a reference solar image cannot be loaded offline.
  ///
  /// In en, this message translates to:
  /// **'Reference image unavailable offline. Tap Refresh when connected to download and cache it.'**
  String get solarImageryOfflineBody;

  /// Attribution caption below a SDO/GONG reference image.
  ///
  /// In en, this message translates to:
  /// **'Source: {observatory}'**
  String solarImageryAttribution(String observatory);

  /// Section heading for offline-computed solar eclipses and planetary transits.
  ///
  /// In en, this message translates to:
  /// **'Upcoming solar events'**
  String get solarEventsHeading;

  /// Subheading for local solar eclipses visible from the active observing site.
  ///
  /// In en, this message translates to:
  /// **'Visible from this site'**
  String get solarEventsLocalEclipses;

  /// Subheading for upcoming global solar eclipses.
  ///
  /// In en, this message translates to:
  /// **'Global solar eclipses'**
  String get solarEventsGlobalEclipses;

  /// Subheading for upcoming Mercury and Venus transits.
  ///
  /// In en, this message translates to:
  /// **'Planetary transits'**
  String get solarEventsTransits;

  /// Shown when no local solar eclipse occurs within the search horizon.
  ///
  /// In en, this message translates to:
  /// **'No solar eclipse visible from this site within the next 10 years.'**
  String get solarEventsNoLocal;

  /// Brief safety reminder below upcoming solar events.
  ///
  /// In en, this message translates to:
  /// **'Use a certified solar filter for the whole of every partial or annular eclipse and every planetary transit. During a total eclipse, remove the filter only during totality (second to third contact). The partial phases before and after still need the filter, so put it back on before the Sun\'s edge reappears.'**
  String get solarEventsSafetyNote;

  /// Solar eclipse kind: partial.
  ///
  /// In en, this message translates to:
  /// **'Partial eclipse'**
  String get solarEclipsePartial;

  /// Solar eclipse kind: annular.
  ///
  /// In en, this message translates to:
  /// **'Annular eclipse'**
  String get solarEclipseAnnular;

  /// Solar eclipse kind: total.
  ///
  /// In en, this message translates to:
  /// **'Total eclipse'**
  String get solarEclipseTotal;

  /// Local eclipse metrics: obscuration percentage and solar altitude at peak.
  ///
  /// In en, this message translates to:
  /// **'{percent}% covered · peak {alt}'**
  String solarEclipseObscuration(String percent, String alt);

  /// Row title for a planetary transit across the Sun.
  ///
  /// In en, this message translates to:
  /// **'Transit of {planet}'**
  String solarTransitTitle(String planet);

  /// Detail line for a planetary transit.
  ///
  /// In en, this message translates to:
  /// **'Peak {time} · {duration} · min sep {sep}'**
  String solarTransitDetail(String time, String duration, String sep);

  /// Prompt shown on the solar page when no observing site is selected.
  ///
  /// In en, this message translates to:
  /// **'Select or add an observing site to calculate daytime solar altitude and local eclipses.'**
  String get solarNoSitePrompt;

  /// Button resetting the solar page date to today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get solarDateToday;

  /// Tooltip for shifting the solar page date back one day.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get solarDatePrev;

  /// Tooltip for shifting the solar page date forward one day.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get solarDateNext;

  /// Localized duration with both hours and minutes on the solar page.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String solarDurationHm(int hours, int minutes);

  /// Localized duration in whole hours on the solar page.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String solarDurationH(int hours);

  /// Localized duration in minutes on the solar page.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String solarDurationM(int minutes);

  /// Short navigation label for the spectroscopy screen.
  ///
  /// In en, this message translates to:
  /// **'Spectrum'**
  String get spectrumNavLabel;

  /// AppBar title for the spectroscopy observing screen.
  ///
  /// In en, this message translates to:
  /// **'Spectroscopy'**
  String get spectrumPageTitle;

  /// Loading label while the nightly spectrum plan is computing.
  ///
  /// In en, this message translates to:
  /// **'Calculating tonight’s spectroscopy list…'**
  String get spectrumCalculating;

  /// Inline loading label shown in the date bar while switching to another night.
  ///
  /// In en, this message translates to:
  /// **'Calculating the spectroscopy list for this night…'**
  String get spectrumCalculatingNight;

  /// Error message when building the spectrum plan fails.
  ///
  /// In en, this message translates to:
  /// **'Could not build the spectroscopy list. Check your location and try again.'**
  String get spectrumLoadFailed;

  /// Prompt shown on the spectroscopy page when no site is selected.
  ///
  /// In en, this message translates to:
  /// **'Choose or add an observing site to plan tonight’s spectral targets and A0V calibration stars.'**
  String get spectrumNoSitePrompt;

  /// Shown on the spectroscopy page during polar day.
  ///
  /// In en, this message translates to:
  /// **'The Sun stays above the horizon all day on this date (midnight sun), so there is no dark window for stellar spectroscopy.'**
  String get spectrumPolarDayNotice;

  /// Banner title when the active equipment profile has no spectrograph configured.
  ///
  /// In en, this message translates to:
  /// **'Estimated with an entry-level transmission grating (R ≈ 100)'**
  String get spectrumDefaultGratingTitle;

  /// Banner explanation when no spectrograph is configured on a telescope or binocular profile.
  ///
  /// In en, this message translates to:
  /// **'Your active equipment profile has no spectrograph set. Limiting magnitudes and extended-nebula filters are estimated for a Star Analyser-class grating; add your spectrograph in Equipment for accurate reach.'**
  String get spectrumDefaultGratingBody;

  /// Banner explanation when neither telescope aperture nor spectrograph is configured.
  ///
  /// In en, this message translates to:
  /// **'No telescope or spectrograph is set on your active profile. Reach is estimated for an 80 mm scope with an entry-level transmission grating (R ≈ 100). Configure your gear in Equipment to refine this list.'**
  String get spectrumDefaultGratingAndApertureBody;

  /// Button in the default-grating notice banner to open Equipment settings.
  ///
  /// In en, this message translates to:
  /// **'Equipment settings'**
  String get spectrumOpenEquipment;

  /// Heading for the spectroscopy summary ledger.
  ///
  /// In en, this message translates to:
  /// **'Spectroscopic reach'**
  String get spectrumSummaryHeading;

  /// Plain-language explanation of spectroscopic limiting magnitude in beginner mode.
  ///
  /// In en, this message translates to:
  /// **'Dispersion spreads starlight across many pixels, so spectroscopic reach is several magnitudes brighter than visual or imaging limits.'**
  String get spectrumSummaryBeginnerNote;

  /// Summary metric label for effective aperture and resolving power.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get spectrumMetricSetup;

  /// Effective aperture in mm and approximate resolving power R.
  ///
  /// In en, this message translates to:
  /// **'{aperture} mm · R ≈ {r}'**
  String spectrumSetupValue(int aperture, String r);

  /// Summary metric label for zenith stellar continuum limiting magnitude.
  ///
  /// In en, this message translates to:
  /// **'Continuum limit'**
  String get spectrumMetricContinuumLimit;

  /// Summary metric label for zenith emission-line nebula limiting magnitude.
  ///
  /// In en, this message translates to:
  /// **'Emission limit'**
  String get spectrumMetricEmissionLimit;

  /// Summary metric label for how many MK spectral classes are reachable tonight.
  ///
  /// In en, this message translates to:
  /// **'OBAFGKM'**
  String get spectrumMetricTourCoverage;

  /// Number of observable MK classes out of 7.
  ///
  /// In en, this message translates to:
  /// **'{count} / 7'**
  String spectrumTourCoverageValue(int count);

  /// Footnote showing how many curated targets were filtered out for the current setup and night.
  ///
  /// In en, this message translates to:
  /// **'{count} catalogue targets hidden (below 15°, too faint, or too extended for a slitless grating).'**
  String spectrumFilteredOutNote(int count);

  /// Filter chip showing all spectroscopy sections.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get spectrumFilterAll;

  /// Filter chip showing only the OBAFGKM spectral-type tour.
  ///
  /// In en, this message translates to:
  /// **'OBAFGKM'**
  String get spectrumFilterTour;

  /// Filter chip showing only special spectral stars.
  ///
  /// In en, this message translates to:
  /// **'Special stars'**
  String get spectrumFilterSpecial;

  /// Spectrum target category.
  ///
  /// In en, this message translates to:
  /// **'Planet'**
  String get spectrumCategoryPlanet;

  /// Spectrum target category.
  ///
  /// In en, this message translates to:
  /// **'Moonlight'**
  String get spectrumCategoryMoonlight;

  /// Section filter chip.
  ///
  /// In en, this message translates to:
  /// **'Planets & Moon'**
  String get spectrumFilterPlanets;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Planets and moonlight'**
  String get spectrumSectionPlanetsTitle;

  /// Section explanation with a solar safety warning.
  ///
  /// In en, this message translates to:
  /// **'Reflected sunlight. The Sun itself is not listed: never point a grating or spectrograph at it without a proper solar filter.'**
  String get spectrumSectionPlanetsSubtitle;

  /// Observing note for Jupiter and Saturn.
  ///
  /// In en, this message translates to:
  /// **'Sunlight reflected by the cloud tops. Compare it with a solar-type spectrum and look for methane near 619 and 727 nm. 727 nm is at the red edge of this chart; an even stronger band at 890 nm lies beyond it.'**
  String get spectrumNoteGasGiant;

  /// Observing note for Uranus and Neptune.
  ///
  /// In en, this message translates to:
  /// **'Deep methane bands cut into the reflected sunlight, mostly in the red, which is why this planet looks blue-green. The disk is faint, so expose longer.'**
  String get spectrumNoteIceGiant;

  /// Observing note for moonlight.
  ///
  /// In en, this message translates to:
  /// **'Moonlight is reflected sunlight, so you see the Sun\'s absorption lines: Ca II, the G band, Mg b and Na D. A safe way to record the solar spectrum at night.'**
  String get spectrumNoteMoonlight;

  /// Why a planet or the Moon is not listed.
  ///
  /// In en, this message translates to:
  /// **'{name}: not high enough while the Sun is down tonight.'**
  String spectrumSkippedLow(String name);

  /// Why a planet is not listed.
  ///
  /// In en, this message translates to:
  /// **'{name}: too faint for this setup.'**
  String spectrumSkippedFaint(String name);

  /// Why the Moon is not listed.
  ///
  /// In en, this message translates to:
  /// **'{name}: too wide for a slitless grating; a slit spectrograph is needed.'**
  String spectrumSkippedLarge(String name);

  /// Filter chip showing only emission-line nebulae.
  ///
  /// In en, this message translates to:
  /// **'Emission nebulae'**
  String get spectrumFilterEmission;

  /// Section heading for the O-through-M spectral sequence tour.
  ///
  /// In en, this message translates to:
  /// **'OBAFGKM spectral-type tour'**
  String get spectrumSectionTourTitle;

  /// Subtitle explaining the OBAFGKM tour in beginner mode.
  ///
  /// In en, this message translates to:
  /// **'One bright, high-altitude star for each temperature class from hot O to cool M.'**
  String get spectrumSectionTourSubtitle;

  /// Note listing MK spectral classes with no feasible target tonight.
  ///
  /// In en, this message translates to:
  /// **'No feasible representative tonight (below 15° or beyond your setup\'s reach): {classes}'**
  String spectrumMissingClasses(String classes);

  /// Section heading for Be, Carbon, Wolf-Rayet, and M-type stars.
  ///
  /// In en, this message translates to:
  /// **'Special spectral stars'**
  String get spectrumSectionSpecialTitle;

  /// Subtitle explaining special spectral stars in beginner mode.
  ///
  /// In en, this message translates to:
  /// **'Emission disks, carbon Swan bands, Wolf-Rayet winds, and deep TiO bands.'**
  String get spectrumSectionSpecialSubtitle;

  /// Section heading for planetary nebulae and H II regions.
  ///
  /// In en, this message translates to:
  /// **'Emission-line targets'**
  String get spectrumSectionEmissionTitle;

  /// Subtitle explaining emission-line nebulae in beginner mode.
  ///
  /// In en, this message translates to:
  /// **'Gaseous nebulae shining in discrete [O III] and hydrogen Balmer lines.'**
  String get spectrumSectionEmissionSubtitle;

  /// Empty-state message for a spectroscopy section.
  ///
  /// In en, this message translates to:
  /// **'No targets in this group meet altitude and equipment limits tonight.'**
  String get spectrumSectionEmpty;

  /// Note shown in the emission-line section when using a slitless transmission grating.
  ///
  /// In en, this message translates to:
  /// **'Extended nebulae larger than 2′ overlap in slitless gratings; switch to a slit spectrograph (R ≈ 1000+) to include diffuse H II regions.'**
  String get spectrumEmissionSlitlessNote;

  /// Category label for OBAFGKM tour stars.
  ///
  /// In en, this message translates to:
  /// **'OBAFGKM tour'**
  String get spectrumCategoryTour;

  /// Category label for Be emission-line stars.
  ///
  /// In en, this message translates to:
  /// **'Be star'**
  String get spectrumCategoryBeStar;

  /// Category label for carbon stars.
  ///
  /// In en, this message translates to:
  /// **'Carbon star'**
  String get spectrumCategoryCarbonStar;

  /// Category label for Wolf-Rayet stars.
  ///
  /// In en, this message translates to:
  /// **'Wolf-Rayet'**
  String get spectrumCategoryWolfRayet;

  /// Category label for M-type giants and supergiants.
  ///
  /// In en, this message translates to:
  /// **'M-type star'**
  String get spectrumCategoryMType;

  /// Category label for planetary nebulae.
  ///
  /// In en, this message translates to:
  /// **'Planetary nebula'**
  String get spectrumCategoryPlanetaryNebula;

  /// Category label for diffuse H II emission nebulae.
  ///
  /// In en, this message translates to:
  /// **'H II region'**
  String get spectrumCategoryHiiRegion;

  /// Compact best observing time and altitude on a spectrum row.
  ///
  /// In en, this message translates to:
  /// **'Best {time} · {alt}'**
  String spectrumBestWindowLabel(String time, String alt);

  /// Compact A0V calibration standard line on a spectrum row.
  ///
  /// In en, this message translates to:
  /// **'A0V std: {name} · Δalt {deltaAlt} · sep {sep}'**
  String spectrumStandardShort(String name, String deltaAlt, String sep);

  /// Plain-language A0V calibration standard line on a spectrum row in beginner mode.
  ///
  /// In en, this message translates to:
  /// **'Calibration star (A0V): {name} (similar height, {deltaAlt} apart)'**
  String spectrumStandardBeginnerShort(String name, String deltaAlt);

  /// Shown when no A0V calibration standard could be paired.
  ///
  /// In en, this message translates to:
  /// **'No A0V standard above 15° at this time'**
  String get spectrumStandardNone;

  /// Section heading above the full reference spectrum chart.
  ///
  /// In en, this message translates to:
  /// **'Reference spectrum (380–720 nm)'**
  String get spectrumDetailChartHeading;

  /// Legend label for absorption lines on the reference spectrum chart.
  ///
  /// In en, this message translates to:
  /// **'Absorption'**
  String get spectrumChartLegendAbsorption;

  /// Legend label for emission lines on the reference spectrum chart.
  ///
  /// In en, this message translates to:
  /// **'Emission'**
  String get spectrumChartLegendEmission;

  /// Legend label for molecular absorption bands on the reference spectrum chart.
  ///
  /// In en, this message translates to:
  /// **'Molecular band'**
  String get spectrumChartLegendBand;

  /// Legend label for P Cygni wind profiles on the reference spectrum chart.
  ///
  /// In en, this message translates to:
  /// **'P Cygni'**
  String get spectrumChartLegendPCygni;

  /// Accessibility label for the custom-painted reference spectrum chart.
  ///
  /// In en, this message translates to:
  /// **'Reference spectrum chart from 380 to 720 nanometres with {count} marked features.'**
  String spectrumChartSemantics(int count);

  /// Section heading for the paired A0V calibration star on the detail screen.
  ///
  /// In en, this message translates to:
  /// **'A0V calibration standard'**
  String get spectrumDetailStandardHeading;

  /// Plain-language explanation of A0V flux calibration in beginner mode.
  ///
  /// In en, this message translates to:
  /// **'Record this A0V star at nearly the same altitude right before or after the target to measure instrument response and cancel atmospheric reddening.'**
  String get spectrumDetailStandardBeginnerTip;

  /// Section heading for the spectral lines table on the detail screen.
  ///
  /// In en, this message translates to:
  /// **'Key spectral features'**
  String get spectrumDetailLinesHeading;

  /// Table column header for wavelength in nanometres.
  ///
  /// In en, this message translates to:
  /// **'λ (nm)'**
  String get spectrumColWavelength;

  /// Table column header for spectral line name.
  ///
  /// In en, this message translates to:
  /// **'Feature'**
  String get spectrumColFeature;

  /// Table column header for line kind.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get spectrumColType;

  /// Table column header for minimum resolving power.
  ///
  /// In en, this message translates to:
  /// **'Res.'**
  String get spectrumColResolution;

  /// Resolution label for lines visible with an entry-level transmission grating.
  ///
  /// In en, this message translates to:
  /// **'R ≈ 100'**
  String get spectrumResGrating;

  /// Resolution label for lines requiring a slit spectrograph.
  ///
  /// In en, this message translates to:
  /// **'R ≈ 1000+'**
  String get spectrumResHigh;

  /// Section heading for the target's night timeline and altitude curve.
  ///
  /// In en, this message translates to:
  /// **'Observing window'**
  String get spectrumDetailWindowHeading;

  /// Ledger row label for best spectroscopic observing time.
  ///
  /// In en, this message translates to:
  /// **'Best time'**
  String get spectrumDetailBestTime;

  /// Ledger row label for peak dark-night altitude.
  ///
  /// In en, this message translates to:
  /// **'Peak altitude'**
  String get spectrumDetailPeakAlt;

  /// Ledger row label for airmass at best time.
  ///
  /// In en, this message translates to:
  /// **'Airmass'**
  String get spectrumDetailAirmass;

  /// Ledger row label for spectroscopic limiting magnitude at best altitude.
  ///
  /// In en, this message translates to:
  /// **'Equipment limit'**
  String get spectrumDetailLimit;

  /// Ledger row label for limiting magnitude minus target magnitude.
  ///
  /// In en, this message translates to:
  /// **'Magnitude margin'**
  String get spectrumDetailMargin;

  /// Ledger row label for feasible dark-night observing spans.
  ///
  /// In en, this message translates to:
  /// **'Observable window'**
  String get spectrumDetailObservableSpans;

  /// Ledger row label for altitude difference between target and A0V standard.
  ///
  /// In en, this message translates to:
  /// **'Altitude diff'**
  String get spectrumDetailAltDiff;

  /// Ledger row label for airmass difference between target and A0V standard.
  ///
  /// In en, this message translates to:
  /// **'Airmass diff'**
  String get spectrumDetailAirmassDiff;

  /// Ledger row label for angular separation between target and A0V standard.
  ///
  /// In en, this message translates to:
  /// **'Sky separation'**
  String get spectrumDetailSeparation;

  /// Beginner observing note for an O-type star.
  ///
  /// In en, this message translates to:
  /// **'Very hot blue star. Continuum slopes steeply toward the violet; look for neutral and ionized helium (He I, He II) alongside weak Balmer lines.'**
  String get spectrumNoteClassO;

  /// Beginner observing note for a B-type star.
  ///
  /// In en, this message translates to:
  /// **'Hot blue-white star showing both hydrogen Balmer lines and He I absorption at 447 and 588 nm.'**
  String get spectrumNoteClassB;

  /// Beginner observing note for an A-type star.
  ///
  /// In en, this message translates to:
  /// **'Hydrogen Balmer absorption lines (Hα through Hδ) reach maximum strength here, making A stars ideal for focusing a grating and wavelength calibration.'**
  String get spectrumNoteClassA;

  /// Beginner observing note for an F-type star.
  ///
  /// In en, this message translates to:
  /// **'Balmer lines begin to weaken while ionized calcium (Ca II H & K) and the CH G-band strengthen in the violet.'**
  String get spectrumNoteClassF;

  /// Beginner observing note for a G-type star.
  ///
  /// In en, this message translates to:
  /// **'Solar-type spectrum. Ca II H & K, the 430 nm G-band, Mg b triplet, and Na D doublet stand out clearly.'**
  String get spectrumNoteClassG;

  /// Beginner observing note for a K-type star.
  ///
  /// In en, this message translates to:
  /// **'Cooler orange star with strong neutral metal lines (Ca I 423 nm, Mg b, Na D) and a redward-rising continuum.'**
  String get spectrumNoteClassK;

  /// Beginner observing note for an M-type star.
  ///
  /// In en, this message translates to:
  /// **'Cool red giant or supergiant carved by broad TiO molecular absorption bands, giving the spectrum a stepped profile.'**
  String get spectrumNoteClassM;

  /// Beginner observing note for a Be emission-line star.
  ///
  /// In en, this message translates to:
  /// **'Rapidly rotating B star surrounded by a gaseous disk. Watch for Hα (656.3 nm) standing above the continuum in emission.'**
  String get spectrumNoteBeStar;

  /// Beginner observing note for P Cygni.
  ///
  /// In en, this message translates to:
  /// **'Luminous blue variable with a dense outflowing wind. Hα and Hβ show classic P Cygni profiles: blue-shifted absorption beside red-shifted emission.'**
  String get spectrumNotePCygni;

  /// Beginner observing note for a carbon star.
  ///
  /// In en, this message translates to:
  /// **'Cool carbon-rich giant. Deep C₂ Swan bands at 474, 517, and 564 nm cut sharp troughs into the red-heavy continuum.'**
  String get spectrumNoteCarbonStar;

  /// Beginner observing note for a Wolf-Rayet star.
  ///
  /// In en, this message translates to:
  /// **'Evolved massive star with a fast stellar wind, producing unusually broad emission blends of helium, carbon (WC), or nitrogen (WN).'**
  String get spectrumNoteWolfRayet;

  /// Beginner observing note for a planetary nebula.
  ///
  /// In en, this message translates to:
  /// **'Compact ionized gas shell. Almost all light is concentrated in sharp [O III] 500.7/495.9 nm and Balmer emission lines over a faint continuum.'**
  String get spectrumNotePlanetaryNebula;

  /// Beginner observing note for an H II region.
  ///
  /// In en, this message translates to:
  /// **'Extended star-forming nebula dominated by Hα, [O III], and Hβ emission. Use a slit spectrograph to isolate clean 1-D emission lines.'**
  String get spectrumNoteHiiRegion;

  /// Section heading in Display/Settings for current version and in-app update check.
  ///
  /// In en, this message translates to:
  /// **'About & updates'**
  String get updateSectionHeading;

  /// Label for the currently installed Star Note version.
  ///
  /// In en, this message translates to:
  /// **'Installed version'**
  String get updateCurrentVersionLabel;

  /// Status line when no update check URL is configured.
  ///
  /// In en, this message translates to:
  /// **'No version check URL is set, so updates are not checked.'**
  String get updateStatusUnconfigured;

  /// Status line before any update check has run.
  ///
  /// In en, this message translates to:
  /// **'Not checked yet.'**
  String get updateStatusIdle;

  /// Status line while an HTTPS update check is in flight.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get updateStatusChecking;

  /// Status line when installed version matches or exceeds remote version.
  ///
  /// In en, this message translates to:
  /// **'You are on the latest version.'**
  String get updateStatusUpToDate;

  /// Status line when a newer version is available.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available.'**
  String updateStatusAvailable(String version);

  /// Status line when a manual update check fails due to network or server error.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the update server. You can keep observing offline and try again later.'**
  String get updateStatusOffline;

  /// Shows the UTC or local timestamp of the last completed update check.
  ///
  /// In en, this message translates to:
  /// **'Last checked: {timestamp}'**
  String updateLastChecked(String timestamp);

  /// Button to manually trigger an update check.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheckNow;

  /// Button opening the release notes and download link dialog.
  ///
  /// In en, this message translates to:
  /// **'Release details'**
  String get updateViewDetails;

  /// Setting label for automatic throttled startup update checks.
  ///
  /// In en, this message translates to:
  /// **'Check automatically on startup'**
  String get updateAutoCheckTitle;

  /// Setting description for automatic startup update checks.
  ///
  /// In en, this message translates to:
  /// **'When a URL is set, checks for a new version at most once every 24 hours. The server sees your IP address and app version; no location or other personal data is sent.'**
  String get updateAutoCheckDesc;

  /// Setting label for the HTTPS update manifest URL.
  ///
  /// In en, this message translates to:
  /// **'Update check URL'**
  String get updateUrlLabel;

  /// Shown when no update check URL is configured.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get updateUrlNotSet;

  /// Button to open the update URL configuration dialog.
  ///
  /// In en, this message translates to:
  /// **'Configure'**
  String get updateUrlEdit;

  /// Dialog title for setting the HTTPS update check URL.
  ///
  /// In en, this message translates to:
  /// **'Update check URL'**
  String get updateUrlDialogTitle;

  /// Input placeholder for the HTTPS update check URL.
  ///
  /// In en, this message translates to:
  /// **'https://example.org/star-note/latest.json'**
  String get updateUrlDialogHint;

  /// Helper text explaining accepted URL formats and safety guarantee.
  ///
  /// In en, this message translates to:
  /// **'Accepts an HTTPS Star Note manifest JSON or GitHub latest-release API URL. Leave blank to disable checks. Star Note never downloads or runs installers automatically.'**
  String get updateUrlDialogHelper;

  /// Validation error when the entered update URL is not valid HTTPS.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid https:// URL without spaces or embedded credentials, or leave blank to clear.'**
  String get updateUrlInvalid;

  /// Button in the update URL dialog to clear the configured URL.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get updateUrlClear;

  /// Non-intrusive home banner headline when a newer version is available.
  ///
  /// In en, this message translates to:
  /// **'Update available: v{current} → v{latest}'**
  String updateBannerTitle(String current, String latest);

  /// Button dismissing the home update banner for the current remote version.
  ///
  /// In en, this message translates to:
  /// **'Skip this version'**
  String get updateBannerDismiss;

  /// Dialog title showing the available release version.
  ///
  /// In en, this message translates to:
  /// **'Star Note v{version}'**
  String updateDialogTitle(String version);

  /// Compact version comparison line inside the update details dialog.
  ///
  /// In en, this message translates to:
  /// **'Installed v{current} · Latest v{latest}'**
  String updateDialogVersionCompare(String current, String latest);

  /// Heading above release notes in the update details dialog.
  ///
  /// In en, this message translates to:
  /// **'Release notes'**
  String get updateDialogNotesHeading;

  /// Fallback text when the remote manifest has no release notes.
  ///
  /// In en, this message translates to:
  /// **'No release notes were included with this version.'**
  String get updateDialogNoNotes;

  /// Security note inside the update details dialog.
  ///
  /// In en, this message translates to:
  /// **'Star Note only links to the external download page and never downloads or executes files automatically.'**
  String get updateDialogSafetyNote;

  /// Primary action opening the validated external HTTPS download URL.
  ///
  /// In en, this message translates to:
  /// **'Open download page'**
  String get updateOpenDownload;

  /// Secondary action copying the validated external HTTPS download URL.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get updateCopyLink;

  /// Confirmation message after copying the download URL.
  ///
  /// In en, this message translates to:
  /// **'Download link copied to clipboard.'**
  String get updateLinkCopied;

  /// Fallback message when the OS could not open the external link.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser automatically. Copy the link below to open it manually.'**
  String get updateOpenLinkFailed;

  /// Notice when update.json was corrupt and moved aside.
  ///
  /// In en, this message translates to:
  /// **'Saved update settings could not be read and were set aside. Using defaults.'**
  String get updateSettingsReadFailed;

  /// Notice when writing update.json failed.
  ///
  /// In en, this message translates to:
  /// **'Could not save update settings to disk.'**
  String get updateSettingsSaveFailed;

  /// Short tag when a double star is too close for the current instrument.
  ///
  /// In en, this message translates to:
  /// **'Too close to split'**
  String get tonightLimitingResolution;

  /// Explanation on the target detail page when a double star cannot be split.
  ///
  /// In en, this message translates to:
  /// **'The two stars are too close to separate with this instrument. Higher magnification, more aperture or steadier air would help.'**
  String get targetLimitExplainResolution;

  /// Short tag when clouds, haze, or poor seeing limit a target's observability.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get tonightLimitingWeather;

  /// Calm explanation on the target detail page when weather is the dominant limiting factor.
  ///
  /// In en, this message translates to:
  /// **'Clouds, atmospheric haze, or unsteady seeing reduce visibility under the current forecast.'**
  String get targetLimitExplainWeather;

  /// Heading for the weather conditions strip inside the Tonight summary card.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get weatherSummaryLabel;

  /// Verdict when forecast cloud cover, transparency, and seeing support a worthwhile observing session.
  ///
  /// In en, this message translates to:
  /// **'Worth heading out'**
  String get weatherVerdictGo;

  /// Verdict when partial clouds, haze, or wind limit observing to brighter targets.
  ///
  /// In en, this message translates to:
  /// **'Marginal sky'**
  String get weatherVerdictMarginal;

  /// Verdict when overcast skies or poor conditions make going out impractical.
  ///
  /// In en, this message translates to:
  /// **'Better to stay in'**
  String get weatherVerdictStayHome;

  /// Top tier for estimated transparency or seeing.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get weatherLevelExcellent;

  /// Above-average tier for estimated transparency or seeing.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get weatherLevelGood;

  /// Middle tier for estimated transparency or seeing.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get weatherLevelAverage;

  /// Below-average tier for estimated transparency or seeing.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get weatherLevelPoor;

  /// Lowest tier for estimated transparency or seeing.
  ///
  /// In en, this message translates to:
  /// **'Very poor'**
  String get weatherLevelBad;

  /// Label for total and layered cloud cover.
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get weatherCloudLabel;

  /// Mean total cloud percentage with low/mid/high layer percentages.
  ///
  /// In en, this message translates to:
  /// **'{total}% (L/M/H {low}/{mid}/{high}%)'**
  String weatherCloudDetail(int total, int low, int mid, int high);

  /// Label for estimated atmospheric transparency.
  ///
  /// In en, this message translates to:
  /// **'Transparency'**
  String get weatherTransparencyLabel;

  /// Label for estimated atmospheric seeing.
  ///
  /// In en, this message translates to:
  /// **'Seeing'**
  String get weatherSeeingLabel;

  /// Short label for relative humidity.
  ///
  /// In en, this message translates to:
  /// **'RH'**
  String get weatherHumidityLabel;

  /// Short label for dew point temperature.
  ///
  /// In en, this message translates to:
  /// **'Dew pt'**
  String get weatherDewPointLabel;

  /// Dew point reading with a warning when optics are likely to fog.
  ///
  /// In en, this message translates to:
  /// **'{dewPointC}°C (dew risk)'**
  String weatherDewPointRisk(String dewPointC);

  /// Label for surface wind speed.
  ///
  /// In en, this message translates to:
  /// **'Wind'**
  String get weatherWindLabel;

  /// Wind speed formatted in kilometres per hour.
  ///
  /// In en, this message translates to:
  /// **'{kmh} km/h'**
  String weatherWindSpeed(int kmh);

  /// Action to force-refresh the weather forecast.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get weatherRefresh;

  /// Status line while the initial weather forecast is loading.
  ///
  /// In en, this message translates to:
  /// **'Fetching Open-Meteo forecast…'**
  String get weatherLoading;

  /// Compact status shown in the weather header while refreshing.
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get weatherUpdating;

  /// Shown when a forecast is cached but does not cover the chosen observing date.
  ///
  /// In en, this message translates to:
  /// **'Selected date is outside the 7-day forecast range.'**
  String get weatherOutOfRange;

  /// Shown when weather could not be fetched and no local cache is available.
  ///
  /// In en, this message translates to:
  /// **'Weather unavailable (offline; scores reflect sky and moon only).'**
  String get weatherUnavailable;

  /// Timestamp of a freshly fetched forecast.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String weatherStatusUpdated(String time);

  /// Timestamp of a forecast served from fresh local cache.
  ///
  /// In en, this message translates to:
  /// **'Cached {time}'**
  String weatherStatusCached(String time);

  /// Status when network fetch failed and an older cached forecast is shown.
  ///
  /// In en, this message translates to:
  /// **'Offline · cached {time}'**
  String weatherStatusStale(String time);

  /// Compact status when weather service could not be reached.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get weatherStatusOffline;

  /// Section heading for weather forecast privacy and toggle in Display settings.
  ///
  /// In en, this message translates to:
  /// **'Weather forecast'**
  String get weatherSettingsHeading;

  /// Toggle label for enabling or disabling Open-Meteo weather forecasts.
  ///
  /// In en, this message translates to:
  /// **'Fetch weather forecasts'**
  String get weatherSettingsToggleTitle;

  /// Plain-language privacy explanation for Open-Meteo weather requests.
  ///
  /// In en, this message translates to:
  /// **'When enabled, the app sends your site coordinates rounded to ~1 km to Open-Meteo (api.open-meteo.com) to fetch forecasts; Open-Meteo also sees your IP address. Site names and other data are never sent.'**
  String get weatherPrivacyNote;

  /// Message shown in the Tonight weather strip when weather forecasts are disabled.
  ///
  /// In en, this message translates to:
  /// **'Weather forecast is off.'**
  String get weatherDisabled;

  /// Compact CC BY 4.0 attribution shown in the Tonight weather strip.
  ///
  /// In en, this message translates to:
  /// **'Weather data by Open-Meteo.com'**
  String get weatherAttribution;

  /// Attribution line with license shown in weather settings.
  ///
  /// In en, this message translates to:
  /// **'Weather data by Open-Meteo.com (CC BY 4.0).'**
  String get weatherAttributionLicense;

  /// Compact link in the Tonight weather strip that opens weather privacy settings.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get weatherPrivacyLink;

  /// Button on the Tonight screen that opens the export dialog.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportButton;

  /// Title of the observing list export dialog.
  ///
  /// In en, this message translates to:
  /// **'Export observing list'**
  String get exportDialogTitle;

  /// Section heading for choosing CSV or PDF format.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get exportFormatHeading;

  /// Option label for CSV export.
  ///
  /// In en, this message translates to:
  /// **'CSV spreadsheet (.csv)'**
  String get exportFormatCsvTitle;

  /// Short explanation of CSV format.
  ///
  /// In en, this message translates to:
  /// **'UTF-8 with BOM for Excel, Sheets, or further filtering.'**
  String get exportFormatCsvDesc;

  /// Option label for PDF export.
  ///
  /// In en, this message translates to:
  /// **'Printable sheet (.pdf)'**
  String get exportFormatPdfTitle;

  /// Short explanation of PDF format.
  ///
  /// In en, this message translates to:
  /// **'A4 observatory logbook layout with schedule, coordinates, and check boxes.'**
  String get exportFormatPdfDesc;

  /// Option label for Stellarium observing list export.
  ///
  /// In en, this message translates to:
  /// **'Stellarium list (.sol)'**
  String get exportFormatStellariumTitle;

  /// Short explanation of Stellarium .sol export format.
  ///
  /// In en, this message translates to:
  /// **'Single observing list JSON for Stellarium 0.21.2 or newer.'**
  String get exportFormatStellariumDesc;

  /// Option label for SkySafari observing list export.
  ///
  /// In en, this message translates to:
  /// **'SkySafari list (.skylist)'**
  String get exportFormatSkySafariTitle;

  /// Short explanation of SkySafari .skylist export format.
  ///
  /// In en, this message translates to:
  /// **'Version 3.0 plain-text observing list with catalog IDs and notes.'**
  String get exportFormatSkySafariDesc;

  /// Option label for N.I.N.A. Advanced Sequencer JSON export.
  ///
  /// In en, this message translates to:
  /// **'N.I.N.A. sequence (.json)'**
  String get exportFormatNinaJsonTitle;

  /// Short explanation of N.I.N.A. JSON export format.
  ///
  /// In en, this message translates to:
  /// **'Open it in N.I.N.A. with Load sequence in the Advanced Sequencer. Includes J2000 coordinates.'**
  String get exportFormatNinaJsonDesc;

  /// Section heading for choosing which targets to export.
  ///
  /// In en, this message translates to:
  /// **'Targets to include'**
  String get exportScopeHeading;

  /// Export scope containing only scheduled targets.
  ///
  /// In en, this message translates to:
  /// **'Scheduled order ({count})'**
  String exportScopeScheduled(int count);

  /// Export scope matching the current filter and sort.
  ///
  /// In en, this message translates to:
  /// **'Current list ({count})'**
  String exportScopeCurrent(int count);

  /// Export scope containing all targets above the visibility threshold.
  ///
  /// In en, this message translates to:
  /// **'All visible ({count})'**
  String exportScopeAllVisible(int count);

  /// Text field label for the destination directory path.
  ///
  /// In en, this message translates to:
  /// **'Destination folder'**
  String get exportFolderLabel;

  /// Text field label for the output file name.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get exportFileNameLabel;

  /// Primary button that writes the CSV or PDF file.
  ///
  /// In en, this message translates to:
  /// **'Export file'**
  String get exportAction;

  /// Primary button on Android that opens the system save-file picker.
  ///
  /// In en, this message translates to:
  /// **'Choose save location…'**
  String get exportChooseLocationAction;

  /// Calm status note shown when the user dismisses the system save-file picker.
  ///
  /// In en, this message translates to:
  /// **'Export cancelled.'**
  String get exportCancelled;

  /// Button label while generating and writing the export file.
  ///
  /// In en, this message translates to:
  /// **'Exporting…'**
  String get exportWorking;

  /// Dismiss button for the export dialog.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get exportClose;

  /// Action button to copy the saved file path to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get exportCopyPath;

  /// Confirmation message after copying the saved file path.
  ///
  /// In en, this message translates to:
  /// **'File path copied to clipboard.'**
  String get exportPathCopied;

  /// Success summary shown after writing the export file.
  ///
  /// In en, this message translates to:
  /// **'Saved {count} targets ({size}) to:'**
  String exportSavedSummary(int count, String size);

  /// Validation error when the folder field is blank.
  ///
  /// In en, this message translates to:
  /// **'Enter a destination folder path.'**
  String get exportErrorEmptyFolder;

  /// Validation error when the file name is blank or invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid file name.'**
  String get exportErrorInvalidFileName;

  /// Error message when writing the exported file fails.
  ///
  /// In en, this message translates to:
  /// **'Could not write the file: {reason}'**
  String exportErrorWriteFailed(String reason);

  /// Localized error shown when the target file is locked by another application.
  ///
  /// In en, this message translates to:
  /// **'The file is open in another program. Close it and try again.'**
  String get exportErrorFileInUse;

  /// Localized error shown when the user lacks write permission for the target folder.
  ///
  /// In en, this message translates to:
  /// **'Permission denied for this folder. Choose another folder.'**
  String get exportErrorAccessDenied;

  /// Localized error shown when the device has no document picker available to save the export.
  ///
  /// In en, this message translates to:
  /// **'No file picker is available on this device.'**
  String get exportErrorPickerUnavailable;

  /// Generic localized error shown when writing an exported file fails without exposing raw platform exception text.
  ///
  /// In en, this message translates to:
  /// **'Could not write the file. Try another location.'**
  String get exportErrorWriteFailedGeneric;

  /// Main document title on the exported PDF sheet.
  ///
  /// In en, this message translates to:
  /// **'Observing Sheet'**
  String get exportSheetTitle;

  /// Section heading for the scheduled targets table in the PDF.
  ///
  /// In en, this message translates to:
  /// **'Scheduled Observing Order'**
  String get exportScheduleHeading;

  /// Section heading for the full target list in the PDF.
  ///
  /// In en, this message translates to:
  /// **'Observing List'**
  String get exportListHeading;

  /// Metadata cell label for observing site.
  ///
  /// In en, this message translates to:
  /// **'Site'**
  String get exportMetaSite;

  /// Metadata cell label for observing date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get exportMetaDate;

  /// Metadata cell label for sky darkness and suitability.
  ///
  /// In en, this message translates to:
  /// **'Sky & Conditions'**
  String get exportMetaSky;

  /// Metadata cell label for moon phase and rise/set.
  ///
  /// In en, this message translates to:
  /// **'Moon'**
  String get exportMetaMoon;

  /// Metadata cell label for active equipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get exportMetaEquipment;

  /// Metadata line label for exported target scope.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get exportMetaScope;

  /// Moonrise clock label on the PDF.
  ///
  /// In en, this message translates to:
  /// **'Rise {time}'**
  String exportMoonRise(String time);

  /// Moonset clock label on the PDF.
  ///
  /// In en, this message translates to:
  /// **'Set {time}'**
  String exportMoonSet(String time);

  /// Fallback moon altitude label when neither rise nor set falls in the window.
  ///
  /// In en, this message translates to:
  /// **'Max alt {deg}°'**
  String exportMoonMaxAlt(int deg);

  /// Short header in the PDF twilight strip.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get exportTwilightSunset;

  /// Short header in the PDF twilight strip.
  ///
  /// In en, this message translates to:
  /// **'Civil dusk'**
  String get exportTwilightCivilDusk;

  /// Short header in the PDF twilight strip.
  ///
  /// In en, this message translates to:
  /// **'Naut. dusk'**
  String get exportTwilightNauticalDusk;

  /// Short header in the PDF twilight strip.
  ///
  /// In en, this message translates to:
  /// **'Astro dusk'**
  String get exportTwilightAstroDusk;

  /// Short header in the PDF twilight strip.
  ///
  /// In en, this message translates to:
  /// **'Astro dawn'**
  String get exportTwilightAstroDawn;

  /// Short header in the PDF twilight strip.
  ///
  /// In en, this message translates to:
  /// **'Naut. dawn'**
  String get exportTwilightNauticalDawn;

  /// Short header in the PDF twilight strip.
  ///
  /// In en, this message translates to:
  /// **'Civil dawn'**
  String get exportTwilightCivilDawn;

  /// Short header in the PDF twilight strip.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get exportTwilightSunrise;

  /// CSV column header for schedule sequence number.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get exportColOrder;

  /// CSV/PDF column header for primary catalogue code.
  ///
  /// In en, this message translates to:
  /// **'Designation'**
  String get exportColDesignation;

  /// CSV column header for secondary catalogue code.
  ///
  /// In en, this message translates to:
  /// **'Secondary ID'**
  String get exportColSecondaryDesignation;

  /// CSV column header for target name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get exportColName;

  /// CSV/PDF column header for object type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get exportColType;

  /// CSV column header for constellation abbreviation.
  ///
  /// In en, this message translates to:
  /// **'Constellation'**
  String get exportColConstellation;

  /// CSV/PDF column header for visual magnitude.
  ///
  /// In en, this message translates to:
  /// **'Magnitude'**
  String get exportColMagnitude;

  /// CSV column header for mean surface brightness.
  ///
  /// In en, this message translates to:
  /// **'Surface Brightness'**
  String get exportColSurfaceBrightness;

  /// CSV column header for angular dimensions.
  ///
  /// In en, this message translates to:
  /// **'Angular Size'**
  String get exportColAngularSize;

  /// CSV/PDF column header for J2000 right ascension.
  ///
  /// In en, this message translates to:
  /// **'RA (J2000)'**
  String get exportColRaJ2000;

  /// CSV/PDF column header for J2000 declination.
  ///
  /// In en, this message translates to:
  /// **'Dec (J2000)'**
  String get exportColDecJ2000;

  /// CSV numeric column header for J2000 right ascension in decimal degrees.
  ///
  /// In en, this message translates to:
  /// **'RA (deg)'**
  String get exportColRaDeg;

  /// CSV numeric column header for J2000 declination in decimal degrees.
  ///
  /// In en, this message translates to:
  /// **'Dec (deg)'**
  String get exportColDecDeg;

  /// CSV column header for scheduled observing interval.
  ///
  /// In en, this message translates to:
  /// **'Scheduled Window'**
  String get exportColScheduledWindow;

  /// CSV column header for best observing clock time.
  ///
  /// In en, this message translates to:
  /// **'Best Time'**
  String get exportColBestTime;

  /// CSV column header for altitude in degrees.
  ///
  /// In en, this message translates to:
  /// **'Altitude (deg)'**
  String get exportColAltitudeDeg;

  /// CSV column header for azimuth in degrees.
  ///
  /// In en, this message translates to:
  /// **'Azimuth (deg)'**
  String get exportColAzimuthDeg;

  /// CSV column header for 8-point compass direction.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get exportColDirection;

  /// CSV column header for peak altitude in degrees.
  ///
  /// In en, this message translates to:
  /// **'Peak Alt (deg)'**
  String get exportColPeakAltitudeDeg;

  /// CSV column header for peak altitude clock time.
  ///
  /// In en, this message translates to:
  /// **'Peak Time'**
  String get exportColPeakTime;

  /// CSV column header for airmass.
  ///
  /// In en, this message translates to:
  /// **'Airmass'**
  String get exportColAirmass;

  /// CSV/PDF column header for observability score.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get exportColScore;

  /// CSV column header for visible time windows.
  ///
  /// In en, this message translates to:
  /// **'Visible Windows'**
  String get exportColVisibleWindows;

  /// CSV column header for primary limiting factor.
  ///
  /// In en, this message translates to:
  /// **'Limiting Factor'**
  String get exportColLimitingFactor;

  /// CSV column header for observer notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get exportColNotes;

  /// PDF schedule table column header for time slot.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get exportPdfColTime;

  /// PDF table column header for target name.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get exportPdfColTarget;

  /// PDF schedule table column header for altitude and compass direction.
  ///
  /// In en, this message translates to:
  /// **'Alt / Dir'**
  String get exportPdfColAltAz;

  /// PDF schedule table column header for pencil check-off and notes.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get exportPdfColLog;

  /// PDF list table column header for best time and visible window.
  ///
  /// In en, this message translates to:
  /// **'Best / Window'**
  String get exportPdfColWindow;

  /// PDF list table column header for peak altitude and airmass.
  ///
  /// In en, this message translates to:
  /// **'Alt / Air'**
  String get exportPdfColAltAir;

  /// Placeholder text in PDF when zero targets are in the selected scope.
  ///
  /// In en, this message translates to:
  /// **'No targets match this export selection.'**
  String get exportPdfEmptyList;

  /// Page counter in the PDF footer.
  ///
  /// In en, this message translates to:
  /// **'Page {page} / {total}'**
  String exportPdfPageOf(int page, int total);

  /// Short navigation label for the tutorial centre.
  ///
  /// In en, this message translates to:
  /// **'Tutorials'**
  String get tutorialsNavLabel;

  /// Title of the astronomy glossary screen and its entry row.
  ///
  /// In en, this message translates to:
  /// **'Glossary'**
  String get glossaryTitle;

  /// Subtitle of the glossary entry row in the tutorial centre.
  ///
  /// In en, this message translates to:
  /// **'Plain explanations of common observing words.'**
  String get glossaryEntrySummary;

  /// Hint in the glossary search field.
  ///
  /// In en, this message translates to:
  /// **'Search terms (English or Chinese)'**
  String get glossarySearchHint;

  /// Shown when the glossary search matches nothing.
  ///
  /// In en, this message translates to:
  /// **'No matching terms.'**
  String get glossaryEmpty;

  /// Label before related glossary terms.
  ///
  /// In en, this message translates to:
  /// **'Related'**
  String get glossaryRelated;

  /// Button closing a glossary explanation dialog.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get glossaryClose;

  /// Error when the bundled glossary cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Could not load the glossary.'**
  String get glossaryLoadFailed;

  /// AppBar title for the tutorial centre screen.
  ///
  /// In en, this message translates to:
  /// **'Tutorial centre'**
  String get tutorialsPageTitle;

  /// Placeholder text for the tutorial centre search field.
  ///
  /// In en, this message translates to:
  /// **'Search tutorials, software, or topics'**
  String get tutorialsSearchHint;

  /// Category filter option showing all tutorial categories.
  ///
  /// In en, this message translates to:
  /// **'All topics'**
  String get tutorialsFilterAllCategories;

  /// Software filter option showing all software.
  ///
  /// In en, this message translates to:
  /// **'All software'**
  String get tutorialsFilterAllSoftware;

  /// Level filter option showing both beginner and advanced tutorials.
  ///
  /// In en, this message translates to:
  /// **'All levels'**
  String get tutorialsFilterAllLevels;

  /// Label for beginner-level tutorials.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get tutorialsLevelBeginner;

  /// Label for advanced-level tutorials.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get tutorialsLevelAdvanced;

  /// Action clearing active search and filter selections in the tutorial centre.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get tutorialsClearFilters;

  /// Count of tutorials matching the current filters.
  ///
  /// In en, this message translates to:
  /// **'{count} guides'**
  String tutorialsCount(int count);

  /// Empty state message when filters match no tutorials.
  ///
  /// In en, this message translates to:
  /// **'No tutorials match the current search or filters.'**
  String get tutorialsEmptyMatch;

  /// Error message when loading index.json fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load the offline tutorial catalogue.'**
  String get tutorialsLoadFailed;

  /// Error message when loading a tutorial Markdown file fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load this offline tutorial document.'**
  String get tutorialsDocLoadFailed;

  /// Section heading for quick links to workflow, troubleshooting, and solar safety.
  ///
  /// In en, this message translates to:
  /// **'Field shortcuts'**
  String get tutorialsQuickAccessHeading;

  /// Section heading above the filtered tutorial list.
  ///
  /// In en, this message translates to:
  /// **'All guides'**
  String get tutorialsCatalogueHeading;

  /// Estimated reading and hands-on time in minutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String tutorialsEstimatedMinutes(int minutes);

  /// Date the tutorial steps were last verified.
  ///
  /// In en, this message translates to:
  /// **'Checked {date}'**
  String tutorialsUpdatedDate(String date);

  /// Label above the list of software and version numbers a tutorial covers.
  ///
  /// In en, this message translates to:
  /// **'Checked software versions'**
  String get tutorialsSoftwareHeading;

  /// Heading for prerequisite tutorials in the reader header.
  ///
  /// In en, this message translates to:
  /// **'Read first'**
  String get tutorialsPrerequisitesHeading;

  /// Heading for official external links at the end of a tutorial.
  ///
  /// In en, this message translates to:
  /// **'Official links'**
  String get tutorialsOfficialLinksHeading;

  /// Short note explaining external official links in the tutorial reader.
  ///
  /// In en, this message translates to:
  /// **'External links open in your browser. Software is not bundled with Star Note.'**
  String get tutorialsOfficialLinksNote;

  /// Tooltip for copying an official link URL.
  ///
  /// In en, this message translates to:
  /// **'Copy URL'**
  String get tutorialsCopyLink;

  /// Confirmation message after copying a tutorial external link.
  ///
  /// In en, this message translates to:
  /// **'Link copied to clipboard.'**
  String get tutorialsLinkCopied;

  /// Fallback message when opening an external tutorial link fails.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser automatically. Copy the link to open it manually.'**
  String get tutorialsOpenLinkFailed;

  /// Banner title on tutorials that involve pointing equipment at the Sun.
  ///
  /// In en, this message translates to:
  /// **'Solar safety required'**
  String get tutorialsSolarWarningTitle;

  /// Banner text reminding the reader to check solar safety first.
  ///
  /// In en, this message translates to:
  /// **'Read the solar observing safety guide before pointing any telescope, lens, or camera toward the Sun.'**
  String get tutorialsSolarWarningBody;

  /// Button opening the solar-safety tutorial from the warning banner.
  ///
  /// In en, this message translates to:
  /// **'Open safety guide'**
  String get tutorialsOpenSolarSafety;

  /// Short badge on tutorial rows that involve solar equipment.
  ///
  /// In en, this message translates to:
  /// **'Solar safety'**
  String get tutorialsSolarTag;

  /// Caption shown inside an offline image or screenshot placeholder box.
  ///
  /// In en, this message translates to:
  /// **'Screenshot pending'**
  String get tutorialsScreenshotPending;

  /// Toggle label for workflow step view or troubleshooting lookup view.
  ///
  /// In en, this message translates to:
  /// **'Structured view'**
  String get tutorialsViewStructured;

  /// Toggle label for reading the full Markdown document.
  ///
  /// In en, this message translates to:
  /// **'Full article'**
  String get tutorialsViewFullText;

  /// Heading for the structured workflow steps view.
  ///
  /// In en, this message translates to:
  /// **'Step-by-step workflow'**
  String get tutorialsWorkflowStepsHeading;

  /// Label for a numbered workflow step.
  ///
  /// In en, this message translates to:
  /// **'Step {index}'**
  String tutorialsWorkflowStepLabel(int index);

  /// Heading for the interactive session checklist in a workflow tutorial.
  ///
  /// In en, this message translates to:
  /// **'Tonight’s checklist'**
  String get tutorialsWorkflowChecklistHeading;

  /// Progress indicator for the workflow session checklist.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} checked'**
  String tutorialsWorkflowChecklistProgress(int done, int total);

  /// Label before linked tutorial chips inside a workflow step.
  ///
  /// In en, this message translates to:
  /// **'Related guides'**
  String get tutorialsWorkflowRelatedGuides;

  /// Search field hint inside the troubleshooting lookup view.
  ///
  /// In en, this message translates to:
  /// **'Filter by symptom, cause, or fix'**
  String get tutorialsTroubleshootSearchHint;

  /// Stage filter chip showing all troubleshooting stages.
  ///
  /// In en, this message translates to:
  /// **'All stages'**
  String get tutorialsTroubleshootAllStages;

  /// Label for the cause row in a troubleshooting entry.
  ///
  /// In en, this message translates to:
  /// **'Cause'**
  String get tutorialsTroubleshootCause;

  /// Label for the fix row in a troubleshooting entry.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get tutorialsTroubleshootFix;

  /// Label for linked tutorials in a troubleshooting entry.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get tutorialsTroubleshootSeeAlso;

  /// Empty state when troubleshooting search matches nothing.
  ///
  /// In en, this message translates to:
  /// **'No matching symptoms found. Try a broader term or switch to All stages.'**
  String get tutorialsTroubleshootNoMatch;

  /// Category label for safety tutorials.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get tutorialsCategorySafety;

  /// Category label for camera capture tutorials.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get tutorialsCategoryCapture;

  /// Category label for autoguiding tutorials.
  ///
  /// In en, this message translates to:
  /// **'Guiding'**
  String get tutorialsCategoryGuiding;

  /// Category label for imaging automation tutorials.
  ///
  /// In en, this message translates to:
  /// **'Automation'**
  String get tutorialsCategoryAutomation;

  /// Category label for plate-solving tutorials.
  ///
  /// In en, this message translates to:
  /// **'Plate solving'**
  String get tutorialsCategoryPlateSolving;

  /// Category label for planetary and lunar stacking/sharpening tutorials.
  ///
  /// In en, this message translates to:
  /// **'Planetary & lunar'**
  String get tutorialsCategoryPlanetaryProcessing;

  /// Category label for deep-sky calibration and stacking tutorials.
  ///
  /// In en, this message translates to:
  /// **'Deep-sky processing'**
  String get tutorialsCategoryDeepSkyProcessing;

  /// Category label for spectroscopy tutorials.
  ///
  /// In en, this message translates to:
  /// **'Spectroscopy'**
  String get tutorialsCategorySpectroscopy;

  /// Category label for end-to-end imaging workflow tutorials.
  ///
  /// In en, this message translates to:
  /// **'Workflow'**
  String get tutorialsCategoryWorkflow;

  /// Category label for troubleshooting index tutorials.
  ///
  /// In en, this message translates to:
  /// **'Troubleshooting'**
  String get tutorialsCategoryTroubleshooting;

  /// Section heading on TargetDetailPage linking to the matching imaging workflow and tutorials.
  ///
  /// In en, this message translates to:
  /// **'How to photograph this'**
  String get targetDetailHowToImageHeading;

  /// Description for M42 in the How to photograph this panel.
  ///
  /// In en, this message translates to:
  /// **'Follow the complete M42 night workflow: polar alignment, guiding, dual-exposure sequence, and Siril stacking.'**
  String get targetDetailHowToImageM42;

  /// Description for deep-sky objects in the How to photograph this panel.
  ///
  /// In en, this message translates to:
  /// **'Long-exposure deep-sky workflow: polar align, guide with PHD2, frame and sequence in N.I.N.A., then stack in Siril. Set exposure and framing for this target\'s brightness and size.'**
  String get targetDetailHowToImageDeepSky;

  /// Description for the Sun in the How to photograph this panel.
  ///
  /// In en, this message translates to:
  /// **'Fit a certified full-aperture solar filter on the front of the telescope and cap the finder before anything else, then record in SharpCap, stack, and sharpen in ImPPG.'**
  String get targetDetailHowToImageSolar;

  /// Description for planets and the Moon in the How to photograph this panel.
  ///
  /// In en, this message translates to:
  /// **'Lucky imaging workflow: record high-frame-rate SER video in SharpCap, then stack and sharpen in AutoStakkert.'**
  String get targetDetailHowToImagePlanetary;

  /// Description for stars in the How to photograph this panel.
  ///
  /// In en, this message translates to:
  /// **'Capture stellar spectra or short exposures in SharpCap and reduce wavelength-calibrated profiles in BASS Project.'**
  String get targetDetailHowToImageStar;

  /// Fallback primary button on TargetDetailPage opening the matched tutorial or workflow before the catalogue title loads.
  ///
  /// In en, this message translates to:
  /// **'Open workflow'**
  String get targetDetailOpenWorkflow;

  /// Primary button on TargetDetailPage opening a named imaging tutorial.
  ///
  /// In en, this message translates to:
  /// **'Open: {title}'**
  String targetDetailOpenTutorialNamed(String title);

  /// Secondary button on TargetDetailPage opening the full tutorial centre.
  ///
  /// In en, this message translates to:
  /// **'Tutorial centre'**
  String get targetDetailOpenTutorials;

  /// Short top-level navigation label for the Night / Tonight observing list section.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get tonightNavLabel;

  /// Section heading in the wide navigation rail above locations, equipment, display, and utility links.
  ///
  /// In en, this message translates to:
  /// **'Setup & tools'**
  String get navToolsHeading;

  /// Title of the observing journal page and its navigation entry.
  ///
  /// In en, this message translates to:
  /// **'Observing journal'**
  String get journalTitle;

  /// Journal page view switch: entries grouped by night.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get journalViewList;

  /// Journal page view switch: month calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get journalViewCalendar;

  /// Hint text of the journal search field.
  ///
  /// In en, this message translates to:
  /// **'Search target, site, equipment or notes'**
  String get journalSearchHint;

  /// Journal page header: total entries and distinct targets.
  ///
  /// In en, this message translates to:
  /// **'{entries} entries · {targets} targets'**
  String journalSummary(int entries, int targets);

  /// Journal page title when there are no entries.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet'**
  String get journalEmptyTitle;

  /// Journal page explanation when there are no entries.
  ///
  /// In en, this message translates to:
  /// **'In the Night list, tap Log beside a target. The time, site, equipment, Moon and sky brightness are written down for you; add notes and photos afterwards.'**
  String get journalEmptyBody;

  /// Journal list when the search has no results.
  ///
  /// In en, this message translates to:
  /// **'No entries match this search.'**
  String get journalNoMatches;

  /// Journal page banner when the store could not be read.
  ///
  /// In en, this message translates to:
  /// **'The journal could not be read. Nothing has been changed; restart the app to try again.'**
  String get journalLoadFailed;

  /// Journal page note when there is no persistent storage.
  ///
  /// In en, this message translates to:
  /// **'No app folder is available, so entries are kept only until the app closes.'**
  String get journalSessionOnly;

  /// Entry count shown in a night header of the journal list.
  ///
  /// In en, this message translates to:
  /// **'{count} entries'**
  String journalNightCount(int count);

  /// Journal row placeholder when an entry has no notes.
  ///
  /// In en, this message translates to:
  /// **'No notes'**
  String get journalNoNotes;

  /// Number of photos attached to an entry.
  ///
  /// In en, this message translates to:
  /// **'{count} photos'**
  String journalPhotoCount(int count);

  /// Tooltip of the journal calendar previous-month button.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get journalCalendarPrev;

  /// Tooltip of the journal calendar next-month button.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get journalCalendarNext;

  /// Journal calendar when the selected night has no entries.
  ///
  /// In en, this message translates to:
  /// **'No entries on this night.'**
  String get journalCalendarNoEntries;

  /// Screen reader label of a journal calendar day cell.
  ///
  /// In en, this message translates to:
  /// **'{date}, {count} entries'**
  String journalCalendarDaySemantics(String date, int count);

  /// Button on a Night list row that logs the target in the journal.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get journalLogAction;

  /// Night list row button state when the target is already logged for that night.
  ///
  /// In en, this message translates to:
  /// **'Logged'**
  String get journalLoggedAction;

  /// Tooltip of the Log button on a Night list row.
  ///
  /// In en, this message translates to:
  /// **'Add to the observing journal'**
  String get journalLogTooltip;

  /// Tooltip of the Logged button on a Night list row.
  ///
  /// In en, this message translates to:
  /// **'Logged this night; open the entry'**
  String get journalLoggedTooltip;

  /// Snack bar after a one-tap log from the Night list.
  ///
  /// In en, this message translates to:
  /// **'Logged {target} at {time}'**
  String journalLoggedSnack(String target, String time);

  /// Snack bar action opening the entry just logged.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get journalSnackEdit;

  /// Snack bar when a one-tap log could not be saved.
  ///
  /// In en, this message translates to:
  /// **'Could not save to the journal.'**
  String get journalLogFailed;

  /// Title of the journal entry editor.
  ///
  /// In en, this message translates to:
  /// **'Journal entry'**
  String get journalEditorTitle;

  /// Editor label for the observation time.
  ///
  /// In en, this message translates to:
  /// **'Observed at'**
  String get journalFieldTime;

  /// Editor button that opens a time picker for the observation time.
  ///
  /// In en, this message translates to:
  /// **'Change time'**
  String get journalChangeTime;

  /// Editor label for the observing site snapshot.
  ///
  /// In en, this message translates to:
  /// **'Site'**
  String get journalFieldSite;

  /// Editor label for the equipment snapshot.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get journalFieldEquipment;

  /// Equipment value when the entry was logged without optics.
  ///
  /// In en, this message translates to:
  /// **'Naked eye'**
  String get journalEquipmentNakedEye;

  /// Equipment value when only the aperture is known.
  ///
  /// In en, this message translates to:
  /// **'{aperture} mm aperture'**
  String journalEquipmentAperture(String aperture);

  /// Editor label for the Moon snapshot.
  ///
  /// In en, this message translates to:
  /// **'Moon'**
  String get journalFieldMoon;

  /// Moon snapshot note when the Moon was down.
  ///
  /// In en, this message translates to:
  /// **'below the horizon'**
  String get journalMoonBelow;

  /// Editor label for the zenith sky brightness.
  ///
  /// In en, this message translates to:
  /// **'Sky brightness'**
  String get journalFieldSky;

  /// Sky brightness value with unit.
  ///
  /// In en, this message translates to:
  /// **'{value} mag/arcsec²'**
  String journalSkyValue(String value);

  /// Editor label for the weather snapshot.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get journalFieldWeather;

  /// Cloud cover in the weather snapshot.
  ///
  /// In en, this message translates to:
  /// **'cloud {pct}%'**
  String journalWeatherCloud(int pct);

  /// Relative humidity in the weather snapshot.
  ///
  /// In en, this message translates to:
  /// **'humidity {pct}%'**
  String journalWeatherHumidity(int pct);

  /// Weather snapshot placeholder when no forecast was stored.
  ///
  /// In en, this message translates to:
  /// **'No forecast was available'**
  String get journalWeatherNone;

  /// Editor heading over the automatically recorded snapshot.
  ///
  /// In en, this message translates to:
  /// **'Recorded conditions'**
  String get journalSnapshotHeading;

  /// Editor label of the observer's seeing rating.
  ///
  /// In en, this message translates to:
  /// **'Seeing'**
  String get journalSeeingLabel;

  /// Editor label of the observer's transparency rating.
  ///
  /// In en, this message translates to:
  /// **'Transparency'**
  String get journalTransparencyLabel;

  /// Beginner explanation of the seeing rating.
  ///
  /// In en, this message translates to:
  /// **'How steady were the stars? 1 is boiling, 5 is rock steady.'**
  String get journalSeeingHint;

  /// Beginner explanation of the transparency rating.
  ///
  /// In en, this message translates to:
  /// **'How clear was the sky? 1 is hazy, 5 is crystal clear.'**
  String get journalTransparencyHint;

  /// Rating word for 1 of 5.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get journalRating1;

  /// Rating word for 2 of 5.
  ///
  /// In en, this message translates to:
  /// **'Below average'**
  String get journalRating2;

  /// Rating word for 3 of 5.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get journalRating3;

  /// Rating word for 4 of 5.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get journalRating4;

  /// Rating word for 5 of 5.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get journalRating5;

  /// Rating placeholder when the observer has not rated.
  ///
  /// In en, this message translates to:
  /// **'Not rated'**
  String get journalRatingNone;

  /// Button that removes a seeing or transparency rating.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get journalRatingClear;

  /// Screen reader label of one rating button.
  ///
  /// In en, this message translates to:
  /// **'{label} {rating} of 5'**
  String journalRatingSemantics(String label, int rating);

  /// Editor text field label for a measured sky brightness.
  ///
  /// In en, this message translates to:
  /// **'Sky brightness (mag/arcsec²)'**
  String get journalSkyFieldLabel;

  /// Helper text under the sky brightness field.
  ///
  /// In en, this message translates to:
  /// **'Enter an SQM reading if you have one; prefilled with the model estimate, or left empty while the sky is still bright.'**
  String get journalSkyFieldHelp;

  /// Validation error of the sky brightness field.
  ///
  /// In en, this message translates to:
  /// **'Enter a value from 10 to 25, or leave it empty.'**
  String get journalSkyFieldError;

  /// Editor label of the free-form notes field.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get journalNotesLabel;

  /// Hint text of the notes field.
  ///
  /// In en, this message translates to:
  /// **'What did you see? Eyepiece, details, anything worth remembering.'**
  String get journalNotesHint;

  /// Editor heading of the photo attachments.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get journalPhotosHeading;

  /// Privacy note under the photo heading.
  ///
  /// In en, this message translates to:
  /// **'Photos stay on this device and are not uploaded.'**
  String get journalPhotosLocalNote;

  /// Button that picks a photo to attach.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get journalAddPhoto;

  /// Tooltip of the button removing one attached photo.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get journalRemovePhoto;

  /// Placeholder when an attached photo file is missing.
  ///
  /// In en, this message translates to:
  /// **'Photo file not found'**
  String get journalPhotoMissing;

  /// Error when no photo picker or app folder is available.
  ///
  /// In en, this message translates to:
  /// **'Photos cannot be attached on this device.'**
  String get journalPhotoUnavailable;

  /// Error when the picked file is not a supported image.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPG, PNG, WebP, GIF or BMP image.'**
  String get journalPhotoUnsupported;

  /// Error when the picked image is too large.
  ///
  /// In en, this message translates to:
  /// **'That image is larger than 40 MB.'**
  String get journalPhotoTooLarge;

  /// Error when the picked image could not be read.
  ///
  /// In en, this message translates to:
  /// **'The image could not be read.'**
  String get journalPhotoReadFailed;

  /// Error when copying the image failed.
  ///
  /// In en, this message translates to:
  /// **'The image could not be copied into the app folder.'**
  String get journalPhotoWriteFailed;

  /// Title of the native photo picker dialog (Windows).
  ///
  /// In en, this message translates to:
  /// **'Choose a photo for the journal'**
  String get journalPickerTitle;

  /// Editor primary action.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get journalSave;

  /// Editor action that deletes the entry.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get journalDelete;

  /// Title of the delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get journalDeleteConfirmTitle;

  /// Body of the delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'The entry and its photos in the app folder will be removed.'**
  String get journalDeleteConfirmBody;

  /// Confirm button of the delete dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get journalDeleteConfirm;

  /// Cancel button in journal dialogs.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get journalCancel;

  /// Editor error when saving failed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Your changes are still here; try again.'**
  String get journalSaveFailed;

  /// Editor body when the entry was deleted elsewhere.
  ///
  /// In en, this message translates to:
  /// **'This entry no longer exists.'**
  String get journalEntryMissing;

  /// Title of the dialog shown when leaving the editor with unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get journalDiscardTitle;

  /// Body of the discard-changes dialog.
  ///
  /// In en, this message translates to:
  /// **'Notes, ratings, photos and sketches added here will not be kept.'**
  String get journalDiscardBody;

  /// Confirm button of the discard-changes dialog.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get journalDiscard;

  /// Cancel button of the discard-changes dialog.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get journalKeepEditing;

  /// Title of the journal achievements and statistics page.
  ///
  /// In en, this message translates to:
  /// **'Achievements & stats'**
  String get journalAchievementsTitle;

  /// Button label on the journal page that opens achievements and statistics.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get journalAchievementsButton;

  /// Section heading for catalogue collection progress.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get journalAchievementsHeading;

  /// Title for the Messier 110 collection.
  ///
  /// In en, this message translates to:
  /// **'Messier'**
  String get journalAchievementsMessier;

  /// Title for the Caldwell 109 collection.
  ///
  /// In en, this message translates to:
  /// **'Caldwell'**
  String get journalAchievementsCaldwell;

  /// Title for the Herschel 400 collection.
  ///
  /// In en, this message translates to:
  /// **'Herschel 400'**
  String get journalAchievementsHerschel400;

  /// Title for the OBAFGKM spectral class collection.
  ///
  /// In en, this message translates to:
  /// **'Spectral classes'**
  String get journalAchievementsSpectral;

  /// Observed count over total count in a collection.
  ///
  /// In en, this message translates to:
  /// **'{observed} / {total}'**
  String journalAchievementsProgress(int observed, int total);

  /// Shown when a catalogue collection has been completed.
  ///
  /// In en, this message translates to:
  /// **'Completed {date}'**
  String journalAchievementsCompletedOn(String date);

  /// Number of unobserved items left in a collection.
  ///
  /// In en, this message translates to:
  /// **'{count} remaining'**
  String journalAchievementsMissingCount(int count);

  /// Toggle label to expand the unobserved items list.
  ///
  /// In en, this message translates to:
  /// **'Show remaining'**
  String get journalAchievementsShowMissing;

  /// Toggle label to collapse the unobserved items list.
  ///
  /// In en, this message translates to:
  /// **'Hide remaining'**
  String get journalAchievementsHideMissing;

  /// Shown inside a collection when no items remain.
  ///
  /// In en, this message translates to:
  /// **'Every item in this list has been logged.'**
  String get journalAchievementsCompleteAll;

  /// Section heading for consecutive observing streaks.
  ///
  /// In en, this message translates to:
  /// **'Streaks'**
  String get journalStreakHeading;

  /// Label for consecutive days with a solar observation.
  ///
  /// In en, this message translates to:
  /// **'Solar observing streak'**
  String get journalStreakSolarTitle;

  /// Metric label for current streak length.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get journalStreakCurrent;

  /// Metric label for longest streak length.
  ///
  /// In en, this message translates to:
  /// **'Longest'**
  String get journalStreakLongest;

  /// Metric label for distinct days with a solar observation.
  ///
  /// In en, this message translates to:
  /// **'Total solar days'**
  String get journalStreakTotalDays;

  /// Metric label for longest run of consecutive observing evenings.
  ///
  /// In en, this message translates to:
  /// **'Longest night streak'**
  String get journalStreakNightLongest;

  /// Streak length in days.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String journalStreakDays(int days);

  /// Date range of the longest solar streak.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String journalStreakRange(String start, String end);

  /// Label for solar streak milestone markers.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get journalStreakMilestones;

  /// Single milestone marker label in days.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String journalStreakMilestoneItem(int days);

  /// Shows the next solar streak milestone target.
  ///
  /// In en, this message translates to:
  /// **'Next milestone: {days} consecutive days'**
  String journalStreakNextMilestone(int days);

  /// Shown when the longest solar streak is 30 days or more.
  ///
  /// In en, this message translates to:
  /// **'All solar streak milestones reached.'**
  String get journalStreakAllMilestones;

  /// Section heading for summary statistics computed from the journal.
  ///
  /// In en, this message translates to:
  /// **'Journal statistics'**
  String get journalStatsHeading;

  /// Calm note shown at the top of the statistics page when the journal is empty.
  ///
  /// In en, this message translates to:
  /// **'No observations logged yet. Once you record targets from Tonight, Solar or Spectrum, progress and statistics appear here.'**
  String get journalStatsEmpty;

  /// Stat label: total journal entries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get journalStatsEntries;

  /// Stat label: distinct observed targets.
  ///
  /// In en, this message translates to:
  /// **'Distinct targets'**
  String get journalStatsTargets;

  /// Stat label: distinct observing evenings.
  ///
  /// In en, this message translates to:
  /// **'Observing nights'**
  String get journalStatsNights;

  /// Stat label: distinct observing sites.
  ///
  /// In en, this message translates to:
  /// **'Sites'**
  String get journalStatsSites;

  /// Stat label: entries that include at least one photo.
  ///
  /// In en, this message translates to:
  /// **'With photos'**
  String get journalStatsPhotos;

  /// Stat label: first to last observing evening.
  ///
  /// In en, this message translates to:
  /// **'Span'**
  String get journalStatsSpan;

  /// Subheading for average seeing, transparency and darkest sky.
  ///
  /// In en, this message translates to:
  /// **'Recorded conditions'**
  String get journalStatsConditionsHeading;

  /// Stat label: mean seeing rating (1 to 5).
  ///
  /// In en, this message translates to:
  /// **'Average seeing'**
  String get journalStatsAvgSeeing;

  /// Stat label: mean transparency rating (1 to 5).
  ///
  /// In en, this message translates to:
  /// **'Average transparency'**
  String get journalStatsAvgTransparency;

  /// Stat label: highest recorded mag/arcsec².
  ///
  /// In en, this message translates to:
  /// **'Darkest sky'**
  String get journalStatsDarkestSky;

  /// Subheading for entry counts grouped by night, solar and spectrum.
  ///
  /// In en, this message translates to:
  /// **'By module'**
  String get journalStatsByKindHeading;

  /// Module label for night-sky journal entries.
  ///
  /// In en, this message translates to:
  /// **'Night sky'**
  String get journalStatsKindNight;

  /// Module label for solar journal entries.
  ///
  /// In en, this message translates to:
  /// **'Solar'**
  String get journalStatsKindSolar;

  /// Module label for spectrum journal entries.
  ///
  /// In en, this message translates to:
  /// **'Spectrum'**
  String get journalStatsKindSpectrum;

  /// Subheading for distinct target counts grouped by category.
  ///
  /// In en, this message translates to:
  /// **'Targets by category'**
  String get journalStatsByCategoryHeading;

  /// Category label for targets without a specific category.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get journalStatsCategoryOther;

  /// Subheading for the most frequently observed targets.
  ///
  /// In en, this message translates to:
  /// **'Most observed'**
  String get journalStatsMostObservedHeading;

  /// Nights and entry count for a most-observed target row.
  ///
  /// In en, this message translates to:
  /// **'{nights, plural, =1{1 night} other{{nights} nights}} · {entries, plural, =1{1 entry} other{{entries} entries}}'**
  String journalStatsTargetCount(int nights, int entries);

  /// Subheading for entries and nights per month.
  ///
  /// In en, this message translates to:
  /// **'Monthly activity'**
  String get journalStatsMonthlyHeading;

  /// Entry and night count in a monthly activity row.
  ///
  /// In en, this message translates to:
  /// **'{entries, plural, =1{1 entry} other{{entries} entries}} · {nights, plural, =1{1 night} other{{nights} nights}}'**
  String journalStatsMonthSummary(int entries, int nights);

  /// Screen title and navigation label for privacy settings, privacy notice, and shared lists.
  ///
  /// In en, this message translates to:
  /// **'Privacy & sharing'**
  String get privacyTitle;

  /// Subtitle on DisplayPage linking to the privacy & sharing screen.
  ///
  /// In en, this message translates to:
  /// **'Coordinate fuzzing for sync and sharing, plain-language privacy notice, and imported lists.'**
  String get privacySettingsEntryDesc;

  /// Section heading for coordinate fuzzing settings.
  ///
  /// In en, this message translates to:
  /// **'Observing site privacy'**
  String get privacyLocationHeading;

  /// Toggle label for fuzzing coordinates before pushing to cloud sync.
  ///
  /// In en, this message translates to:
  /// **'Fuzz site coordinates during sync'**
  String get privacySyncFuzzTitle;

  /// Explanation under the sync coordinate fuzzing toggle.
  ///
  /// In en, this message translates to:
  /// **'Your local database keeps exact coordinates. When enabled, coordinates pushed to cloud sync are snapped to the grid below.'**
  String get privacySyncFuzzDesc;

  /// Subheading for choosing sync coordinate fuzzing grid.
  ///
  /// In en, this message translates to:
  /// **'Sync coordinate precision'**
  String get privacySyncPrecisionLabel;

  /// Hint under sync coordinate precision explaining that tightening precision triggers a re-upload on next sync.
  ///
  /// In en, this message translates to:
  /// **'After choosing a coarser precision, the next sync re-uploads existing sites and journal entries at the new precision.'**
  String get privacySyncPrecisionReuploadHint;

  /// Subheading for default location privacy when sharing an observing list.
  ///
  /// In en, this message translates to:
  /// **'Default location in shared lists'**
  String get privacyShareDefaultLabel;

  /// Option label: keep exact coordinates without fuzzing.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get privacyPrecisionExact;

  /// Option label: fuzz coordinates to 0.01 degree (~1 km).
  ///
  /// In en, this message translates to:
  /// **'Approx. 1 km (0.01°)'**
  String get privacyPrecisionApprox1km;

  /// Option label: fuzz coordinates to 0.1 degree (~10 km).
  ///
  /// In en, this message translates to:
  /// **'Approx. 10 km (0.1°)'**
  String get privacyPrecisionApprox10km;

  /// Option label: fuzz coordinates to 0.5 degree (~50 km).
  ///
  /// In en, this message translates to:
  /// **'Approx. 50 km (0.5°)'**
  String get privacyPrecisionApprox50km;

  /// Default sharing option: omit site name and coordinates.
  ///
  /// In en, this message translates to:
  /// **'Omit location (private)'**
  String get privacyShareOmit;

  /// Concrete preview showing how an example coordinate is rounded.
  ///
  /// In en, this message translates to:
  /// **'Example: {from} → {to}'**
  String privacyFuzzPreviewLabel(String from, String to);

  /// Section heading for the plain-language privacy notice.
  ///
  /// In en, this message translates to:
  /// **'How Star Note handles your data'**
  String get privacyNoticeHeading;

  /// Privacy notice item title: local storage.
  ///
  /// In en, this message translates to:
  /// **'Local-first storage'**
  String get privacyNoticeLocalTitle;

  /// Privacy notice item body: local storage.
  ///
  /// In en, this message translates to:
  /// **'Saved sites, equipment profiles, observing journal entries, and preferences are stored in a local SQLite database on this device.'**
  String get privacyNoticeLocalBody;

  /// Privacy notice item title: private sites.
  ///
  /// In en, this message translates to:
  /// **'Observing sites are private by default'**
  String get privacyNoticeSitesTitle;

  /// Privacy notice item body: private sites.
  ///
  /// In en, this message translates to:
  /// **'Shared observing lists omit site names and coordinates unless you opt in. Cloud sync fuzzes site and journal coordinates by default, with selectable precision.'**
  String get privacyNoticeSitesBody;

  /// Privacy notice item title: local photos.
  ///
  /// In en, this message translates to:
  /// **'Journal photos stay on this device'**
  String get privacyNoticePhotosTitle;

  /// Privacy notice item body: local photos.
  ///
  /// In en, this message translates to:
  /// **'Attached photos and sketches are copied into the app\'s private folder and are not uploaded during cloud sync by default.'**
  String get privacyNoticePhotosBody;

  /// Privacy notice item title: external network requests.
  ///
  /// In en, this message translates to:
  /// **'Optional network requests'**
  String get privacyNoticeNetworkTitle;

  /// Privacy notice item body: external network requests.
  ///
  /// In en, this message translates to:
  /// **'Star Note includes no analytics, advertising, or tracking SDKs. Network requests happen only for features you use: Open-Meteo weather (optional toggle, coordinates rounded to 0.01°), Nominatim place search when you search, OpenStreetMap tiles when you open the map picker, NOAA, SDO and GONG solar feeds on the Solar tab, CelesTrak orbital elements when you open satellite passes, Minor Planet Center elements when you open comets and asteroids, optional update checks, Google Firebase authentication when you sign in (identitytoolkit.googleapis.com and securetoken.googleapis.com; sends your email and password, or opens accounts.google.com in your browser for Google sign-in), cloud sync while signed in (firestore.googleapis.com; while you are signed in, sites, equipment and journal entries upload automatically when the app starts, when you return to it, and about 30 seconds after a change, with coordinates fuzzed per your privacy settings and original photos never uploaded), and the optional Claude AI guide once you add your own key (api.anthropic.com; sends your question and tonight\'s summary with coordinates rounded to 0.01° and no site name; when you ask it to tidy a journal note: the note text, target name and observing conditions, without site, coordinates, photos or sketches). With system notifications turned on, reminders also check while the app is in use or (on Android) in the background: they download forecasts under the same weather setting and, if you have used the satellite page, refresh CelesTrak orbit data.'**
  String get privacyNoticeNetworkBody;

  /// Privacy notice item title: keys and credentials.
  ///
  /// In en, this message translates to:
  /// **'Account and keys'**
  String get privacyNoticeKeysTitle;

  /// Privacy notice item body: keys and credentials.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is optional; Star Note works offline without an account. If you sign in or enable the AI observing guide, your sign-in tokens and Anthropic API key are stored only in the system\'s secure storage (Windows Credential Manager, Android Keystore) and are never synced, uploaded, or written to settings or log files.'**
  String get privacyNoticeKeysBody;

  /// Section heading for locally imported shared observing lists.
  ///
  /// In en, this message translates to:
  /// **'Imported shared lists'**
  String get privacyImportedHeading;

  /// Empty state when no shared lists have been imported.
  ///
  /// In en, this message translates to:
  /// **'No shared lists imported yet. Use Import list to open a JSON or CSV file from a fellow observer.'**
  String get privacyImportedEmpty;

  /// Target count label on an imported shared list row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 target} other{{count} targets}}'**
  String privacyImportedCount(int count);

  /// Tooltip for removing an imported shared list.
  ///
  /// In en, this message translates to:
  /// **'Remove imported list'**
  String get privacyDeleteImportedTooltip;

  /// Button label on TonightPage to open the share observing list dialog.
  ///
  /// In en, this message translates to:
  /// **'Share list'**
  String get shareListButton;

  /// Title of the share observing list dialog.
  ///
  /// In en, this message translates to:
  /// **'Share observing list'**
  String get shareListDialogTitle;

  /// Subheading for choosing share file format.
  ///
  /// In en, this message translates to:
  /// **'File format'**
  String get shareListFormatHeading;

  /// Share format option: save both a Star Note JSON file and a readable CSV file.
  ///
  /// In en, this message translates to:
  /// **'JSON + CSV'**
  String get shareListFormatBoth;

  /// Description for JSON + CSV share format.
  ///
  /// In en, this message translates to:
  /// **'Creates both a Star Note JSON file (for re-importing) and a readable CSV table.'**
  String get shareListFormatBothDesc;

  /// Share format option: JSON only.
  ///
  /// In en, this message translates to:
  /// **'Star Note JSON (.json)'**
  String get shareListFormatJson;

  /// Description for JSON share format.
  ///
  /// In en, this message translates to:
  /// **'Structured file with optional note and location privacy metadata; can be re-imported directly.'**
  String get shareListFormatJsonDesc;

  /// Share format option: readable CSV only.
  ///
  /// In en, this message translates to:
  /// **'Readable CSV (.csv)'**
  String get shareListFormatCsv;

  /// Description for CSV share format.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet-ready UTF-8 table that can also be imported back into Star Note. No location or note.'**
  String get shareListFormatCsvDesc;

  /// Subheading for choosing location privacy in the share dialog.
  ///
  /// In en, this message translates to:
  /// **'Location privacy'**
  String get shareListLocationHeading;

  /// Preview line when location is omitted from a shared list.
  ///
  /// In en, this message translates to:
  /// **'Site name and coordinates will not be included.'**
  String get shareListLocationOmittedPreview;

  /// Preview line when location is fuzzed in a shared list.
  ///
  /// In en, this message translates to:
  /// **'Approximate coordinates only ({coords}); site name omitted.'**
  String shareListLocationFuzzedPreview(String coords);

  /// Preview line when exact location is included in a shared list.
  ///
  /// In en, this message translates to:
  /// **'Exact site coordinates ({name}: {coords}).'**
  String shareListLocationExactPreview(String name, String coords);

  /// Text field label for an optional note included in a shared JSON list.
  ///
  /// In en, this message translates to:
  /// **'Note for recipient (optional)'**
  String get shareListNoteLabel;

  /// Hint text for the optional share note field.
  ///
  /// In en, this message translates to:
  /// **'Short observing note or meeting time'**
  String get shareListNoteHint;

  /// Primary action button in the share observing list dialog.
  ///
  /// In en, this message translates to:
  /// **'Create share file'**
  String get shareListSaveAction;

  /// Confirmation heading after creating shared list file(s).
  ///
  /// In en, this message translates to:
  /// **'Share file created'**
  String get shareListSavedTitle;

  /// Confirmation summary after saving share files.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file saved} other{{count} files saved}} ({targets, plural, =1{1 target} other{{targets} targets}})'**
  String shareListSavedSummary(int count, int targets);

  /// Link in share dialog opening Privacy & sharing.
  ///
  /// In en, this message translates to:
  /// **'Privacy settings'**
  String get shareListOpenPrivacy;

  /// Button label to open the import shared observing list dialog.
  ///
  /// In en, this message translates to:
  /// **'Import list'**
  String get importListButton;

  /// Title of the import shared observing list dialog.
  ///
  /// In en, this message translates to:
  /// **'Import shared list'**
  String get importListDialogTitle;

  /// Import mode tab: load from local file path.
  ///
  /// In en, this message translates to:
  /// **'From file path'**
  String get importListModeFile;

  /// Import mode tab when the native file picker is available.
  ///
  /// In en, this message translates to:
  /// **'From file'**
  String get importListModeFilePicker;

  /// Button that opens the native file picker to select a shared observing list.
  ///
  /// In en, this message translates to:
  /// **'Choose file (.json / .csv)'**
  String get importListChooseFileButton;

  /// Helper text shown before a user picks a shared list file.
  ///
  /// In en, this message translates to:
  /// **'No file selected yet (up to 4 MB).'**
  String get importListNoFileSelected;

  /// Displays the name of the file chosen via the native picker.
  ///
  /// In en, this message translates to:
  /// **'Selected: {name}'**
  String importListSelectedFile(String name);

  /// Validation error when the user clicks Import without choosing a file.
  ///
  /// In en, this message translates to:
  /// **'Choose a .json or .csv file first.'**
  String get importListErrorNoFileSelected;

  /// Error when the selected shared list file is larger than 4 MB.
  ///
  /// In en, this message translates to:
  /// **'File exceeds the 4 MB limit and cannot be imported.'**
  String get importListErrorTooLarge;

  /// Import mode tab: paste JSON or CSV text directly.
  ///
  /// In en, this message translates to:
  /// **'Paste JSON or CSV'**
  String get importListModePaste;

  /// Text field label for local file path in import dialog.
  ///
  /// In en, this message translates to:
  /// **'File path (.json or .csv)'**
  String get importListPathLabel;

  /// Hint text for the file path field in import dialog.
  ///
  /// In en, this message translates to:
  /// **'Path to a shared Star Note JSON or CSV file'**
  String get importListPathHint;

  /// Text field label for pasted JSON or CSV content.
  ///
  /// In en, this message translates to:
  /// **'JSON or CSV content'**
  String get importListPasteLabel;

  /// Hint text for pasted JSON or CSV content.
  ///
  /// In en, this message translates to:
  /// **'Paste the contents of a shared .json or .csv file'**
  String get importListPasteHint;

  /// Primary confirm button in import shared list dialog.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importListConfirmAction;

  /// Validation error when import input is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter a file path or paste JSON/CSV content first.'**
  String get importListErrorEmpty;

  /// Error when the specified file path cannot be read.
  ///
  /// In en, this message translates to:
  /// **'File not found or unreadable.'**
  String get importListErrorNotFound;

  /// Error when imported JSON or CSV is malformed or unsupported.
  ///
  /// In en, this message translates to:
  /// **'Could not parse this list. Make sure it is a valid Star Note JSON or CSV file.'**
  String get importListErrorFormat;

  /// Fallback AppBar title for viewing an imported shared list.
  ///
  /// In en, this message translates to:
  /// **'Shared list'**
  String get sharedListDetailTitle;

  /// Badge when a shared list has no location data.
  ///
  /// In en, this message translates to:
  /// **'Location omitted (private)'**
  String get sharedListLocationOmitted;

  /// Badge when a shared list includes fuzzed coordinates.
  ///
  /// In en, this message translates to:
  /// **'Approximate location (~{km} km): {coords}'**
  String sharedListLocationApprox(int km, String coords);

  /// Badge when a shared list includes exact coordinates.
  ///
  /// In en, this message translates to:
  /// **'Location: {coords}'**
  String sharedListLocationExact(String coords);

  /// Shown when an imported shared list contains zero targets.
  ///
  /// In en, this message translates to:
  /// **'This shared list has no targets.'**
  String get sharedListEmptyItems;

  /// File type filter label for Star Note JSON/CSV lists in the Windows open-file dialog.
  ///
  /// In en, this message translates to:
  /// **'Star Note lists'**
  String get importListFilterLists;

  /// All-files filter label in the Windows open-file dialog.
  ///
  /// In en, this message translates to:
  /// **'All files'**
  String get importListFilterAll;

  /// File type filter label for images in the Windows open-file dialog when adding a journal photo.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get journalPhotoFilterImages;

  /// Title of the in-app reminder center screen.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersTitle;

  /// Navigation entry for the reminder center.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersMenuAction;

  /// Section heading for due, undismissed reminders.
  ///
  /// In en, this message translates to:
  /// **'Active reminders'**
  String get remindersSectionActive;

  /// Section heading for future scheduled reminders.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get remindersSectionUpcoming;

  /// Section heading for dismissed reminders.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get remindersSectionDismissed;

  /// Section heading for reminder rule toggles.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get remindersSectionRules;

  /// Empty state body in the reminder center.
  ///
  /// In en, this message translates to:
  /// **'No reminders match right now. Clear dark nights, approaching events, and clearing forecasts will appear here.'**
  String get remindersEmpty;

  /// Banner shown when reminder settings cannot be persisted across restarts.
  ///
  /// In en, this message translates to:
  /// **'Local storage is unavailable. Reminder settings and dismissed items apply only for this session.'**
  String get remindersSessionOnlyBanner;

  /// Banner shown when saving reminder settings fails.
  ///
  /// In en, this message translates to:
  /// **'Could not save reminder settings. Try again later.'**
  String get remindersSaveFailedBanner;

  /// Notice when no observing site is selected in the reminder center.
  ///
  /// In en, this message translates to:
  /// **'No observing site selected. Reminders need a site to be calculated.'**
  String get remindersNoSiteNote;

  /// Plain-language privacy and scope note in the reminder center.
  ///
  /// In en, this message translates to:
  /// **'Reminder rules, dismissed items, and delivered history stay on this device and are not synced.'**
  String get remindersLocalOnlyNote;

  /// Button to dismiss a reminder.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get remindersDismissAction;

  /// Button to restore a dismissed reminder.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get remindersRestoreAction;

  /// Title for a clear sky + new moon reminder.
  ///
  /// In en, this message translates to:
  /// **'Clear new-moon night'**
  String get remindersClearNewMoonTitle;

  /// Summary metrics for a clear new-moon night reminder.
  ///
  /// In en, this message translates to:
  /// **'Cloud {cloud}% · Moon {moon}% · ~{hours} h clear'**
  String remindersClearNewMoonSummary(String cloud, String moon, String hours);

  /// Title for a weather-improving reminder.
  ///
  /// In en, this message translates to:
  /// **'Forecast clearing'**
  String get remindersWeatherImprovingTitle;

  /// Summary metrics for a weather-improving reminder.
  ///
  /// In en, this message translates to:
  /// **'Cloud cover dropped from {prev}% to {curr}%'**
  String remindersWeatherImprovingSummary(String prev, String curr);

  /// Title for a solar eclipse reminder.
  ///
  /// In en, this message translates to:
  /// **'Solar eclipse ({kind})'**
  String remindersEventSolarEclipse(String kind);

  /// Title for a Mercury transit reminder.
  ///
  /// In en, this message translates to:
  /// **'Mercury transit'**
  String get remindersEventTransitMercury;

  /// Title for a Venus transit reminder.
  ///
  /// In en, this message translates to:
  /// **'Venus transit'**
  String get remindersEventTransitVenus;

  /// Fallback title for a generic astronomical event reminder.
  ///
  /// In en, this message translates to:
  /// **'Astronomical event'**
  String get remindersEventOther;

  /// Reminder title for a meteor shower maximum
  ///
  /// In en, this message translates to:
  /// **'{name} maximum'**
  String remindersEventMeteorPeak(String name);

  /// Reminder title for a space station pass
  ///
  /// In en, this message translates to:
  /// **'{name} pass'**
  String remindersEventStationPass(String name);

  /// Start time and peak altitude of a pass
  ///
  /// In en, this message translates to:
  /// **'Starts: {time} · highest {elevation}°'**
  String remindersEventPassSummary(String time, String elevation);

  /// Event start timestamp line in a reminder row.
  ///
  /// In en, this message translates to:
  /// **'Starts: {time}'**
  String remindersEventStartsAt(String time);

  /// Scheduled notification time line in a reminder row.
  ///
  /// In en, this message translates to:
  /// **'Scheduled: {time}'**
  String remindersScheduledAt(String time);

  /// Total solar eclipse label.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get remindersEclipseKindTotal;

  /// Annular solar eclipse label.
  ///
  /// In en, this message translates to:
  /// **'Annular'**
  String get remindersEclipseKindAnnular;

  /// Partial solar eclipse label.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get remindersEclipseKindPartial;

  /// Hybrid solar eclipse label.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get remindersEclipseKindHybrid;

  /// Toggle label for the clear new-moon rule.
  ///
  /// In en, this message translates to:
  /// **'Clear night near new moon, tonight or tomorrow'**
  String get remindersRuleClearNewMoon;

  /// Threshold hint for the clear new-moon rule.
  ///
  /// In en, this message translates to:
  /// **'Cloud ≤ {cloud}%, moon ≤ {moon}%'**
  String remindersRuleClearNewMoonHint(String cloud, String moon);

  /// Toggle label for the event-starting rule.
  ///
  /// In en, this message translates to:
  /// **'Before astronomical events'**
  String get remindersRuleEventStarting;

  /// Threshold hint for the event-starting rule.
  ///
  /// In en, this message translates to:
  /// **'{hours} h before start (next {days} days); space station passes 10 min before'**
  String remindersRuleEventStartingHint(String hours, String days);

  /// Toggle label for the weather-improving rule.
  ///
  /// In en, this message translates to:
  /// **'Forecast improving'**
  String get remindersRuleWeatherImproving;

  /// Threshold hint for the weather-improving rule.
  ///
  /// In en, this message translates to:
  /// **'Drop ≥ {drop}%, ending ≤ {max}% cloud'**
  String remindersRuleWeatherImprovingHint(String drop, String max);

  /// Solar observing eye-safety warning shown on solar eclipse and planetary transit reminder rows.
  ///
  /// In en, this message translates to:
  /// **'Looking at the Sun can damage your eyes. Use only a certified front-aperture solar filter or eclipse glasses, and read the solar safety guide first.'**
  String get remindersSolarSafetyLine;

  /// Action button on a solar reminder row that opens the Solar observing section.
  ///
  /// In en, this message translates to:
  /// **'Solar page'**
  String get remindersOpenSolarAction;

  /// Section heading for OS-level notification settings in the reminder center.
  ///
  /// In en, this message translates to:
  /// **'System notifications'**
  String get remindersSectionSystemNotifications;

  /// Toggle label for enabling OS notifications for due reminders.
  ///
  /// In en, this message translates to:
  /// **'Send system notifications'**
  String get remindersSystemSwitchTitle;

  /// Subtitle shown when system notification permission is granted.
  ///
  /// In en, this message translates to:
  /// **'Permission granted. Due reminders are sent once per ID.'**
  String get remindersSystemPermissionGranted;

  /// Subtitle shown when system notification permission has not been granted.
  ///
  /// In en, this message translates to:
  /// **'Permission not granted yet. Enable it to receive OS alerts.'**
  String get remindersSystemPermissionDenied;

  /// Banner text shown when notification permission is permanently denied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked in system settings. Enable them there to receive alerts.'**
  String get remindersSystemPermissionPermanentlyDenied;

  /// Notice shown when the current platform has no wired notification backend.
  ///
  /// In en, this message translates to:
  /// **'System notifications are not available on this platform yet. Reminders still appear in this list.'**
  String get remindersSystemUnsupported;

  /// Button label requesting OS notification permission.
  ///
  /// In en, this message translates to:
  /// **'Grant permission'**
  String get remindersRequestPermissionAction;

  /// Button label that dispatches a one-off test notification.
  ///
  /// In en, this message translates to:
  /// **'Send test notification'**
  String get remindersSendTestAction;

  /// Title of the test notification payload.
  ///
  /// In en, this message translates to:
  /// **'Star Note reminder test'**
  String get remindersTestNotificationTitle;

  /// Body of the test notification payload.
  ///
  /// In en, this message translates to:
  /// **'System notifications are working for this device.'**
  String get remindersTestNotificationBody;

  /// Feedback text after a test notification is accepted by the OS.
  ///
  /// In en, this message translates to:
  /// **'Test notification sent.'**
  String get remindersTestNotificationSent;

  /// Feedback text when a test notification fails or is denied.
  ///
  /// In en, this message translates to:
  /// **'Could not send test notification. Check notification permission.'**
  String get remindersTestNotificationFailed;

  /// Title of the AI assistant and Claude API key settings screen.
  ///
  /// In en, this message translates to:
  /// **'AI assistant (Claude API)'**
  String get aiSettingsTitle;

  /// Short subtitle shown on the settings entry row that opens the AI settings screen.
  ///
  /// In en, this message translates to:
  /// **'Bring your own Claude API key for observing guides and Q&A.'**
  String get aiSettingsEntryDesc;

  /// Section heading for the current API key status.
  ///
  /// In en, this message translates to:
  /// **'API key status'**
  String get aiSettingsStatusHeading;

  /// Status text shown when a Claude API key is saved in OS secure storage.
  ///
  /// In en, this message translates to:
  /// **'Saved in device secure storage'**
  String get aiSettingsStatusSaved;

  /// Status text shown when no Claude API key is saved.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get aiSettingsStatusNotSet;

  /// Notice shown when the platform has no supported OS secure storage backend.
  ///
  /// In en, this message translates to:
  /// **'Secure storage is unavailable on this platform. Keys are not stored in plain text.'**
  String get aiSettingsStatusUnsupported;

  /// Section heading for entering or replacing the Anthropic Claude API key.
  ///
  /// In en, this message translates to:
  /// **'Anthropic API key'**
  String get aiSettingsKeyHeading;

  /// Label of the API key text input field.
  ///
  /// In en, this message translates to:
  /// **'Claude API key'**
  String get aiSettingsKeyLabel;

  /// Placeholder hint inside the API key text input field.
  ///
  /// In en, this message translates to:
  /// **'sk-ant-...'**
  String get aiSettingsKeyHint;

  /// Helper text shown below the input field when a key is already saved.
  ///
  /// In en, this message translates to:
  /// **'Enter a new key to replace the saved key.'**
  String get aiSettingsKeyReplaceHint;

  /// Toggle button label to reveal the API key currently typed in the input field.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get aiSettingsKeyShow;

  /// Toggle button label to mask the API key currently typed in the input field.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get aiSettingsKeyHide;

  /// Primary button to save the entered API key into OS secure storage.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get aiSettingsSaveAction;

  /// Button to verify the entered or saved API key against Anthropic's Messages API.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get aiSettingsTestAction;

  /// Button label shown while a connection test is in progress.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get aiSettingsTestingAction;

  /// Button to delete the saved API key from OS secure storage.
  ///
  /// In en, this message translates to:
  /// **'Delete key'**
  String get aiSettingsDeleteAction;

  /// Title of the confirmation dialog before deleting the stored Claude API key.
  ///
  /// In en, this message translates to:
  /// **'Delete Claude API key'**
  String get aiSettingsDeleteDialogTitle;

  /// Explanation inside the delete API key confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'This removes the key from this device\'s secure storage. AI features will stay off until you enter another key.'**
  String get aiSettingsDeleteDialogBody;

  /// Confirm button in the delete API key dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get aiSettingsDeleteConfirm;

  /// Feedback banner shown after the API key is saved.
  ///
  /// In en, this message translates to:
  /// **'Key saved to device secure storage.'**
  String get aiSettingsFeedbackSaved;

  /// Feedback banner shown after the API key is deleted.
  ///
  /// In en, this message translates to:
  /// **'Saved key deleted.'**
  String get aiSettingsFeedbackDeleted;

  /// Feedback banner shown when the Claude API connection test succeeds.
  ///
  /// In en, this message translates to:
  /// **'Connection verified ({model}).'**
  String aiSettingsFeedbackTestOk(String model);

  /// Feedback banner shown when saving or testing without a key.
  ///
  /// In en, this message translates to:
  /// **'Enter an API key first.'**
  String get aiSettingsFeedbackMissingKey;

  /// Feedback banner shown when key format is invalid or HTTP 401/403 is returned.
  ///
  /// In en, this message translates to:
  /// **'The API key is invalid or was rejected by Anthropic.'**
  String get aiSettingsFeedbackInvalidKey;

  /// Feedback banner shown when the Anthropic account has insufficient credits or billing quota.
  ///
  /// In en, this message translates to:
  /// **'Anthropic account credit or billing quota is exhausted.'**
  String get aiSettingsFeedbackQuotaExceeded;

  /// Feedback banner shown on HTTP 429 rate limit without a Retry-After duration.
  ///
  /// In en, this message translates to:
  /// **'Rate limit reached. Try again shortly.'**
  String get aiSettingsFeedbackRateLimited;

  /// Feedback banner shown on HTTP 429 rate limit with a Retry-After duration in seconds.
  ///
  /// In en, this message translates to:
  /// **'Rate limit reached. Try again in {seconds} s.'**
  String aiSettingsFeedbackRateLimitedRetry(String seconds);

  /// Feedback banner shown on HTTP 529/503 overload.
  ///
  /// In en, this message translates to:
  /// **'Anthropic\'s service is temporarily busy. Try again later.'**
  String get aiSettingsFeedbackOverloaded;

  /// Feedback banner shown when the device is offline or TLS/DNS fails.
  ///
  /// In en, this message translates to:
  /// **'Could not reach api.anthropic.com. Check your network connection.'**
  String get aiSettingsFeedbackOffline;

  /// Feedback banner shown when the request times out.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out. Try again when the network is steady.'**
  String get aiSettingsFeedbackTimeout;

  /// Feedback banner shown when the configured Claude model returns 404 not_found_error.
  ///
  /// In en, this message translates to:
  /// **'The Claude model this version uses is no longer available. Please update Star Note.'**
  String get aiSettingsFeedbackModelUnavailable;

  /// Feedback banner shown on HTTP 5xx or unexpected protocol error.
  ///
  /// In en, this message translates to:
  /// **'Anthropic returned a service error. Try again later.'**
  String get aiSettingsFeedbackServerError;

  /// Feedback banner shown when OS secure storage throws an error.
  ///
  /// In en, this message translates to:
  /// **'Could not access device secure storage.'**
  String get aiSettingsFeedbackStorageError;

  /// Section heading for privacy and data grounding notes on the AI settings screen.
  ///
  /// In en, this message translates to:
  /// **'How your key and data are handled'**
  String get aiSettingsNotesHeading;

  /// Privacy note explaining local-only secure storage of the Claude API key.
  ///
  /// In en, this message translates to:
  /// **'Stored only in this device\'s secure storage (Windows Credential Manager or Android Keystore). Never synced or sent to Star Note.'**
  String get aiSettingsNoteStorage;

  /// Note explaining direct Anthropic API calls and user billing.
  ///
  /// In en, this message translates to:
  /// **'Requests are sent directly over HTTPS to api.anthropic.com and billed to your own Anthropic account. Each request includes your question and tonight\'s observing summary (coordinates rounded to 0.01°, date, equipment, and target list). Tidying a journal note sends only the note text, target name and observing conditions.'**
  String get aiSettingsNoteBilling;

  /// Note explaining that astronomical data is computed locally and solar safety rules always apply.
  ///
  /// In en, this message translates to:
  /// **'Sky positions, times, and scores always come from the local calculation engine. AI only interprets those figures and never bypasses solar filter safety checks.'**
  String get aiSettingsNoteGrounding;

  /// AppBar title for the Tonight AI observing guide and Q&A screen.
  ///
  /// In en, this message translates to:
  /// **'Tonight\'s guide and Q&A'**
  String get aiGuideTitle;

  /// AppBar title when the AI guide is scoped to a single target.
  ///
  /// In en, this message translates to:
  /// **'Target observing Q&A'**
  String get aiGuideTargetTitle;

  /// Button on the Tonight screen that opens the AI observing guide (hidden when no API key is configured).
  ///
  /// In en, this message translates to:
  /// **'Tonight\'s guide'**
  String get aiGuideTonightButton;

  /// Button on the target detail screen that opens the AI guide for that target (hidden when no API key is configured).
  ///
  /// In en, this message translates to:
  /// **'Ask about this target'**
  String get aiGuideTargetButton;

  /// AppBar action to clear the current AI guide conversation.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get aiGuideClearAction;

  /// Heading shown when the AI guide page is opened without a saved Claude API key.
  ///
  /// In en, this message translates to:
  /// **'AI observing guide is not enabled'**
  String get aiGuideDisabledTitle;

  /// Explanation of how to enable the optional AI observing guide with a user-supplied Claude API key.
  ///
  /// In en, this message translates to:
  /// **'This feature is optional; all ephemeris calculations and observing lists work without a key. To enable tonight\'s guide and Q&A, open Display settings -> AI assistant (Claude API) and enter your own Anthropic API key (stored only on this device).'**
  String get aiGuideDisabledBody;

  /// Button that navigates to the AI API key settings screen.
  ///
  /// In en, this message translates to:
  /// **'Open API key settings'**
  String get aiGuideOpenSettings;

  /// Introductory heading on the empty AI guide screen.
  ///
  /// In en, this message translates to:
  /// **'Tonight\'s observing guide'**
  String get aiGuideIntroHeading;

  /// Introductory heading when the AI guide is focused on a specific target.
  ///
  /// In en, this message translates to:
  /// **'Guide for {target}'**
  String aiGuideTargetHeading(String target);

  /// Brief description of how the AI observing guide uses local engine data.
  ///
  /// In en, this message translates to:
  /// **'Replies are grounded in tonight\'s locally computed times, altitudes, moon phase, and sky conditions, and numbers in each reply are checked against engine data.'**
  String get aiGuideIntroBody;

  /// Primary button to request a structured briefing for tonight.
  ///
  /// In en, this message translates to:
  /// **'Generate tonight\'s guide'**
  String get aiGuideGenerateAction;

  /// Primary button to request a structured briefing for the focused target.
  ///
  /// In en, this message translates to:
  /// **'Generate target guide'**
  String get aiGuideGenerateTargetAction;

  /// Section heading above suggested starter questions.
  ///
  /// In en, this message translates to:
  /// **'Quick questions'**
  String get aiGuideSuggestionsHeading;

  /// Suggested starter question about tonight's observing sequence.
  ///
  /// In en, this message translates to:
  /// **'What order should I observe targets in tonight?'**
  String get aiGuideSuggestOrder;

  /// Suggested starter question about moon and weather impact.
  ///
  /// In en, this message translates to:
  /// **'How much will moonlight and weather affect tonight?'**
  String get aiGuideSuggestConditions;

  /// Suggested starter question for beginners.
  ///
  /// In en, this message translates to:
  /// **'As a beginner, which target is easiest to start with tonight?'**
  String get aiGuideSuggestBeginnerStart;

  /// Suggested question about best observing time for a focused target.
  ///
  /// In en, this message translates to:
  /// **'When is the best time to observe {target} tonight?'**
  String aiGuideSuggestTargetTiming(String target);

  /// Suggested question asking for relevant tutorials for a focused target.
  ///
  /// In en, this message translates to:
  /// **'Which tutorials help with photographing {target}?'**
  String aiGuideSuggestTargetImaging(String target);

  /// Label above a user turn in the AI guide conversation.
  ///
  /// In en, this message translates to:
  /// **'Your question'**
  String get aiGuideRoleUser;

  /// Label above an assistant reply in the AI guide conversation.
  ///
  /// In en, this message translates to:
  /// **'Observing guide'**
  String get aiGuideRoleAssistant;

  /// Subtle status text while the assistant reply is streaming.
  ///
  /// In en, this message translates to:
  /// **'Writing...'**
  String get aiGuideStreaming;

  /// Placeholder text while waiting for the first streamed token.
  ///
  /// In en, this message translates to:
  /// **'Reading tonight\'s engine data...'**
  String get aiGuideThinking;

  /// Heading above clickable tutorial links cited in an AI reply.
  ///
  /// In en, this message translates to:
  /// **'Referenced tutorials'**
  String get aiGuideCitedTutorialsHeading;

  /// Warning heading shown when numeric cross-checking finds a mismatch between an AI reply and engine data.
  ///
  /// In en, this message translates to:
  /// **'Some figures do not match the local engine; rely on the star table:'**
  String get aiGuideDiscrepancyTitle;

  /// One discrepancy row showing the AI-claimed value alongside the closest engine value.
  ///
  /// In en, this message translates to:
  /// **'Reply stated {claimed} (nearest engine value: {nearest})'**
  String aiGuideDiscrepancyItem(String claimed, String nearest);

  /// Discrepancy row when no engine value of the same kind is available for comparison.
  ///
  /// In en, this message translates to:
  /// **'Reply stated {claimed} (not present in current engine data)'**
  String aiGuideDiscrepancyItemNoNearest(String claimed);

  /// Subtle confirmation footer when all extracted numeric claims match engine data.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Checked 1 figure against engine data} other{Checked {count} figures against engine data}}'**
  String aiGuideVerifiedFigures(int count);

  /// Muted notice shown beneath an assistant reply that was interrupted by a stream error or stopped early.
  ///
  /// In en, this message translates to:
  /// **'This answer was cut off and may be incomplete.'**
  String get aiGuideIncompleteNote;

  /// Hint text for the AI Q&A text input field.
  ///
  /// In en, this message translates to:
  /// **'Ask about tonight\'s list, equipment, or observing order...'**
  String get aiGuideInputHint;

  /// Button to send a question to the AI observing assistant.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get aiGuideSendAction;

  /// Button to cancel an in-flight streaming response.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get aiGuideStopAction;

  /// AppBar title and entry label for the personalised recommendations page.
  ///
  /// In en, this message translates to:
  /// **'Personalised picks'**
  String get recommendationsTitle;

  /// Short button label on Tonight page to open personalised recommendations.
  ///
  /// In en, this message translates to:
  /// **'Picks'**
  String get recommendationsAction;

  /// Subtitle explaining how personalised recommendations are computed.
  ///
  /// In en, this message translates to:
  /// **'Ranked from your observing log, category preferences, and tonight\'s sky conditions.'**
  String get recommendationsSubtitle;

  /// Subtitle when the user has not logged any observations yet.
  ///
  /// In en, this message translates to:
  /// **'No journal entries yet. Showing top targets for tonight; log observations to tailor future picks.'**
  String get recommendationsSubtitleNoJournal;

  /// Toggle switch label to hide targets that already appear in the observing journal.
  ///
  /// In en, this message translates to:
  /// **'Exclude already observed'**
  String get recommendationsExcludeObserved;

  /// Heading for optional target category preference chips.
  ///
  /// In en, this message translates to:
  /// **'Preferred categories'**
  String get recommendationsPreferredCategories;

  /// Button shown only when an API key is configured to ask AI for concise observing rationales.
  ///
  /// In en, this message translates to:
  /// **'Write reasons with AI'**
  String get recommendationsWriteReasonsAi;

  /// Loading label while requesting AI rationales for recommendations.
  ///
  /// In en, this message translates to:
  /// **'Writing reasons…'**
  String get recommendationsGeneratingAi;

  /// Inline notice shown when AI rationale generation fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load AI reasons. Showing rule-based notes instead.'**
  String get recommendationsAiFailed;

  /// Small label above an AI-generated rationale paragraph.
  ///
  /// In en, this message translates to:
  /// **'AI note'**
  String get recommendationsAiLabel;

  /// Empty state shown when no recommendations match the active filters.
  ///
  /// In en, this message translates to:
  /// **'No targets match the current filter. Try turning off the observed filter or choosing another category.'**
  String get recommendationsEmpty;

  /// Empty state shown when no targets clear tonight's visibility threshold.
  ///
  /// In en, this message translates to:
  /// **'Nothing clears tonight\'s visibility threshold. Try another night or different equipment.'**
  String get recommendationsNoneVisible;

  /// Badge showing how many times a recommended target was previously logged.
  ///
  /// In en, this message translates to:
  /// **'Logged {count}×'**
  String recommendationsObservedCount(int count);

  /// Rule reason: target is not in the observing journal.
  ///
  /// In en, this message translates to:
  /// **'Not yet observed'**
  String get recommendationsReasonUnobserved;

  /// Rule reason: unobserved target in the Messier 110 collection.
  ///
  /// In en, this message translates to:
  /// **'Advances Messier'**
  String get recommendationsReasonMessier;

  /// Rule reason: unobserved target in the Caldwell 109 collection.
  ///
  /// In en, this message translates to:
  /// **'Advances Caldwell'**
  String get recommendationsReasonCaldwell;

  /// Rule reason: matches user-selected or frequently logged category.
  ///
  /// In en, this message translates to:
  /// **'Matches your preference'**
  String get recommendationsReasonFavoriteCategory;

  /// Rule reason: high observability score tonight.
  ///
  /// In en, this message translates to:
  /// **'Strong score tonight'**
  String get recommendationsReasonHighScore;

  /// Rule reason: target peaks above 50 degrees altitude.
  ///
  /// In en, this message translates to:
  /// **'High altitude'**
  String get recommendationsReasonOptimalAltitude;

  /// Rule reason: previously observed target with strong conditions tonight.
  ///
  /// In en, this message translates to:
  /// **'Worth revisiting'**
  String get recommendationsReasonRevisit;

  /// Placeholder text for the natural-language observing query input bar on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Try “nebulae at Hehuanshan this weekend” or “sun tomorrow”'**
  String get nlpQueryHint;

  /// Accessible label for the natural-language observing query input field.
  ///
  /// In en, this message translates to:
  /// **'Natural-language query'**
  String get nlpQueryLabel;

  /// Submit button label for the natural-language query bar.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get nlpQuerySubmit;

  /// Tooltip for clearing the natural-language query input.
  ///
  /// In en, this message translates to:
  /// **'Clear input'**
  String get nlpQueryClear;

  /// Status text shown while resolving a natural-language query or place name.
  ///
  /// In en, this message translates to:
  /// **'Parsing query and location…'**
  String get nlpQueryResolving;

  /// Summary banner shown after applying a parsed natural-language query.
  ///
  /// In en, this message translates to:
  /// **'Applied: {summary}'**
  String nlpQueryApplied(String summary);

  /// Short tag indicating the query was parsed with the AI fallback.
  ///
  /// In en, this message translates to:
  /// **'Parsed with AI'**
  String get nlpQueryAiTag;

  /// Required OpenStreetMap attribution shown when a place name was resolved via Nominatim.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap'**
  String get nlpQueryOsmAttribution;

  /// Notice shown when a natural-language query could not be parsed.
  ///
  /// In en, this message translates to:
  /// **'Could not parse that query. Try a time, place, or target, such as “nebulae at Hehuanshan next Saturday” or “tomorrow daytime”.'**
  String get nlpQueryUnrecognized;

  /// Notice shown when a place name in a natural-language query returned no search results.
  ///
  /// In en, this message translates to:
  /// **'Could not find “{place}”; applied the rest of the query.'**
  String nlpQueryPlaceNotFound(String place);

  /// Notice shown when Nominatim place search failed during natural-language query resolution.
  ///
  /// In en, this message translates to:
  /// **'Place lookup for “{place}” failed; check your connection or pick a site manually.'**
  String nlpQueryPlaceSearchFailed(String place);

  /// Notice shown when the AI fallback parser fails.
  ///
  /// In en, this message translates to:
  /// **'AI parsing is unavailable right now; try a simpler time, place, or target category.'**
  String get nlpQueryAiFailed;

  /// Tooltip for dismissing the natural-language query feedback banner.
  ///
  /// In en, this message translates to:
  /// **'Dismiss notice'**
  String get nlpQueryDismiss;

  /// Short privacy note below the natural-language query bar explaining when Nominatim is contacted.
  ///
  /// In en, this message translates to:
  /// **'Submitting an unsaved place name sends it and the app language to OpenStreetMap\'s Nominatim service, which also sees your IP address. Nothing is sent while you type.'**
  String get nlpQueryPrivacyNote;

  /// Action button label to confirm saving and switching to a place found via Nominatim.
  ///
  /// In en, this message translates to:
  /// **'Add & switch to “{place}” (© OpenStreetMap)'**
  String nlpQueryConfirmSite(String place);

  /// Feedback shown when a natural-language query only matched a Nominatim place awaiting user confirmation.
  ///
  /// In en, this message translates to:
  /// **'Found “{place}” via OpenStreetMap; confirm below to add and switch.'**
  String nlpQuerySiteFound(String place);

  /// Short limiting-factor label when a target is behind the site's local horizon obstruction profile.
  ///
  /// In en, this message translates to:
  /// **'Blocked by horizon'**
  String get tonightLimitingHorizon;

  /// Explanation on the target detail page when the dominant limiting factor is the site's horizon obstruction.
  ///
  /// In en, this message translates to:
  /// **'Blocked by the local horizon profile recorded for this site during this window.'**
  String get targetLimitExplainHorizon;

  /// Section title for the local horizon obstruction profile in the site editor.
  ///
  /// In en, this message translates to:
  /// **'Horizon obstruction'**
  String get siteHorizonTitle;

  /// Summary shown when a site has no horizon obstructions.
  ///
  /// In en, this message translates to:
  /// **'Clear horizon (0°)'**
  String get siteHorizonClear;

  /// Compact summary of a site's horizon obstruction profile.
  ///
  /// In en, this message translates to:
  /// **'Max {maxDeg}° · Mean {meanDeg}°'**
  String siteHorizonSummary(int maxDeg, int meanDeg);

  /// Button label opening the horizon obstruction editor from the site editor.
  ///
  /// In en, this message translates to:
  /// **'Edit horizon'**
  String get siteHorizonEdit;

  /// Short tag on a site row in the locations list indicating a custom horizon profile.
  ///
  /// In en, this message translates to:
  /// **'Horizon ≤{maxDeg}°'**
  String siteHorizonTag(int maxDeg);

  /// AppBar title for the horizon profile editor page.
  ///
  /// In en, this message translates to:
  /// **'Horizon obstruction'**
  String get horizonEditorTitle;

  /// Plain-language instructions above the interactive horizon profile canvas.
  ///
  /// In en, this message translates to:
  /// **'Drag across the chart to trace buildings, trees, or ridges. Targets below the line are excluded from scoring and scheduling.'**
  String get horizonEditorHint;

  /// Primary action button in the horizon editor to keep the edited profile.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get horizonEditorApply;

  /// Button to undo the last stroke or preset change in the horizon editor.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get horizonEditorUndo;

  /// Button to reset the horizon profile to 0° all around.
  ///
  /// In en, this message translates to:
  /// **'Clear (0°)'**
  String get horizonEditorClear;

  /// Preset button setting a uniform horizon obstruction altitude all around.
  ///
  /// In en, this message translates to:
  /// **'Uniform {deg}°'**
  String horizonEditorPresetFlat(int deg);

  /// Live pointer readout showing azimuth, compass direction, and obstruction altitude.
  ///
  /// In en, this message translates to:
  /// **'Azimuth {azDeg}° ({dir}) · Obstruction {altDeg}°'**
  String horizonEditorReadout(int azDeg, String dir, int altDeg);

  /// Summary statistics for the current horizon profile.
  ///
  /// In en, this message translates to:
  /// **'Max {maxDeg}° · Mean {meanDeg}° · Obstructed {percent}%'**
  String horizonEditorSummary(int maxDeg, int meanDeg, int percent);

  /// Heading for the 8-direction numeric sector adjustment controls.
  ///
  /// In en, this message translates to:
  /// **'Compass sector adjustments (45°)'**
  String get horizonEditorSectorsTitle;

  /// Accessibility label for the interactive horizon drawing canvas.
  ///
  /// In en, this message translates to:
  /// **'Interactive horizon profile chart from 0 to 360 degrees azimuth and 0 to 90 degrees altitude'**
  String get horizonEditorChartSemantics;

  /// Tooltip/semantic label for decreasing a compass sector's obstruction by 5 degrees.
  ///
  /// In en, this message translates to:
  /// **'Lower {dir} by 5 degrees'**
  String horizonEditorDecreaseSector(String dir);

  /// Tooltip/semantic label for increasing a compass sector's obstruction by 5 degrees.
  ///
  /// In en, this message translates to:
  /// **'Raise {dir} by 5 degrees'**
  String horizonEditorIncreaseSector(String dir);

  /// Button label on the target detail page to open the live sky pointer.
  ///
  /// In en, this message translates to:
  /// **'Point to sky'**
  String get skyPointerButton;

  /// App bar title of the sky pointer page.
  ///
  /// In en, this message translates to:
  /// **'Sky pointer'**
  String get skyPointerTitle;

  /// Brief instruction below the header of the sky pointer page.
  ///
  /// In en, this message translates to:
  /// **'Aim the back of the phone at the sky and follow the arrow toward the target.'**
  String get skyPointerHint;

  /// Label for the target horizontal coordinate readout.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get skyPointerTargetLabel;

  /// Label for the phone's current horizontal aiming coordinate readout.
  ///
  /// In en, this message translates to:
  /// **'Aiming'**
  String get skyPointerAimLabel;

  /// Label for the angular separation between phone aim and target.
  ///
  /// In en, this message translates to:
  /// **'Separation'**
  String get skyPointerSeparationLabel;

  /// Shown when the phone is aligned within the lock-on tolerance.
  ///
  /// In en, this message translates to:
  /// **'On target'**
  String get skyPointerOnTarget;

  /// Guidance note when the target is more than 90 degrees away.
  ///
  /// In en, this message translates to:
  /// **'Target is behind you. Turn around.'**
  String get skyPointerBehindNote;

  /// Horizontal turn cue to the left.
  ///
  /// In en, this message translates to:
  /// **'Turn left {deg}°'**
  String skyPointerTurnLeft(String deg);

  /// Horizontal turn cue to the right.
  ///
  /// In en, this message translates to:
  /// **'Turn right {deg}°'**
  String skyPointerTurnRight(String deg);

  /// Vertical tilt cue upward.
  ///
  /// In en, this message translates to:
  /// **'Raise {deg}°'**
  String skyPointerRaise(String deg);

  /// Vertical tilt cue downward.
  ///
  /// In en, this message translates to:
  /// **'Lower {deg}°'**
  String skyPointerLower(String deg);

  /// Shown when both azimuth and altitude deltas are small.
  ///
  /// In en, this message translates to:
  /// **'Aligned'**
  String get skyPointerAligned;

  /// Warning shown when target altitude is negative.
  ///
  /// In en, this message translates to:
  /// **'Target is currently below the horizon and cannot be pointed to directly.'**
  String get skyPointerBelowHorizon;

  /// Notice shown when falling back to the target's planned position.
  ///
  /// In en, this message translates to:
  /// **'Current time is outside this night\'s grid; showing the planned time position.'**
  String get skyPointerOutsideWindow;

  /// Ledger label for compass/orientation accuracy.
  ///
  /// In en, this message translates to:
  /// **'Sensor accuracy'**
  String get skyPointerAccuracyLabel;

  /// High sensor accuracy label.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get skyPointerAccuracyHigh;

  /// Medium sensor accuracy label.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get skyPointerAccuracyMedium;

  /// Low sensor accuracy label.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get skyPointerAccuracyLow;

  /// Unreliable sensor accuracy label.
  ///
  /// In en, this message translates to:
  /// **'Unreliable'**
  String get skyPointerAccuracyUnreliable;

  /// Unknown sensor accuracy label.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get skyPointerAccuracyUnknown;

  /// Calibration guidance shown when sensor accuracy is low or unreliable.
  ///
  /// In en, this message translates to:
  /// **'Move the phone slowly in a figure-8 to calibrate the compass.'**
  String get skyPointerCalibrationHint;

  /// Disclosure about true-north declination correction and magnetic interference.
  ///
  /// In en, this message translates to:
  /// **'Headings are converted to true north using local magnetic declination; nearby metal or magnets can still cause drift.'**
  String get skyPointerMagneticNote;

  /// Ledger row label for local magnetic declination.
  ///
  /// In en, this message translates to:
  /// **'Magnetic declination'**
  String get skyPointerDeclinationLabel;

  /// Ledger value showing the applied magnetic declination angle.
  ///
  /// In en, this message translates to:
  /// **'{deg} (applied)'**
  String skyPointerDeclinationApplied(String deg);

  /// Label for Android TYPE_ROTATION_VECTOR source.
  ///
  /// In en, this message translates to:
  /// **'Gyro + compass fusion'**
  String get skyPointerSourceRotationVector;

  /// Label for Android TYPE_GEOMAGNETIC_ROTATION_VECTOR source.
  ///
  /// In en, this message translates to:
  /// **'Accelerometer + magnetometer'**
  String get skyPointerSourceGeomagnetic;

  /// Label for Android accel + mag fallback source.
  ///
  /// In en, this message translates to:
  /// **'Basic magnetometer'**
  String get skyPointerSourceAccelMag;

  /// Label for manual desktop preview source.
  ///
  /// In en, this message translates to:
  /// **'Manual preview'**
  String get skyPointerSourceSimulated;

  /// Shown while waiting for the first sensor event.
  ///
  /// In en, this message translates to:
  /// **'Waiting for orientation sensor readings…'**
  String get skyPointerWaitingSensor;

  /// Heading shown when the device lacks gyro/compass sensors.
  ///
  /// In en, this message translates to:
  /// **'Orientation sensor unavailable'**
  String get skyPointerUnsupportedTitle;

  /// Explanation shown when live sensors are unavailable.
  ///
  /// In en, this message translates to:
  /// **'This device does not provide gyroscope and compass data for live sky pointing. Use the manual sliders below to preview the reticle.'**
  String get skyPointerUnsupportedBody;

  /// Heading for the manual aim sliders on devices without sensors.
  ///
  /// In en, this message translates to:
  /// **'Manual orientation preview'**
  String get skyPointerPreviewHeading;

  /// Slider label for manual azimuth.
  ///
  /// In en, this message translates to:
  /// **'Azimuth'**
  String get skyPointerPreviewAzimuth;

  /// Slider label for manual altitude.
  ///
  /// In en, this message translates to:
  /// **'Altitude'**
  String get skyPointerPreviewAltitude;

  /// Accessibility label for the reticle canvas.
  ///
  /// In en, this message translates to:
  /// **'Sky pointer reticle, target separation {deg} degrees'**
  String skyPointerReticleSemantics(String deg);

  /// Button label to launch the phone horizon scanner.
  ///
  /// In en, this message translates to:
  /// **'Scan with phone'**
  String get horizonScanOpen;

  /// AppBar title of the phone horizon scanner page.
  ///
  /// In en, this message translates to:
  /// **'Horizon scan'**
  String get horizonScanTitle;

  /// Brief instructions at the top of the horizon scanner page.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone upright and aim the back along the top edge of trees, buildings, or hills as you turn a full circle.'**
  String get horizonScanHint;

  /// Primary button to begin recording the horizon sweep.
  ///
  /// In en, this message translates to:
  /// **'Start scan'**
  String get horizonScanStart;

  /// Primary button to pause an active horizon sweep.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get horizonScanPause;

  /// Primary button to resume a paused horizon sweep.
  ///
  /// In en, this message translates to:
  /// **'Resume scan'**
  String get horizonScanResume;

  /// Button to capture one horizon altitude point at the current aim.
  ///
  /// In en, this message translates to:
  /// **'Record direction'**
  String get horizonScanRecordPoint;

  /// Button to clear all scanned horizon samples in the current session.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get horizonScanReset;

  /// AppBar button to accept the scanned horizon profile.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get horizonScanApply;

  /// Progress readout showing covered 5-degree azimuth bins and percentage.
  ///
  /// In en, this message translates to:
  /// **'{covered} / {total} sectors · {percent}%'**
  String horizonScanCoverage(int covered, int total, int percent);

  /// Status note when all 72 azimuth sectors have been covered.
  ///
  /// In en, this message translates to:
  /// **'Full 360° horizon recorded. Review the silhouette and tap Apply.'**
  String get horizonScanComplete;

  /// Note shown when applying an incomplete fresh horizon scan.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of the horizon is unscanned; gaps up to 30° are filled from neighbouring heights, wider gaps are treated as clear.'**
  String horizonScanPartialNote(int percent);

  /// Note shown when re-scanning part of an existing horizon profile.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of the horizon was not re-scanned and will keep the existing profile.'**
  String horizonScanPartialMergeNote(int percent);

  /// Scanner state label before recording starts.
  ///
  /// In en, this message translates to:
  /// **'Ready to scan'**
  String get horizonScanStatusIdle;

  /// Scanner state label while actively sweeping.
  ///
  /// In en, this message translates to:
  /// **'Recording skyline — turn slowly'**
  String get horizonScanStatusRecording;

  /// Scanner state label while paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get horizonScanStatusPaused;

  /// Banner shown when unreliable compass readings are skipped during scanning.
  ///
  /// In en, this message translates to:
  /// **'Compass accuracy is unreliable; recording is paused until calibrated.'**
  String get horizonScanStatusUnreliable;

  /// Heading shown on devices without gyroscope/compass sensors.
  ///
  /// In en, this message translates to:
  /// **'Live horizon scan requires phone sensors'**
  String get horizonScanUnsupportedTitle;

  /// Explanation shown when live orientation sensors are unavailable.
  ///
  /// In en, this message translates to:
  /// **'This device lacks a gyroscope and compass for live scanning. Use the manual sliders below to record sample points, or draw the skyline in the editor.'**
  String get horizonScanUnsupportedBody;

  /// Accessibility label for the circular horizon scan coverage dial.
  ///
  /// In en, this message translates to:
  /// **'360-degree horizon scan compass dial, {percent} percent covered'**
  String horizonScanDialSemantics(int percent);

  /// Accessibility label for the panoramic silhouette strip on the scanner page.
  ///
  /// In en, this message translates to:
  /// **'Live scanned horizon silhouette from 0 to 360 degrees azimuth'**
  String get horizonScanPanoramaSemantics;

  /// Ledger label for the phone's current azimuth and altitude.
  ///
  /// In en, this message translates to:
  /// **'Current aim'**
  String get horizonScanCurrentAim;

  /// Ledger label for the highest recorded obstruction altitude so far.
  ///
  /// In en, this message translates to:
  /// **'Recorded peak'**
  String get horizonScanRecordedPeak;

  /// Warning shown in the horizon scanner ledger when site coordinates are missing so magnetic declination cannot be applied.
  ///
  /// In en, this message translates to:
  /// **'No site coordinates yet, so headings use magnetic north and may be off by over ten degrees. Enter latitude and longitude first.'**
  String get horizonScanNoDeclination;

  /// Navigation label for the celestial events screen.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get eventsNavLabel;

  /// AppBar title for the celestial events screen.
  ///
  /// In en, this message translates to:
  /// **'Upcoming events'**
  String get eventsPageTitle;

  /// Empty state heading when events page has no selected observing site.
  ///
  /// In en, this message translates to:
  /// **'No observing site selected'**
  String get eventsNoSiteTitle;

  /// Empty state body when events page has no selected observing site.
  ///
  /// In en, this message translates to:
  /// **'Add or select a site first to compute local altitudes, lunar occultation times, and eclipse visibility.'**
  String get eventsNoSiteBody;

  /// Button to open the locations screen from the events empty state.
  ///
  /// In en, this message translates to:
  /// **'Open locations'**
  String get eventsOpenLocations;

  /// Filter chip for a 30-day upcoming events horizon.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get eventsHorizon30;

  /// Filter chip for a 90-day upcoming events horizon.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get eventsHorizon90;

  /// Filter chip for a 180-day upcoming events horizon.
  ///
  /// In en, this message translates to:
  /// **'180 days'**
  String get eventsHorizon180;

  /// Filter chip showing all celestial event types.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get eventsFilterAll;

  /// Filter chip showing meteor showers.
  ///
  /// In en, this message translates to:
  /// **'Meteors'**
  String get eventsFilterMeteor;

  /// Filter chip showing lunar and planetary conjunctions.
  ///
  /// In en, this message translates to:
  /// **'Conjunctions'**
  String get eventsFilterConjunction;

  /// Filter chip showing planetary oppositions.
  ///
  /// In en, this message translates to:
  /// **'Oppositions'**
  String get eventsFilterOpposition;

  /// Filter chip showing greatest elongations.
  ///
  /// In en, this message translates to:
  /// **'Elongations'**
  String get eventsFilterElongation;

  /// Filter chip showing lunar occultations.
  ///
  /// In en, this message translates to:
  /// **'Occultations'**
  String get eventsFilterOccultation;

  /// Filter chip showing lunar eclipses.
  ///
  /// In en, this message translates to:
  /// **'Eclipses'**
  String get eventsFilterEclipse;

  /// Loading label while computing celestial events.
  ///
  /// In en, this message translates to:
  /// **'Calculating upcoming events…'**
  String get eventsLoading;

  /// Error message when computing celestial events fails.
  ///
  /// In en, this message translates to:
  /// **'Could not calculate celestial events. Please try again.'**
  String get eventsLoadFailed;

  /// Retry button label after an events calculation error.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get eventsRetry;

  /// Empty state heading when no events match the current filter and horizon.
  ///
  /// In en, this message translates to:
  /// **'No matching events in this window'**
  String get eventsEmptyTitle;

  /// Empty state body when no events match the current filter and horizon.
  ///
  /// In en, this message translates to:
  /// **'Try a longer time range or switch to another category.'**
  String get eventsEmptyBody;

  /// Detail ledger label for an event's local time.
  ///
  /// In en, this message translates to:
  /// **'Local time'**
  String get eventsLocalTimeLabel;

  /// Detail ledger label for an event's UTC time.
  ///
  /// In en, this message translates to:
  /// **'UTC'**
  String get eventsUtcTimeLabel;

  /// Detail ledger label for estimated meteor hourly rate.
  ///
  /// In en, this message translates to:
  /// **'Est. visible rate'**
  String get eventsDetailRate;

  /// Estimated visible meteor hourly rate with nominal ZHR.
  ///
  /// In en, this message translates to:
  /// **'~{rate}/hr (ZHR {zhr})'**
  String eventsDetailRateValue(String rate, int zhr);

  /// Estimated visible meteor hourly rate for variable showers.
  ///
  /// In en, this message translates to:
  /// **'~{rate}/hr (ZHR ~{zhr}, variable)'**
  String eventsDetailRateVariable(String rate, int zhr);

  /// Detail ledger label for meteor radiant peak altitude.
  ///
  /// In en, this message translates to:
  /// **'Radiant peak alt.'**
  String get eventsDetailRadiantPeak;

  /// Detail ledger label for moonlight interference on a meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Moon interference'**
  String get eventsDetailMoonImpact;

  /// Detail ledger label for a meteor shower's parent comet or asteroid.
  ///
  /// In en, this message translates to:
  /// **'Parent body'**
  String get eventsDetailParentBody;

  /// Detail ledger label for conjunction minimum angular separation.
  ///
  /// In en, this message translates to:
  /// **'Min. separation'**
  String get eventsDetailSeparation;

  /// Detail ledger label for conjunction separation at the night's darkest midpoint.
  ///
  /// In en, this message translates to:
  /// **'Darkest-hour sep.'**
  String get eventsDetailNightSeparation;

  /// Detail ledger label for angular distance from the Sun.
  ///
  /// In en, this message translates to:
  /// **'Solar elongation'**
  String get eventsDetailSunElongation;

  /// Detail ledger label for body altitudes at closest approach.
  ///
  /// In en, this message translates to:
  /// **'Alt. at closest'**
  String get eventsDetailAltitudes;

  /// Detail ledger label indicating whether a conjunction is observable at night.
  ///
  /// In en, this message translates to:
  /// **'Nighttime visible'**
  String get eventsDetailObservable;

  /// Detail ledger label for planet distance in AU.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get eventsDetailDistance;

  /// Detail ledger label for visual magnitude.
  ///
  /// In en, this message translates to:
  /// **'Magnitude'**
  String get eventsDetailMagnitude;

  /// Detail ledger label for apparent angular diameter.
  ///
  /// In en, this message translates to:
  /// **'Apparent dia.'**
  String get eventsDetailDiameter;

  /// Detail ledger label for greatest elongation angle.
  ///
  /// In en, this message translates to:
  /// **'Elongation'**
  String get eventsDetailElongationAngle;

  /// Detail ledger label for disc illumination percentage.
  ///
  /// In en, this message translates to:
  /// **'Illumination'**
  String get eventsDetailIllumination;

  /// Detail ledger label for planet altitude at sunset or sunrise.
  ///
  /// In en, this message translates to:
  /// **'Twilight alt.'**
  String get eventsDetailTwilightAlt;

  /// Label when twilight altitude is unavailable during polar day or night.
  ///
  /// In en, this message translates to:
  /// **'No twilight (polar day/night)'**
  String get eventsDetailPolarNoTwilight;

  /// Detail ledger label for lunar occultation start and end times.
  ///
  /// In en, this message translates to:
  /// **'Immersion / emersion'**
  String get eventsDetailOccultationTimes;

  /// Detail ledger label for lunar occultation duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get eventsDetailDuration;

  /// Badge or label indicating a grazing lunar occultation.
  ///
  /// In en, this message translates to:
  /// **'Grazing'**
  String get eventsDetailGrazing;

  /// Detail ledger label for which lunar limb an occulted star disappears behind.
  ///
  /// In en, this message translates to:
  /// **'Immersion limb'**
  String get eventsDetailImmersionLimb;

  /// Value indicating occultation immersion occurs on the Moon's dark limb.
  ///
  /// In en, this message translates to:
  /// **'dark limb'**
  String get eventsLimbDark;

  /// Value indicating occultation immersion occurs on the Moon's lit limb.
  ///
  /// In en, this message translates to:
  /// **'bright limb'**
  String get eventsLimbBright;

  /// Formatted duration in minutes for a celestial event.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String eventsDurationMinutes(int minutes);

  /// Localized event title for an outer planet at opposition.
  ///
  /// In en, this message translates to:
  /// **'{body} at opposition'**
  String eventsTitleOpposition(String body);

  /// Localized event title for a lunar occultation of a bright star.
  ///
  /// In en, this message translates to:
  /// **'Moon occults {star}'**
  String eventsTitleOccultation(String star);

  /// Detail ledger label for lunar eclipse type.
  ///
  /// In en, this message translates to:
  /// **'Eclipse type'**
  String get eventsDetailEclipseKind;

  /// Detail ledger label for local lunar eclipse visibility.
  ///
  /// In en, this message translates to:
  /// **'Local visibility'**
  String get eventsDetailEclipseVisibility;

  /// Label indicating an event is locally visible.
  ///
  /// In en, this message translates to:
  /// **'Visible'**
  String get eventsDetailVisible;

  /// Label indicating an event is not visible from the current site.
  ///
  /// In en, this message translates to:
  /// **'Not visible locally'**
  String get eventsDetailNotVisible;

  /// Detail ledger label for Moon altitude at maximum eclipse.
  ///
  /// In en, this message translates to:
  /// **'Alt. at maximum'**
  String get eventsDetailPeakAlt;

  /// Generic yes value in event detail ledger.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get eventsDetailYes;

  /// Generic no value in event detail ledger.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get eventsDetailNo;

  /// Warning displayed on conjunctions or elongations occurring close to the Sun.
  ///
  /// In en, this message translates to:
  /// **'This event is close to the Sun. In the evening, wait until the Sun is fully below the horizon; in the morning, stop before sunrise. Never sweep binoculars, a finder, or a telescope across this part of the sky while the Sun is up.'**
  String get eventsSunSafetyWarning;

  /// Action button to open the solar safety guide from a close-to-Sun event warning.
  ///
  /// In en, this message translates to:
  /// **'Read solar safety guide'**
  String get eventsOpenSolarSafety;

  /// Minimal moonlight interference label.
  ///
  /// In en, this message translates to:
  /// **'Minimal'**
  String get eventsMoonMinimal;

  /// Moderate moonlight interference label.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get eventsMoonModerate;

  /// Severe moonlight interference label.
  ///
  /// In en, this message translates to:
  /// **'Severe'**
  String get eventsMoonSevere;

  /// Label for eastern greatest elongation visible after sunset.
  ///
  /// In en, this message translates to:
  /// **'Greatest eastern (evening)'**
  String get eventsElongationEast;

  /// Label for western greatest elongation visible before sunrise.
  ///
  /// In en, this message translates to:
  /// **'Greatest western (morning)'**
  String get eventsElongationWest;

  /// Label for a penumbral lunar eclipse.
  ///
  /// In en, this message translates to:
  /// **'Penumbral lunar eclipse'**
  String get eventsEclipsePenumbral;

  /// Label for a partial lunar eclipse.
  ///
  /// In en, this message translates to:
  /// **'Partial lunar eclipse'**
  String get eventsEclipsePartial;

  /// Label for a total lunar eclipse.
  ///
  /// In en, this message translates to:
  /// **'Total lunar eclipse'**
  String get eventsEclipseTotal;

  /// Name of the Quadrantids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Quadrantids'**
  String get eventsShowerQua;

  /// Name of the Lyrids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Lyrids'**
  String get eventsShowerLyr;

  /// Name of the Eta Aquariids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Eta Aquariids'**
  String get eventsShowerEta;

  /// Name of the Southern Delta Aquariids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Southern Delta Aquariids'**
  String get eventsShowerSda;

  /// Name of the Perseids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Perseids'**
  String get eventsShowerPer;

  /// Name of the Draconids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Draconids'**
  String get eventsShowerDra;

  /// Name of the Orionids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Orionids'**
  String get eventsShowerOri;

  /// Name of the Southern Taurids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Southern Taurids'**
  String get eventsShowerSta;

  /// Name of the Northern Taurids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Northern Taurids'**
  String get eventsShowerNta;

  /// Name of the Leonids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Leonids'**
  String get eventsShowerLeo;

  /// Name of the Geminids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Geminids'**
  String get eventsShowerGem;

  /// Name of the Ursids meteor shower.
  ///
  /// In en, this message translates to:
  /// **'Ursids'**
  String get eventsShowerUrs;

  /// Heading for the compact celestial events strip on the Tonight page.
  ///
  /// In en, this message translates to:
  /// **'Tonight\'s events'**
  String get eventsTonightHeading;

  /// Fallback text when there are no special events tonight.
  ///
  /// In en, this message translates to:
  /// **'No special events listed for tonight.'**
  String get eventsTonightEmpty;

  /// Action link from Tonight's events strip to the full events page.
  ///
  /// In en, this message translates to:
  /// **'View upcoming'**
  String get eventsTonightViewAll;

  /// Indicates additional events tonight beyond the compact preview.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String eventsTonightMore(int count);

  /// Title of the seasonal Messier Marathon challenge card.
  ///
  /// In en, this message translates to:
  /// **'Messier Marathon'**
  String get eventsMarathonTitle;

  /// Badge shown when the current date is in the prime Messier Marathon window.
  ///
  /// In en, this message translates to:
  /// **'Prime window'**
  String get eventsMarathonPrimeBadge;

  /// Badge shown when the current date is near the Messier Marathon window.
  ///
  /// In en, this message translates to:
  /// **'Near window'**
  String get eventsMarathonShoulderBadge;

  /// Badge shown outside the Messier Marathon season.
  ///
  /// In en, this message translates to:
  /// **'Off season'**
  String get eventsMarathonOffBadge;

  /// Description shown during the prime Messier Marathon window.
  ///
  /// In en, this message translates to:
  /// **'Mid-March to early April is the prime northern window to attempt all 110 Messier objects in one night around the New Moon.'**
  String get eventsMarathonPrimeBody;

  /// Description shown during the Messier Marathon shoulder window.
  ///
  /// In en, this message translates to:
  /// **'Approaching the marathon window—good time to rehearse the low western dusk and pre-dawn Sagittarius sequences.'**
  String get eventsMarathonShoulderBody;

  /// Description shown outside the Messier Marathon season.
  ///
  /// In en, this message translates to:
  /// **'Next prime window opens {start} (~{days} days away). Good time to practice fainter entries ahead of spring.'**
  String eventsMarathonOffBody(String start, int days);

  /// Additional note shown for observers in the Southern Hemisphere on the Messier Marathon card.
  ///
  /// In en, this message translates to:
  /// **'From the Southern Hemisphere, far-northern Messier targets (M81, M82, M103) stay low or below the horizon; plan a southern deep-sky run instead.'**
  String get eventsMarathonSouthernNote;

  /// Messier catalog progress shown on the Messier Marathon card.
  ///
  /// In en, this message translates to:
  /// **'Logged {observed} / {total}'**
  String eventsMarathonProgress(int observed, int total);

  /// Action button to open the achievements page from the Messier Marathon card.
  ///
  /// In en, this message translates to:
  /// **'View progress'**
  String get eventsMarathonOpenAchievements;

  /// Moon illumination note when conditions are good for a Messier Marathon.
  ///
  /// In en, this message translates to:
  /// **'Favorable dark sky (Moon {pct}%)'**
  String eventsMarathonMoonGood(int pct);

  /// Moon illumination note when moonlight is moderate for a Messier Marathon.
  ///
  /// In en, this message translates to:
  /// **'Moderate moonlight (Moon {pct}%)'**
  String eventsMarathonMoonFair(int pct);

  /// Moon illumination note when moonlight is bright for a Messier Marathon.
  ///
  /// In en, this message translates to:
  /// **'Bright Moon ({pct}%); consider a closer New Moon night'**
  String eventsMarathonMoonBright(int pct);

  /// App bar title for the artificial satellite passes page.
  ///
  /// In en, this message translates to:
  /// **'Satellite passes'**
  String get satellitesPageTitle;

  /// Title of the satellite passes entry card on the Events page.
  ///
  /// In en, this message translates to:
  /// **'Satellite passes'**
  String get satellitesEntryTitle;

  /// Short description on the Events page entry card for satellite passes.
  ///
  /// In en, this message translates to:
  /// **'ISS, Tiangong, and bright satellite flyovers computed locally from CelesTrak orbital elements.'**
  String get satellitesEntrySubtitle;

  /// Action button label on the Events page entry card for satellite passes.
  ///
  /// In en, this message translates to:
  /// **'View passes'**
  String get satellitesEntryAction;

  /// Tooltip for the manual TLE refresh button.
  ///
  /// In en, this message translates to:
  /// **'Update orbital elements'**
  String get satellitesRefreshTooltip;

  /// Attribution and satellite count in the TLE status strip.
  ///
  /// In en, this message translates to:
  /// **'Orbital elements: CelesTrak · {count} satellites'**
  String satellitesSourceAttribution(int count);

  /// Timestamp of the last TLE fetch.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String satellitesUpdatedAt(String time);

  /// Badge shown when TLE data was loaded from fresh local cache.
  ///
  /// In en, this message translates to:
  /// **'Cached'**
  String get satellitesBadgeCached;

  /// Badge shown when network fetch failed and older cached TLEs are used.
  ///
  /// In en, this message translates to:
  /// **'Offline cache'**
  String get satellitesBadgeOfflineCache;

  /// Badge shown when a manual refresh respected CelesTrak's 2-hour update interval.
  ///
  /// In en, this message translates to:
  /// **'Updated within 2 h'**
  String get satellitesBadgeRateLimited;

  /// Warning shown when cached TLEs are older than 7 days.
  ///
  /// In en, this message translates to:
  /// **'Orbital elements are {days} days old; pass timing may drift by a few minutes. Refresh when online.'**
  String satellitesStaleWarning(String days);

  /// 3-day satellite pass forecast horizon chip.
  ///
  /// In en, this message translates to:
  /// **'3 days'**
  String get satellitesHorizon3;

  /// 7-day satellite pass forecast horizon chip.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get satellitesHorizon7;

  /// Filter chip showing all bright satellites.
  ///
  /// In en, this message translates to:
  /// **'All bright'**
  String get satellitesFilterAll;

  /// Filter chip showing space stations (ISS, Tiangong).
  ///
  /// In en, this message translates to:
  /// **'Stations'**
  String get satellitesFilterStations;

  /// Filter chip showing passes brighter than magnitude 2.0.
  ///
  /// In en, this message translates to:
  /// **'Bright ≤ 2m'**
  String get satellitesFilterBright;

  /// Toggle chip filtering to optically visible twilight/night sunlit passes.
  ///
  /// In en, this message translates to:
  /// **'Visible passes only'**
  String get satellitesVisibleOnlyToggle;

  /// Compact tag marking crewed space stations such as ISS and Tiangong.
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get satellitesStationBadge;

  /// Compact tag shown when visible-only is off and a pass is in Earth's shadow or daylight.
  ///
  /// In en, this message translates to:
  /// **'Not sunlit'**
  String get satellitesEclipsedBadge;

  /// Loading label while fetching TLE data.
  ///
  /// In en, this message translates to:
  /// **'Downloading CelesTrak orbital elements...'**
  String get satellitesLoadingTle;

  /// Loading label while running SGP4 pass prediction.
  ///
  /// In en, this message translates to:
  /// **'Computing satellite passes...'**
  String get satellitesComputing;

  /// Heading shown when offline with no cached TLEs.
  ///
  /// In en, this message translates to:
  /// **'Orbital elements not downloaded'**
  String get satellitesOfflineEmptyTitle;

  /// Explanation shown when offline with no cached TLEs.
  ///
  /// In en, this message translates to:
  /// **'Connect once to download CelesTrak orbital elements. Once cached, pass predictions run offline.'**
  String get satellitesOfflineEmptyBody;

  /// Retry button label when TLE download fails.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get satellitesRetry;

  /// Message shown when no passes match the current filters.
  ///
  /// In en, this message translates to:
  /// **'No matching satellite passes in this window. Try 7 days or turn off Visible passes only.'**
  String get satellitesEmpty;

  /// Label for satellite pass rise time and azimuth.
  ///
  /// In en, this message translates to:
  /// **'Rise'**
  String get satellitesDetailRise;

  /// Label for satellite pass maximum elevation time, altitude, azimuth, and range.
  ///
  /// In en, this message translates to:
  /// **'Highest'**
  String get satellitesDetailMax;

  /// Label for satellite pass set time and azimuth.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get satellitesDetailSet;

  /// Label for the sunlit portion of a satellite pass.
  ///
  /// In en, this message translates to:
  /// **'Sunlit window'**
  String get satellitesDetailSunlit;

  /// Label for satellite pass duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get satellitesDetailDuration;

  /// Slant range to satellite in kilometers.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String satellitesDetailRange(int km);

  /// Label for TLE epoch age in the pass detail panel.
  ///
  /// In en, this message translates to:
  /// **'Element age'**
  String get satellitesDetailTleAge;

  /// TLE age formatted in days.
  ///
  /// In en, this message translates to:
  /// **'{days} d'**
  String satellitesDetailTleAgeDays(String days);

  /// Short legend beneath the polar sky-track chart.
  ///
  /// In en, this message translates to:
  /// **'Solid: visible · Dashed: in shadow or blocked by horizon'**
  String get satellitesTrackLegend;

  /// Short north cardinal label on the satellite polar sky-track chart.
  ///
  /// In en, this message translates to:
  /// **'N'**
  String get satellitesTrackNorth;

  /// Short south cardinal label on the satellite polar sky-track chart.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get satellitesTrackSouth;

  /// Short east cardinal label on the satellite polar sky-track chart.
  ///
  /// In en, this message translates to:
  /// **'E'**
  String get satellitesTrackEast;

  /// Short west cardinal label on the satellite polar sky-track chart.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get satellitesTrackWest;

  /// Pass duration formatted as minutes and seconds.
  ///
  /// In en, this message translates to:
  /// **'{min}m {sec}s'**
  String satellitesPassDurationMinSec(int min, int sec);

  /// Object type label for a comet.
  ///
  /// In en, this message translates to:
  /// **'Comet'**
  String get targetTypeComet;

  /// Object type label for an asteroid.
  ///
  /// In en, this message translates to:
  /// **'Asteroid'**
  String get targetTypeAsteroid;

  /// Title of the comets and asteroids ephemeris screen.
  ///
  /// In en, this message translates to:
  /// **'Comets & asteroids'**
  String get minorBodiesPageTitle;

  /// Entry row title on the Events page for comets and asteroids.
  ///
  /// In en, this message translates to:
  /// **'Comets & asteroids'**
  String get minorBodiesEntryTitle;

  /// Entry row subtitle on the Events page for comets and asteroids.
  ///
  /// In en, this message translates to:
  /// **'Local positions and estimated brightness from Minor Planet Center elements; pin targets to tonight\'s list.'**
  String get minorBodiesEntrySubtitle;

  /// Action button on the Events page to open comets and asteroids.
  ///
  /// In en, this message translates to:
  /// **'View minor bodies'**
  String get minorBodiesEntryAction;

  /// Tooltip for refreshing MPC orbital elements.
  ///
  /// In en, this message translates to:
  /// **'Refresh MPC elements'**
  String get minorBodiesRefreshTooltip;

  /// Attribution and counts for cached MPC orbital elements.
  ///
  /// In en, this message translates to:
  /// **'Elements: Minor Planet Center · {comets} comets, {asteroids} asteroids'**
  String minorBodiesSourceAttribution(int comets, int asteroids);

  /// Timestamp of the loaded MPC orbital elements.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String minorBodiesUpdatedAt(String time);

  /// Tag indicating fresh local MPC cache.
  ///
  /// In en, this message translates to:
  /// **'Cached'**
  String get minorBodiesBadgeCached;

  /// Tag indicating older cached MPC elements shown offline.
  ///
  /// In en, this message translates to:
  /// **'Offline cache'**
  String get minorBodiesBadgeOfflineCache;

  /// Tag indicating manual MPC refresh was throttled.
  ///
  /// In en, this message translates to:
  /// **'Updated within 2 h'**
  String get minorBodiesBadgeRateLimited;

  /// Warning when cached MPC elements are older than 30 days.
  ///
  /// In en, this message translates to:
  /// **'Orbital elements are {days} days old. Comet positions and brightness estimates may drift; refresh when online.'**
  String minorBodiesStaleWarning(int days);

  /// Filter chip showing both comets and asteroids.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get minorBodiesFilterAll;

  /// Filter chip showing comets only.
  ///
  /// In en, this message translates to:
  /// **'Comets'**
  String get minorBodiesFilterComets;

  /// Filter chip showing asteroids only.
  ///
  /// In en, this message translates to:
  /// **'Asteroids'**
  String get minorBodiesFilterAsteroids;

  /// Filter chip showing minor bodies pinned to tonight's observing list.
  ///
  /// In en, this message translates to:
  /// **'In list ({count})'**
  String minorBodiesFilterPinned(int count);

  /// Magnitude cutoff chip label.
  ///
  /// In en, this message translates to:
  /// **'≤ {mag} mag'**
  String minorBodiesMagLimit(int mag);

  /// Switch to hide comets and asteroids that stay below the local horizon.
  ///
  /// In en, this message translates to:
  /// **'Above horizon tonight'**
  String get minorBodiesAboveHorizonToggle;

  /// Loading status while fetching MPC feeds.
  ///
  /// In en, this message translates to:
  /// **'Downloading MPC orbital elements...'**
  String get minorBodiesLoadingElements;

  /// Loading status while computing ephemerides in a background isolate.
  ///
  /// In en, this message translates to:
  /// **'Computing tonight\'s positions and brightness...'**
  String get minorBodiesComputing;

  /// Empty state heading when offline with no local MPC cache.
  ///
  /// In en, this message translates to:
  /// **'No orbital elements cached'**
  String get minorBodiesOfflineEmptyTitle;

  /// Empty state body when offline with no local MPC cache.
  ///
  /// In en, this message translates to:
  /// **'Connect once to download Minor Planet Center comet and bright asteroid elements; ephemerides are then computed offline.'**
  String get minorBodiesOfflineEmptyBody;

  /// Retry button on the comets and asteroids screen.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get minorBodiesRetry;

  /// Empty state message when the filter yields no minor bodies.
  ///
  /// In en, this message translates to:
  /// **'No comets or asteroids match this filter tonight. Try raising the magnitude limit or showing targets below the horizon.'**
  String get minorBodiesEmpty;

  /// Button to pin a comet or asteroid into tonight's observing list.
  ///
  /// In en, this message translates to:
  /// **'Add to list'**
  String get minorBodiesAddToList;

  /// Button state indicating the comet or asteroid is pinned in tonight's observing list.
  ///
  /// In en, this message translates to:
  /// **'In list'**
  String get minorBodiesInList;

  /// Badge when a minor body does not clear the local horizon tonight.
  ///
  /// In en, this message translates to:
  /// **'Below horizon'**
  String get minorBodiesBelowHorizonBadge;

  /// Solar safety warning for comets or asteroids with solar elongation under 20 degrees.
  ///
  /// In en, this message translates to:
  /// **'Within {deg}° of the Sun. Never sweep near the Sun with unfiltered optics.'**
  String minorBodiesNearSunWarning(int deg);

  /// Summary of peak altitude, compass direction, and local time for a minor body.
  ///
  /// In en, this message translates to:
  /// **'Peak {alt}° {dir} at {time}'**
  String minorBodiesPeakSummary(int alt, String dir, String time);

  /// Duration a minor body stays above 10 degrees and local horizon obstruction.
  ///
  /// In en, this message translates to:
  /// **'{hours} h above 10°'**
  String minorBodiesVisibleHours(String hours);

  /// Label for J2000 equatorial coordinates.
  ///
  /// In en, this message translates to:
  /// **'J2000 RA / Dec'**
  String get minorBodiesDetailRaDec;

  /// Label for heliocentric distance in AU.
  ///
  /// In en, this message translates to:
  /// **'Sun dist (r)'**
  String get minorBodiesDetailHelio;

  /// Label for geocentric/topocentric distance in AU.
  ///
  /// In en, this message translates to:
  /// **'Earth dist (Δ)'**
  String get minorBodiesDetailGeo;

  /// Label for solar elongation angle.
  ///
  /// In en, this message translates to:
  /// **'Elongation'**
  String get minorBodiesDetailElongation;

  /// Label for Sun-body-observer phase angle.
  ///
  /// In en, this message translates to:
  /// **'Phase angle'**
  String get minorBodiesDetailPhase;

  /// Label for orbital eccentricity.
  ///
  /// In en, this message translates to:
  /// **'Eccentricity (e)'**
  String get minorBodiesDetailEccentricity;

  /// Distance formatted in astronomical units.
  ///
  /// In en, this message translates to:
  /// **'{au} AU'**
  String minorBodiesDetailAu(String au);

  /// Angle formatted in degrees.
  ///
  /// In en, this message translates to:
  /// **'{deg}°'**
  String minorBodiesDetailDeg(String deg);

  /// Title of the Best Nights calendar screen.
  ///
  /// In en, this message translates to:
  /// **'Best Nights'**
  String get bestNightsTitle;

  /// Tooltip/label to open the Best Nights calendar from Tonight.
  ///
  /// In en, this message translates to:
  /// **'Best nights'**
  String get bestNightsOpenAction;

  /// Range toggle option for 7 nights.
  ///
  /// In en, this message translates to:
  /// **'7 nights'**
  String get bestNightsRange7;

  /// Range toggle option for 14 nights.
  ///
  /// In en, this message translates to:
  /// **'14 nights'**
  String get bestNightsRange14;

  /// Label above the highest-scoring night summary.
  ///
  /// In en, this message translates to:
  /// **'Best upcoming night'**
  String get bestNightsTopPick;

  /// Plain-language explanation of the Best Nights scoring weights.
  ///
  /// In en, this message translates to:
  /// **'The score combines weather and lunar darkness; forecasts get less reliable further out, so the weather weight drops from 65% to 35%. Nights beyond the forecast use the Moon only.'**
  String get bestNightsWeightsNote;

  /// Notice shown when no weather forecast is available.
  ///
  /// In en, this message translates to:
  /// **'No weather forecast loaded. Showing lunar darkness scores only.'**
  String get bestNightsMoonOnlyNote;

  /// Badge indicating a night score does not include weather data.
  ///
  /// In en, this message translates to:
  /// **'Moon only'**
  String get bestNightsMoonOnlyBadge;

  /// Best night rating for scores >= 75.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get bestNightsRatingExcellent;

  /// Best night rating for scores 55-74.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get bestNightsRatingGood;

  /// Best night rating for scores 35-54.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get bestNightsRatingFair;

  /// Best night rating for scores < 35.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get bestNightsRatingPoor;

  /// Best night rating during polar day.
  ///
  /// In en, this message translates to:
  /// **'Midnight sun'**
  String get bestNightsRatingPolarDay;

  /// Label for combined night score.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get bestNightsScoreLabel;

  /// Label for moon darkness sub-score.
  ///
  /// In en, this message translates to:
  /// **'Moon darkness'**
  String get bestNightsMoonScoreLabel;

  /// Label for weather sub-score.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get bestNightsWeatherScoreLabel;

  /// Label for fraction of the dark window the Moon is above horizon.
  ///
  /// In en, this message translates to:
  /// **'Moon up in dark window'**
  String get bestNightsMoonUpLabel;

  /// Label for moon illuminated fraction percentage.
  ///
  /// In en, this message translates to:
  /// **'Moon illumination'**
  String get bestNightsMoonIllumLabel;

  /// Label for the darkest twilight window span.
  ///
  /// In en, this message translates to:
  /// **'Dark window'**
  String get bestNightsDarkWindowLabel;

  /// Formatted clear hours estimate for one night.
  ///
  /// In en, this message translates to:
  /// **'{hours} h clear'**
  String bestNightsClearHoursValue(String hours);

  /// Mean cloud cover percentage for one night.
  ///
  /// In en, this message translates to:
  /// **'Cloud {pct}%'**
  String bestNightsCloudValue(int pct);

  /// Button that jumps TonightPage to the selected evening.
  ///
  /// In en, this message translates to:
  /// **'Open this night'**
  String get bestNightsOpenTonight;

  /// Empty/fallback summary when every night is polar day.
  ///
  /// In en, this message translates to:
  /// **'No dark window falls within this range at the current site.'**
  String get bestNightsAllPolarDay;

  /// Short weekday header for Monday.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get bestNightsWeekdayMon;

  /// Short weekday header for Tuesday.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get bestNightsWeekdayTue;

  /// Short weekday header for Wednesday.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get bestNightsWeekdayWed;

  /// Short weekday header for Thursday.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get bestNightsWeekdayThu;

  /// Short weekday header for Friday.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get bestNightsWeekdayFri;

  /// Short weekday header for Saturday.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get bestNightsWeekdaySat;

  /// Short weekday header for Sunday.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get bestNightsWeekdaySun;

  /// Label for the forecast weight applied to the selected night.
  ///
  /// In en, this message translates to:
  /// **'Weather weight'**
  String get bestNightsWeatherWeightLabel;

  /// Screen reader label for a scored calendar cell in Best Nights.
  ///
  /// In en, this message translates to:
  /// **'{date}, score {score}, {rating}'**
  String bestNightsCellSemantics(String date, int score, String rating);

  /// Button on target detail page to open the field-of-view simulator.
  ///
  /// In en, this message translates to:
  /// **'Field of view'**
  String get fovSimOpenButton;

  /// AppBar title of the field-of-view simulator page.
  ///
  /// In en, this message translates to:
  /// **'Field of view'**
  String get fovSimTitle;

  /// Mode toggle label for rectangular camera sensor framing.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get fovSimModeCamera;

  /// Mode toggle label for circular eyepiece field of view.
  ///
  /// In en, this message translates to:
  /// **'Eyepiece'**
  String get fovSimModeEyepiece;

  /// Hint shown when the active equipment has no telescope optics configured.
  ///
  /// In en, this message translates to:
  /// **'Add a telescope focal length and aperture in Equipment to match your gear. Missing values use a 400 mm focal length / 80 mm aperture reference.'**
  String get fovSimNoOpticsHint;

  /// Hint shown when Camera mode is selected without a configured camera sensor.
  ///
  /// In en, this message translates to:
  /// **'No camera sensor is configured on the active equipment. Showing a full-frame (36×24 mm, 5.9 µm) reference sensor.'**
  String get fovSimNoCameraHint;

  /// Section label for selecting eyepiece focal length.
  ///
  /// In en, this message translates to:
  /// **'Eyepiece'**
  String get fovSimEyepieceLabel;

  /// Section label for selecting eyepiece apparent field of view.
  ///
  /// In en, this message translates to:
  /// **'Apparent FOV'**
  String get fovSimAfovLabel;

  /// Label for the framing rotation control.
  ///
  /// In en, this message translates to:
  /// **'Rotation'**
  String get fovSimRotationLabel;

  /// Quick button to reset rotation to 0 degrees.
  ///
  /// In en, this message translates to:
  /// **'0°'**
  String get fovSimRotateReset;

  /// Quick button to rotate framing by 90 degrees.
  ///
  /// In en, this message translates to:
  /// **'+90°'**
  String get fovSimRotate90;

  /// Subtle interaction hint below the FOV chart.
  ///
  /// In en, this message translates to:
  /// **'Drag across the chart or adjust the slider to rotate the frame.'**
  String get fovSimDragHint;

  /// Ledger row label for angular field width and height or diameter.
  ///
  /// In en, this message translates to:
  /// **'Field size'**
  String get fovSimFovSizeLabel;

  /// Ledger row label for eyepiece magnification.
  ///
  /// In en, this message translates to:
  /// **'Magnification'**
  String get fovSimMagnificationLabel;

  /// Ledger row label for camera plate scale in arcsec/pixel.
  ///
  /// In en, this message translates to:
  /// **'Image scale'**
  String get fovSimImageScaleLabel;

  /// Ledger row label for pixel sampling assessment.
  ///
  /// In en, this message translates to:
  /// **'Sampling'**
  String get fovSimSamplingLabel;

  /// Sampling status when plate scale suits typical seeing.
  ///
  /// In en, this message translates to:
  /// **'Well matched'**
  String get fovSimSamplingOptimal;

  /// Sampling status when plate scale is very fine relative to seeing.
  ///
  /// In en, this message translates to:
  /// **'Oversampled'**
  String get fovSimSamplingOversampled;

  /// Sampling status when plate scale is coarse relative to seeing.
  ///
  /// In en, this message translates to:
  /// **'Undersampled'**
  String get fovSimSamplingUndersampled;

  /// Ledger row label indicating whether the target fits inside the frame.
  ///
  /// In en, this message translates to:
  /// **'Target fit'**
  String get fovSimFitsLabel;

  /// Shown when the target fits inside the active field of view.
  ///
  /// In en, this message translates to:
  /// **'Fits comfortably'**
  String get fovSimFitsYes;

  /// Shown when the target exceeds the active field of view.
  ///
  /// In en, this message translates to:
  /// **'Larger than frame'**
  String get fovSimFitsTight;

  /// Ledger row label for number of plotted HYG catalog stars in view.
  ///
  /// In en, this message translates to:
  /// **'Catalog stars'**
  String get fovSimStarCountLabel;

  /// Notice shown when catalog star loading fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load catalog stars. Showing the framing reticle without background stars.'**
  String get fovSimLoadError;

  /// Accessibility label for the FOV canvas.
  ///
  /// In en, this message translates to:
  /// **'Field-of-view simulation centered on {target}, rotated {deg} degrees, showing {stars} stars'**
  String fovSimCanvasSemantics(String target, String deg, int stars);

  /// Short north cardinal direction label on the field-of-view chart.
  ///
  /// In en, this message translates to:
  /// **'N'**
  String get fovSimNorth;

  /// Short east cardinal direction label on the field-of-view chart.
  ///
  /// In en, this message translates to:
  /// **'E'**
  String get fovSimEast;

  /// Button on the target detail screen to open the star-hopping route planner.
  ///
  /// In en, this message translates to:
  /// **'Star-hop'**
  String get starHopOpenButton;

  /// AppBar title prefix for the star-hopping route screen.
  ///
  /// In en, this message translates to:
  /// **'Star-hop'**
  String get starHopTitle;

  /// Label above the finder field-of-view preset chips.
  ///
  /// In en, this message translates to:
  /// **'Finder FOV'**
  String get starHopFinderLabel;

  /// Finder FOV preset chip for a wide low-power eyepiece.
  ///
  /// In en, this message translates to:
  /// **'1.5° Eyepiece'**
  String get starHopPresetEyepiece;

  /// Finder FOV preset chip for a typical 8x50 finder scope.
  ///
  /// In en, this message translates to:
  /// **'5° Finder'**
  String get starHopPresetFinder;

  /// Finder FOV preset chip for 10x50 binoculars.
  ///
  /// In en, this message translates to:
  /// **'7° Binocular'**
  String get starHopPresetBinocular;

  /// Toggle button to show or hide finder field-of-view circles on the star-hop chart.
  ///
  /// In en, this message translates to:
  /// **'Finder circles'**
  String get starHopShowCircles;

  /// Ledger row label for the bright starting anchor star.
  ///
  /// In en, this message translates to:
  /// **'Starting star'**
  String get starHopAnchorLabel;

  /// Ledger row label for total hop count and angular distance.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get starHopStepsLabel;

  /// Formatted hop count, total route distance, and direct anchor-to-target distance.
  ///
  /// In en, this message translates to:
  /// **'{count} hops · {total}° total ({direct}° direct)'**
  String starHopStepsValue(int count, String total, String direct);

  /// Section heading above the ordered list of star-hopping legs.
  ///
  /// In en, this message translates to:
  /// **'Step-by-step hops'**
  String get starHopStepsHeading;

  /// Short usage hint below the step-by-step heading.
  ///
  /// In en, this message translates to:
  /// **'Tap any step to highlight that leg and its finder circle on the chart. Directions are celestial: north points toward the celestial pole, east toward where stars rise.'**
  String get starHopStepHint;

  /// Detail line for a single star-hopping leg showing direction, position angle, angular distance, and finder fields.
  ///
  /// In en, this message translates to:
  /// **'Move {direction} (PA {pa}°) {dist}° · ~{fields} fields'**
  String starHopLegDetail(
    String direction,
    String pa,
    String dist,
    String fields,
  );

  /// Notice shown in sparse sky regions when the planner relaxes the anchor star magnitude threshold.
  ///
  /// In en, this message translates to:
  /// **'No star brighter than mag 3.5 lies nearby; starting from {star} (mag {mag}) instead.'**
  String starHopAnchorRelaxedNotice(String star, String mag);

  /// Notice shown when nearby bright stars are below the minimum altitude and the planner starts from a fainter but higher star instead.
  ///
  /// In en, this message translates to:
  /// **'Brighter stars nearby are too low at this time, so the route starts from {star} (mag {mag}), which is fainter but higher.'**
  String starHopAnchorRelaxedAltitudeNotice(String star, String mag);

  /// Notice shown when all candidate starting stars for a star-hop route lie below the minimum preferred altitude at the reference time.
  ///
  /// In en, this message translates to:
  /// **'No bright starting star stands high enough around this time; {star} is only {alt}° up and may be blocked by terrain.'**
  String starHopAnchorLowNotice(String star, String alt);

  /// Notice shown when catalog star loading fails on the star-hop screen.
  ///
  /// In en, this message translates to:
  /// **'Could not load catalog stars. Please try again later.'**
  String get starHopLoadError;

  /// Notice shown when no star-hop route can be computed.
  ///
  /// In en, this message translates to:
  /// **'Not enough catalog guide stars in this region to plan a star-hop route.'**
  String get starHopNoRoute;

  /// Loading label while the star-hop route is being computed.
  ///
  /// In en, this message translates to:
  /// **'Planning star-hop route…'**
  String get starHopLoading;

  /// Accessibility label for the custom-painted star-hop finding chart.
  ///
  /// In en, this message translates to:
  /// **'Star-hop chart from {anchor} to {target} in {steps} hops totaling {total} degrees'**
  String starHopCanvasSemantics(
    String anchor,
    String target,
    int steps,
    String total,
  );

  /// Equatorial cardinal direction North.
  ///
  /// In en, this message translates to:
  /// **'N'**
  String get starHopCardinalN;

  /// Equatorial cardinal direction Northeast.
  ///
  /// In en, this message translates to:
  /// **'NE'**
  String get starHopCardinalNE;

  /// Equatorial cardinal direction East.
  ///
  /// In en, this message translates to:
  /// **'E'**
  String get starHopCardinalE;

  /// Equatorial cardinal direction Southeast.
  ///
  /// In en, this message translates to:
  /// **'SE'**
  String get starHopCardinalSE;

  /// Equatorial cardinal direction South.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get starHopCardinalS;

  /// Equatorial cardinal direction Southwest.
  ///
  /// In en, this message translates to:
  /// **'SW'**
  String get starHopCardinalSW;

  /// Equatorial cardinal direction West.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get starHopCardinalW;

  /// Equatorial cardinal direction Northwest.
  ///
  /// In en, this message translates to:
  /// **'NW'**
  String get starHopCardinalNW;

  /// Entry card title on the Events page for the Milky Way guide.
  ///
  /// In en, this message translates to:
  /// **'Milky Way Guide'**
  String get milkyWayEntryTitle;

  /// Entry card subtitle on the Events page for the Milky Way guide.
  ///
  /// In en, this message translates to:
  /// **'Galactic core rise, transit, arch panoramas, and season overview'**
  String get milkyWayEntrySubtitle;

  /// AppBar title of the Milky Way guide page.
  ///
  /// In en, this message translates to:
  /// **'Milky Way Guide'**
  String get milkyWayPageTitle;

  /// Loading label on the Milky Way guide page.
  ///
  /// In en, this message translates to:
  /// **'Calculating galactic core and arch windows…'**
  String get milkyWayLoading;

  /// Tooltip for stepping to the previous night.
  ///
  /// In en, this message translates to:
  /// **'Previous night'**
  String get milkyWayPrevNight;

  /// Tooltip for stepping to the next night.
  ///
  /// In en, this message translates to:
  /// **'Next night'**
  String get milkyWayNextNight;

  /// Milky Way night rating: excellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get milkyWayRatingExcellent;

  /// Milky Way night rating: good.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get milkyWayRatingGood;

  /// Milky Way night rating: fair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get milkyWayRatingFair;

  /// Milky Way night rating: poor.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get milkyWayRatingPoor;

  /// Milky Way night rating: not visible.
  ///
  /// In en, this message translates to:
  /// **'Not visible'**
  String get milkyWayRatingNotVisible;

  /// Shown when the selected date has polar day.
  ///
  /// In en, this message translates to:
  /// **'The Sun never sets on this date, so the Milky Way cannot be observed.'**
  String get milkyWayPolarDayNotice;

  /// Shown when the observer latitude is north of ~61 degrees.
  ///
  /// In en, this message translates to:
  /// **'At this latitude the galactic core stays below the horizon all year.'**
  String get milkyWayNeverRisesNotice;

  /// Section heading for galactic core timings.
  ///
  /// In en, this message translates to:
  /// **'Galactic core (Sgr A*)'**
  String get milkyWayCoreHeading;

  /// Ledger row label for galactic core rise time.
  ///
  /// In en, this message translates to:
  /// **'Core rise'**
  String get milkyWayCoreRiseLabel;

  /// Ledger row label for galactic core transit time.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get milkyWayCoreTransitLabel;

  /// Ledger row label for galactic core set time.
  ///
  /// In en, this message translates to:
  /// **'Core set'**
  String get milkyWayCoreSetLabel;

  /// Ledger row label for the usable dark-sky core window.
  ///
  /// In en, this message translates to:
  /// **'Dark-sky window'**
  String get milkyWayCoreWindowLabel;

  /// Shown when there is no usable dark-sky core window.
  ///
  /// In en, this message translates to:
  /// **'No dark-sky window above the horizon threshold'**
  String get milkyWayCoreNoWindow;

  /// Duration formatted as hours and minutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} m'**
  String milkyWayCoreDuration(int hours, int minutes);

  /// Ledger row label for moon illumination at solar midnight.
  ///
  /// In en, this message translates to:
  /// **'Moon at midnight'**
  String get milkyWayMoonLabel;

  /// Shown when the moon is down for the entire core window.
  ///
  /// In en, this message translates to:
  /// **'Moon below horizon throughout window'**
  String get milkyWayMoonDownAllWindow;

  /// Moon interference summary for the core window.
  ///
  /// In en, this message translates to:
  /// **'Moon down {pct}% of window · closest {sep}° from core'**
  String milkyWayMoonUpDetail(int pct, int sep);

  /// Plain note when site light pollution is high.
  ///
  /// In en, this message translates to:
  /// **'Bortle {bortle} sky glow significantly reduces core contrast; darker skies are recommended.'**
  String milkyWayBortleWarning(int bortle);

  /// Heading for the galactic core altitude chart.
  ///
  /// In en, this message translates to:
  /// **'Core altitude curve'**
  String get milkyWayChartHeading;

  /// Accessibility label for the core altitude chart.
  ///
  /// In en, this message translates to:
  /// **'Galactic core altitude curve across the night'**
  String get milkyWayChartSemantics;

  /// Chart legend label for core altitude curve.
  ///
  /// In en, this message translates to:
  /// **'Core alt.'**
  String get milkyWayChartLegendCore;

  /// Chart legend label for the 10-degree minimum altitude line.
  ///
  /// In en, this message translates to:
  /// **'10° usable'**
  String get milkyWayChartLegendThreshold;

  /// Section heading for the Milky Way arch panorama recommendation.
  ///
  /// In en, this message translates to:
  /// **'Milky Way arch panorama'**
  String get milkyWayArchHeading;

  /// Ledger row label for the best arch window.
  ///
  /// In en, this message translates to:
  /// **'Best window'**
  String get milkyWayArchBestWindow;

  /// Ledger row label for the peak arch moment.
  ///
  /// In en, this message translates to:
  /// **'Best moment'**
  String get milkyWayArchPeakLabel;

  /// Ledger row label for galactic plane maximum altitude.
  ///
  /// In en, this message translates to:
  /// **'Band peak altitude'**
  String get milkyWayArchBandAltLabel;

  /// Ledger row label for core altitude and azimuth at best arch moment.
  ///
  /// In en, this message translates to:
  /// **'Core altitude & az.'**
  String get milkyWayArchCoreAltLabel;

  /// Label for an eastern rising Milky Way arch.
  ///
  /// In en, this message translates to:
  /// **'Rising arch (east)'**
  String get milkyWayArchDirectionRising;

  /// Label for a western setting Milky Way arch.
  ///
  /// In en, this message translates to:
  /// **'Setting arch (west)'**
  String get milkyWayArchDirectionSetting;

  /// Ledger row label for arch suitability score.
  ///
  /// In en, this message translates to:
  /// **'Suitability'**
  String get milkyWayArchScoreLabel;

  /// Shown when there is no recommended arch window tonight.
  ///
  /// In en, this message translates to:
  /// **'No suitable arch window tonight. The band may be too high overhead, too low, washed out by moonlight, or blocked by your horizon.'**
  String get milkyWayArchNone;

  /// Section heading for the 12-month Milky Way season overview.
  ///
  /// In en, this message translates to:
  /// **'12-month season overview'**
  String get milkyWaySeasonHeading;

  /// Hint text explaining the 12-month season overview.
  ///
  /// In en, this message translates to:
  /// **'Each month is sampled near new moon. Tap a row to jump to that night.'**
  String get milkyWaySeasonHint;

  /// Short core dark-sky duration in hours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String milkyWayMonthCoreHours(String hours);

  /// Azimuth formatted with compass direction.
  ///
  /// In en, this message translates to:
  /// **'{az}° ({dir})'**
  String milkyWayAzFormat(String az, String dir);

  /// Altitude formatted in degrees.
  ///
  /// In en, this message translates to:
  /// **'{alt}°'**
  String milkyWayAltFormat(String alt);

  /// Title of the account and sign-in screen.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountTitle;

  /// Subtitle on DisplayPage for the account entry when signed out.
  ///
  /// In en, this message translates to:
  /// **'Optional account sign-in. Star Note works offline without an account.'**
  String get accountSettingsEntryDesc;

  /// Subtitle on DisplayPage for the account entry when signed in.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String accountSettingsEntrySignedIn(String email);

  /// Subtitle on DisplayPage for the account entry when Firebase is unconfigured.
  ///
  /// In en, this message translates to:
  /// **'Offline mode (Firebase not set up)'**
  String get accountSettingsEntryOffline;

  /// Section heading for account status on AccountPage.
  ///
  /// In en, this message translates to:
  /// **'Account status'**
  String get accountStatusHeading;

  /// Status title when Firebase is not configured.
  ///
  /// In en, this message translates to:
  /// **'Offline mode'**
  String get accountStatusOfflineTitle;

  /// Plain explanation when account features are not configured.
  ///
  /// In en, this message translates to:
  /// **'Accounts and sync are optional and need your own free Firebase project. Without one, observing plans, solar safety tools, spectroscopy lists, journals, and exports all work offline.'**
  String get accountStatusOfflineBody;

  /// Status title when a local account configuration file failed validation.
  ///
  /// In en, this message translates to:
  /// **'Firebase settings could not be read'**
  String get accountStatusInvalidConfigTitle;

  /// Explanation when account configuration is invalid.
  ///
  /// In en, this message translates to:
  /// **'The Firebase settings are invalid, so account features are temporarily disabled. All other features continue working offline.'**
  String get accountStatusInvalidConfigBody;

  /// Status text when Firebase is configured and no user is signed in.
  ///
  /// In en, this message translates to:
  /// **'Not signed in. Sign in is optional.'**
  String get accountStatusSignedOut;

  /// Status text when a user is signed in.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get accountStatusSignedIn;

  /// Muted note shown when a restored session's token is expired offline.
  ///
  /// In en, this message translates to:
  /// **'Offline — sign-in status will refresh automatically when back online.'**
  String get accountOfflineRefreshPending;

  /// Notice when preference storage fell back to memory.
  ///
  /// In en, this message translates to:
  /// **'Local storage is unavailable for this session. Sign-in metadata will not persist after closing the app.'**
  String get accountSessionOnlyNotice;

  /// Tab/toggle label for email sign-in mode.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get accountModeSignIn;

  /// Tab/toggle label for email sign-up mode.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get accountModeSignUp;

  /// Email input field label.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get accountEmailLabel;

  /// Email input placeholder.
  ///
  /// In en, this message translates to:
  /// **'observer@example.com'**
  String get accountEmailHint;

  /// Password input field label.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get accountPasswordLabel;

  /// Password input placeholder.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get accountPasswordHint;

  /// Optional display name field label during registration.
  ///
  /// In en, this message translates to:
  /// **'Display name (optional)'**
  String get accountDisplayNameLabel;

  /// Optional display name placeholder.
  ///
  /// In en, this message translates to:
  /// **'Name shown on your profile'**
  String get accountDisplayNameHint;

  /// Tooltip for revealing the password field.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get accountShowPasswordTooltip;

  /// Tooltip for obscuring the password field.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get accountHidePasswordTooltip;

  /// Primary button to submit email sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get accountSignInButton;

  /// Primary button to submit email sign-up.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get accountSignUpButton;

  /// Button to open the password reset dialog.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get accountForgotPasswordButton;

  /// Button to start Google system-browser sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get accountGoogleSignInButton;

  /// Short note under the Google sign-in button.
  ///
  /// In en, this message translates to:
  /// **'Opens your system browser to complete sign-in.'**
  String get accountGoogleHint;

  /// Muted status shown while waiting for the Google OAuth browser callback.
  ///
  /// In en, this message translates to:
  /// **'Browser sign-in opened. Complete sign-in there and return here.'**
  String get accountGoogleWaiting;

  /// Button to cancel an in-progress Google browser sign-in.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get accountGoogleCancelButton;

  /// Section heading for signed-in user profile details.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get accountProfileHeading;

  /// Row label for signed-in email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get accountProfileEmailLabel;

  /// Row label for signed-in display name.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get accountProfileNameLabel;

  /// Row label for sign-in provider.
  ///
  /// In en, this message translates to:
  /// **'Sign-in method'**
  String get accountProfileProviderLabel;

  /// Provider display name for email/password.
  ///
  /// In en, this message translates to:
  /// **'Email and password'**
  String get accountProviderPassword;

  /// Provider display name for Google.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get accountProviderGoogle;

  /// Button to trigger sign-out confirmation.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOutButton;

  /// Confirmation dialog title before signing out.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get accountSignOutDialogTitle;

  /// Confirmation dialog body before signing out.
  ///
  /// In en, this message translates to:
  /// **'Sign-in tokens will be removed from this device\'s secure storage. Your local observing sites, equipment, and journal entries will stay on this device.'**
  String get accountSignOutDialogBody;

  /// Confirm action in the sign-out dialog.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOutConfirm;

  /// Title of the password reset dialog.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get accountResetDialogTitle;

  /// Instructions inside the password reset dialog.
  ///
  /// In en, this message translates to:
  /// **'Enter your account email to receive a password reset link.'**
  String get accountResetDialogBody;

  /// Submit action in the password reset dialog.
  ///
  /// In en, this message translates to:
  /// **'Send reset email'**
  String get accountResetSendButton;

  /// Heading for the security explanation panel on AccountPage.
  ///
  /// In en, this message translates to:
  /// **'How credentials are stored'**
  String get accountSecurityNoteHeading;

  /// Body text explaining token storage security.
  ///
  /// In en, this message translates to:
  /// **'Passwords are never saved on this device. Sign-in tokens are stored only in the system secure storage (Windows Credential Manager or Android Keystore) and are cleared when you sign out. Sign-in and password reset send your email (and password) over HTTPS to Google Firebase Authentication; Star Note itself does not store passwords.'**
  String get accountSecurityNoteBody;

  /// Feedback banner after successful sign-in.
  ///
  /// In en, this message translates to:
  /// **'Signed in.'**
  String get accountFeedbackSignedIn;

  /// Feedback banner after successful registration.
  ///
  /// In en, this message translates to:
  /// **'Account created and signed in.'**
  String get accountFeedbackSignedUp;

  /// Feedback banner after successful sign-out.
  ///
  /// In en, this message translates to:
  /// **'Signed out. Local data remains on this device.'**
  String get accountFeedbackSignedOut;

  /// Feedback banner after sending a password reset email.
  ///
  /// In en, this message translates to:
  /// **'Password reset email sent to {email}.'**
  String accountFeedbackResetSent(String email);

  /// Error text for AccountErrorCode.notConfigured.
  ///
  /// In en, this message translates to:
  /// **'Set up Firebase to use account features.'**
  String get accountErrorNotConfigured;

  /// Error text for AccountErrorCode.invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get accountErrorInvalidEmail;

  /// Error text for AccountErrorCode.weakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get accountErrorWeakPassword;

  /// Error text for AccountErrorCode.emailAlreadyInUse.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get accountErrorEmailInUse;

  /// Error text for AccountErrorCode.invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get accountErrorInvalidCredentials;

  /// Error text for AccountErrorCode.userDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled.'**
  String get accountErrorUserDisabled;

  /// Error text for AccountErrorCode.tooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a moment and try again.'**
  String get accountErrorTooManyRequests;

  /// Error text for AccountErrorCode.sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Sign in again to continue.'**
  String get accountErrorSessionExpired;

  /// Error text for AccountErrorCode.networkError.
  ///
  /// In en, this message translates to:
  /// **'Network unavailable or request timed out. Check your connection and try again.'**
  String get accountErrorNetwork;

  /// Error text for AccountErrorCode.cancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was cancelled.'**
  String get accountErrorCancelled;

  /// Error text for AccountErrorCode.oauthNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in is not set up.'**
  String get accountErrorOAuthNotConfigured;

  /// Error text for AccountErrorCode.oauthFailed.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in could not be completed. Try again.'**
  String get accountErrorOAuthFailed;

  /// Error text for AccountErrorCode.storageError.
  ///
  /// In en, this message translates to:
  /// **'Could not access system secure storage on this device.'**
  String get accountErrorStorage;

  /// Error text for AccountErrorCode.serviceError.
  ///
  /// In en, this message translates to:
  /// **'Authentication service returned an unexpected response. Try again later.'**
  String get accountErrorService;

  /// Browser loopback response shown when Google OAuth sign-in succeeds.
  ///
  /// In en, this message translates to:
  /// **'Sign-in received. You may close this tab and return to Star Note.'**
  String get accountOAuthPageReceived;

  /// Browser loopback response shown when the user cancels Google OAuth sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was cancelled. You may close this tab and return to Star Note.'**
  String get accountOAuthPageCancelled;

  /// Browser loopback response shown when Google OAuth sign-in returns an error or misses the authorization code.
  ///
  /// In en, this message translates to:
  /// **'Sign-in could not be completed. You may close this tab and return to Star Note.'**
  String get accountOAuthPageFailed;

  /// Browser loopback response shown when the OAuth callback state parameter is missing or mismatched.
  ///
  /// In en, this message translates to:
  /// **'Sign-in verification failed. Please retry from Star Note.'**
  String get accountOAuthPageVerificationFailed;

  /// Browser loopback response shown if the OAuth callback tab is reloaded after sign-in finished.
  ///
  /// In en, this message translates to:
  /// **'Sign-in has already completed. You may close this tab.'**
  String get accountOAuthPageAlreadyCompleted;

  /// Section heading for cloud synchronization controls on AccountPage.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync'**
  String get accountSyncHeading;

  /// Row label for current cloud sync status.
  ///
  /// In en, this message translates to:
  /// **'Sync status'**
  String get accountSyncStatusLabel;

  /// Sync status when signed in and all local changes are synced.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get accountSyncStatusSynced;

  /// Sync status while a sync pass is running.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get accountSyncStatusSyncing;

  /// Sync status when local changes have not yet been uploaded.
  ///
  /// In en, this message translates to:
  /// **'Changes waiting to sync'**
  String get accountSyncStatusPending;

  /// Sync status when the last sync could not reach the network.
  ///
  /// In en, this message translates to:
  /// **'Offline · changes queued locally'**
  String get accountSyncStatusOfflineQueued;

  /// Sync status when waiting for retry backoff or rate-limit cooldown.
  ///
  /// In en, this message translates to:
  /// **'Temporarily paused · wait before retrying'**
  String get accountSyncStatusBackoff;

  /// Sync status when local data belongs to a different previously synced account.
  ///
  /// In en, this message translates to:
  /// **'Confirmation needed before syncing'**
  String get accountSyncStatusNeedsMergeConfirmation;

  /// Sync status when the server rejected the session token.
  ///
  /// In en, this message translates to:
  /// **'Sign-in expired · sign in again to sync'**
  String get accountSyncStatusUnauthorized;

  /// Sync status after a server or data error.
  ///
  /// In en, this message translates to:
  /// **'Sync could not be completed'**
  String get accountSyncStatusError;

  /// Sync status when local storage fell back to memory-only mode.
  ///
  /// In en, this message translates to:
  /// **'Sync unavailable in this session'**
  String get accountSyncStatusLocalOnly;

  /// Reassuring note shown when Firebase is configured but the user is signed out.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync is paused while signed out. Your saved sites, equipment, and journal entries stay on this device.'**
  String get accountSyncSignedOutNotice;

  /// Row label for the last completed sync timestamp.
  ///
  /// In en, this message translates to:
  /// **'Last synced'**
  String get accountSyncLastSyncedLabel;

  /// Shown when no cloud sync has completed yet.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get accountSyncLastSyncedNever;

  /// Row label for the number of local records awaiting upload.
  ///
  /// In en, this message translates to:
  /// **'Pending changes'**
  String get accountSyncPendingLabel;

  /// Shown when there are zero pending local changes.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get accountSyncPendingNone;

  /// Count of local records waiting to be pushed to cloud sync.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting} other{{count} changes waiting}}'**
  String accountSyncPendingCount(int count);

  /// Helper text explaining when automatic cloud sync runs while signed in.
  ///
  /// In en, this message translates to:
  /// **'While signed in, sync runs automatically when the app starts, when you return to it, and about 30 seconds after a change.'**
  String get accountSyncAutoHint;

  /// Helper text explaining that pending changes remain safe offline.
  ///
  /// In en, this message translates to:
  /// **'Changes are safely stored in your local database and will upload when you sync online.'**
  String get accountSyncOfflineQueueHint;

  /// Helper text showing when server cooldown clears before the next manual sync.
  ///
  /// In en, this message translates to:
  /// **'Will retry automatically around {time}, or tap Sync now.'**
  String accountSyncRetryHint(String time);

  /// Privacy warning shown before uploading local data left by a different account.
  ///
  /// In en, this message translates to:
  /// **'This device has sites, equipment, and journal entries left from another account. Syncing will upload them to the currently signed-in account.'**
  String get accountSyncMergeWarning;

  /// Button label to confirm merging local records into the current account and sync.
  ///
  /// In en, this message translates to:
  /// **'Merge and sync'**
  String get accountSyncMergeConfirmButton;

  /// Button label to decline merging local records into the current account for now.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get accountSyncMergeCancelButton;

  /// Compact summary of the last completed sync pass.
  ///
  /// In en, this message translates to:
  /// **'Pulled {pulled} · Pushed {pushed}'**
  String accountSyncSummaryResult(int pulled, int pushed);

  /// Shown after a sync pass when zero records needed pulling or pushing.
  ///
  /// In en, this message translates to:
  /// **'Checked · already up to date'**
  String get accountSyncSummaryUpToDate;

  /// Button label to run a manual cloud sync immediately.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get accountSyncNowButton;

  /// Button label while manual sync is running.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get accountSyncNowBusyButton;

  /// Error detail when sync fails due to offline network or timeout.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the sync server. Your local changes remain queued safely.'**
  String get accountSyncErrorOffline;

  /// Error detail when Firestore returns HTTP 429 or quota limit.
  ///
  /// In en, this message translates to:
  /// **'Sync server rate limit reached. Wait a moment and try again.'**
  String get accountSyncErrorRateLimited;

  /// Error detail when sync fails due to expired or invalid credentials.
  ///
  /// In en, this message translates to:
  /// **'Your session could not be verified. Sign in again to resume syncing.'**
  String get accountSyncErrorUnauthorized;

  /// Error detail when the sync server returns a 5xx or unknown error.
  ///
  /// In en, this message translates to:
  /// **'The sync service returned an unexpected error. Try again later.'**
  String get accountSyncErrorServer;

  /// Error detail when remote data fails validation.
  ///
  /// In en, this message translates to:
  /// **'Some remote records could not be read cleanly. Local data was kept intact.'**
  String get accountSyncErrorInvalidData;

  /// Row label showing the active coordinate fuzzing precision for cloud sync.
  ///
  /// In en, this message translates to:
  /// **'Location privacy'**
  String get accountSyncPrivacyLabel;

  /// Indicates that coordinates are fuzzed to the chosen precision before syncing.
  ///
  /// In en, this message translates to:
  /// **'Fuzzed to {precision} before upload'**
  String accountSyncPrivacyFuzzed(String precision);

  /// Indicates that coordinate fuzzing is off for cloud sync.
  ///
  /// In en, this message translates to:
  /// **'Exact coordinates uploaded'**
  String get accountSyncPrivacyExact;

  /// Button to open PrivacyPage from the cloud sync section.
  ///
  /// In en, this message translates to:
  /// **'Privacy settings'**
  String get accountSyncPrivacyManageButton;

  /// Toggle title for opt-in journal photo thumbnail synchronization.
  ///
  /// In en, this message translates to:
  /// **'Sync journal photo thumbnails'**
  String get accountSyncThumbnailsTitle;

  /// Toggle description explaining thumbnail generation, EXIF removal, and local-only originals.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Original photos stay on this device. When enabled, a small thumbnail (up to 64 KiB, with camera and GPS metadata removed) is uploaded instead.'**
  String get accountSyncThumbnailsDesc;

  /// Subheading for the Firebase Spark free-tier quota reminder.
  ///
  /// In en, this message translates to:
  /// **'Free-tier quota note'**
  String get accountSyncQuotaHeading;

  /// Plain-language explanation of Firebase Spark free-tier limits.
  ///
  /// In en, this message translates to:
  /// **'Firebase Spark free plan provides 50,000 reads and 20,000 writes per day, plus 1 GiB of storage. Typical personal observing lists and logs use a tiny fraction; enabling thumbnails uses more reads and storage. If daily quota is reached, sync pauses until reset and local data stays intact.'**
  String get accountSyncQuotaBody;

  /// Button on the account page that opens the user's own Firebase project settings.
  ///
  /// In en, this message translates to:
  /// **'Firebase settings'**
  String get firebaseSettingsEntryAction;

  /// Title of the Firebase settings page.
  ///
  /// In en, this message translates to:
  /// **'Firebase settings'**
  String get firebaseSettingsTitle;

  /// Explains that accounts use the user's own Firebase project.
  ///
  /// In en, this message translates to:
  /// **'Sign-in and sync run on a Firebase project you own. The free plan is enough for personal use and needs no credit card.'**
  String get firebaseSettingsIntro;

  /// Status when no Firebase project is saved.
  ///
  /// In en, this message translates to:
  /// **'No project saved yet.'**
  String get firebaseSettingsStatusNotSet;

  /// Status showing the saved Firebase project ID.
  ///
  /// In en, this message translates to:
  /// **'Saved project: {projectId}'**
  String firebaseSettingsStatusSaved(String projectId);

  /// Label for the Firebase project ID field.
  ///
  /// In en, this message translates to:
  /// **'Project ID'**
  String get firebaseSettingsProjectIdLabel;

  /// Label for the Firebase Web API key field.
  ///
  /// In en, this message translates to:
  /// **'Web API key'**
  String get firebaseSettingsWebApiKeyLabel;

  /// Explains the optional Google OAuth fields.
  ///
  /// In en, this message translates to:
  /// **'Optional: only needed for signing in with Google. Leave empty to use email sign-in.'**
  String get firebaseSettingsGoogleOptional;

  /// Label for the Google OAuth client ID field.
  ///
  /// In en, this message translates to:
  /// **'Google client ID'**
  String get firebaseSettingsClientIdLabel;

  /// Label for the Google OAuth client secret field.
  ///
  /// In en, this message translates to:
  /// **'Google client secret'**
  String get firebaseSettingsClientSecretLabel;

  /// Button that saves the Firebase settings.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get firebaseSettingsSaveAction;

  /// Button that deletes the saved Firebase settings.
  ///
  /// In en, this message translates to:
  /// **'Delete settings'**
  String get firebaseSettingsDeleteAction;

  /// Title of the delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete Firebase settings?'**
  String get firebaseSettingsDeleteDialogTitle;

  /// Body of the delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'You will be signed out and sync will stop. Observing data on this device and in your Firebase project is kept.'**
  String get firebaseSettingsDeleteDialogBody;

  /// Feedback after saving Firebase settings.
  ///
  /// In en, this message translates to:
  /// **'Saved. Restart Star Note to sign in.'**
  String get firebaseSettingsFeedbackSaved;

  /// Feedback after deleting Firebase settings.
  ///
  /// In en, this message translates to:
  /// **'Deleted. Restart Star Note to finish.'**
  String get firebaseSettingsFeedbackDeleted;

  /// Validation error for the project ID.
  ///
  /// In en, this message translates to:
  /// **'Check the project ID: lowercase letters, digits, and hyphens only, such as star-note-12345.'**
  String get firebaseSettingsFeedbackInvalidProjectId;

  /// Validation error for the Web API key.
  ///
  /// In en, this message translates to:
  /// **'Enter the Web API key without spaces.'**
  String get firebaseSettingsFeedbackInvalidWebApiKey;

  /// Validation error for the Google OAuth fields.
  ///
  /// In en, this message translates to:
  /// **'The Google client ID and secret cannot contain spaces.'**
  String get firebaseSettingsFeedbackInvalidGoogleClient;

  /// Error when secure storage fails.
  ///
  /// In en, this message translates to:
  /// **'The system secure storage rejected the change. Nothing was saved to a plain file.'**
  String get firebaseSettingsFeedbackStorageError;

  /// Feedback after copying Firestore rules.
  ///
  /// In en, this message translates to:
  /// **'Security rules copied.'**
  String get firebaseSettingsFeedbackRulesCopied;

  /// Error when the Firebase console link cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser. Go to {url}'**
  String firebaseSettingsFeedbackLinkFailed(String url);

  /// Heading above the setup steps.
  ///
  /// In en, this message translates to:
  /// **'Setting up a project'**
  String get firebaseSettingsStepsHeading;

  /// Numbered steps for creating a Firebase project.
  ///
  /// In en, this message translates to:
  /// **'1. Open the Firebase console and create a project. Google Analytics is not needed.\n2. In Authentication, turn on Email/Password.\n3. Create a Firestore database in production mode, then paste the security rules into its Rules tab and publish.\n4. In Project settings, copy the project ID and Web API key into the fields above.'**
  String get firebaseSettingsStepsBody;

  /// Button that opens the Firebase console in the browser.
  ///
  /// In en, this message translates to:
  /// **'Open Firebase console'**
  String get firebaseSettingsOpenConsoleAction;

  /// Button that copies the Firestore security rules.
  ///
  /// In en, this message translates to:
  /// **'Copy security rules'**
  String get firebaseSettingsCopyRulesAction;

  /// Explains where the settings are stored.
  ///
  /// In en, this message translates to:
  /// **'These values are kept only in this device\'s system secure storage. Enter them again on each device.'**
  String get firebaseSettingsStorageNote;

  /// Filter chip for double stars.
  ///
  /// In en, this message translates to:
  /// **'Doubles'**
  String get tonightCategoryDoubleStar;

  /// Filter chip for variable stars.
  ///
  /// In en, this message translates to:
  /// **'Variables'**
  String get tonightCategoryVariableStar;

  /// Object type label.
  ///
  /// In en, this message translates to:
  /// **'Double star'**
  String get targetTypeDoubleStar;

  /// Object type label.
  ///
  /// In en, this message translates to:
  /// **'Variable star'**
  String get targetTypeVariableStar;

  /// Object type in exported lists, saying the magnitude is an estimate.
  ///
  /// In en, this message translates to:
  /// **'Variable star (estimated brightness)'**
  String get targetTypeVariableEstimated;

  /// Object type in exported lists for a double star whose magnitude is an estimate because it also varies.
  ///
  /// In en, this message translates to:
  /// **'Double star (estimated brightness)'**
  String get targetTypeDoubleEstimated;

  /// Angular separation of a double star in a card summary.
  ///
  /// In en, this message translates to:
  /// **'{value}″ apart'**
  String targetCardSeparation(String value);

  /// What to expect from a double star.
  ///
  /// In en, this message translates to:
  /// **'Two stars side by side. Compare their brightness and colour.'**
  String get targetExpectDouble;

  /// Shown when a double star cannot be resolved.
  ///
  /// In en, this message translates to:
  /// **'This setup cannot split the pair in typical seeing, so it shows as one star.'**
  String get targetExpectDoubleUnsplit;

  /// What to do with a variable star.
  ///
  /// In en, this message translates to:
  /// **'Compare it with nearby stars of known brightness, then look again on a later night.'**
  String get targetExpectVariable;

  /// Estimated magnitude of a variable star.
  ///
  /// In en, this message translates to:
  /// **'about {magnitude} (estimated)'**
  String variableEstimateValue(String magnitude);

  /// Magnitude range of a variable star.
  ///
  /// In en, this message translates to:
  /// **'{brightest} to {faintest} mag'**
  String variableRangeValue(String brightest, String faintest);

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Double star'**
  String get targetDetailDoubleHeading;

  /// Section heading.
  ///
  /// In en, this message translates to:
  /// **'Variable star'**
  String get targetDetailVariableHeading;

  /// Row label.
  ///
  /// In en, this message translates to:
  /// **'Separation'**
  String get targetDetailSeparation;

  /// Row label.
  ///
  /// In en, this message translates to:
  /// **'Position angle (N through E)'**
  String get targetDetailPositionAngle;

  /// Row label.
  ///
  /// In en, this message translates to:
  /// **'Magnitudes of the two'**
  String get targetDetailPairMagnitudes;

  /// Row label for the year of the measurement.
  ///
  /// In en, this message translates to:
  /// **'Measured in'**
  String get targetDetailMeasured;

  /// Row label.
  ///
  /// In en, this message translates to:
  /// **'Other components'**
  String get targetDetailOtherPairs;

  /// Row label.
  ///
  /// In en, this message translates to:
  /// **'With this setup'**
  String get targetDetailSplit;

  /// Row value.
  ///
  /// In en, this message translates to:
  /// **'Can be split'**
  String get targetDetailSplitYes;

  /// Row value.
  ///
  /// In en, this message translates to:
  /// **'Too close to split'**
  String get targetDetailSplitNo;

  /// Row value when the separation is fine but the fainter star cannot be seen.
  ///
  /// In en, this message translates to:
  /// **'Wide enough, but the companion is not visible tonight'**
  String get targetDetailSplitFaint;

  /// Row label.
  ///
  /// In en, this message translates to:
  /// **'Variability type (VSX)'**
  String get targetDetailVariableType;

  /// Row label.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get targetDetailPeriod;

  /// Row value.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String targetDetailPeriodDays(String days);

  /// Row label for the magnitude range.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get targetDetailRange;

  /// Row label for tonight's brightness.
  ///
  /// In en, this message translates to:
  /// **'Tonight'**
  String get targetDetailTonight;

  /// Row value when brightness cannot be estimated.
  ///
  /// In en, this message translates to:
  /// **'Cannot be estimated from the catalogue data'**
  String get variableNoEstimate;

  /// Caveat under variable star data.
  ///
  /// In en, this message translates to:
  /// **'Estimated from the catalogued period. The real brightness and eclipse times can differ a lot, so do not treat this as a forecast.'**
  String get variableEstimateCaveat;

  /// Data attribution.
  ///
  /// In en, this message translates to:
  /// **'Data: Washington Double Star Catalog (US Naval Observatory), via CDS VizieR.'**
  String get doubleStarSource;

  /// Data attribution.
  ///
  /// In en, this message translates to:
  /// **'Data: AAVSO International Variable Star Index (VSX), via CDS VizieR.'**
  String get variableStarSource;

  /// Variant of privacySettingsEntryDesc used while accounts and cloud sync are hidden.
  ///
  /// In en, this message translates to:
  /// **'Location privacy when sharing, plain-language privacy notice, and imported lists.'**
  String get privacySettingsEntryDescLocal;

  /// Variant of privacyNoticeSitesBody used while accounts and cloud sync are hidden.
  ///
  /// In en, this message translates to:
  /// **'Shared observing lists omit site names and coordinates unless you opt in.'**
  String get privacyNoticeSitesBodyLocal;

  /// Variant of privacyNoticePhotosBody used while accounts and cloud sync are hidden.
  ///
  /// In en, this message translates to:
  /// **'Attached photos and sketches are copied into the app\'s private folder and are never uploaded.'**
  String get privacyNoticePhotosBodyLocal;

  /// Variant of privacyNoticeKeysTitle used while accounts and cloud sync are hidden.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get privacyNoticeKeysTitleLocal;

  /// Variant of privacyNoticeKeysBody used while accounts and cloud sync are hidden.
  ///
  /// In en, this message translates to:
  /// **'If you enable the AI observing guide, your Anthropic API key is stored only in the system\'s secure storage (Windows Credential Manager, Android Keystore) and is never written to settings or log files. It is sent only to api.anthropic.com when you use the guide or tidy a note.'**
  String get privacyNoticeKeysBodyLocal;

  /// Variant of privacyNoticeNetworkBody used while accounts and cloud sync are hidden.
  ///
  /// In en, this message translates to:
  /// **'Star Note includes no analytics, advertising, or tracking SDKs. Network requests happen only for features you use: Open-Meteo weather (optional toggle, coordinates rounded to 0.01°), Nominatim place search when you search, OpenStreetMap tiles when you open the map picker, NOAA, SDO and GONG solar feeds on the Solar tab, CelesTrak orbital elements when you open satellite passes, Minor Planet Center elements when you open comets and asteroids, optional update checks, and the optional Claude AI guide once you add your own key (api.anthropic.com; sends your question and tonight\'s summary with coordinates rounded to 0.01° and no site name; when you ask it to tidy a journal note: the note text, target name and observing conditions, without site, coordinates, photos or sketches). With system notifications turned on, reminders also check while the app is in use or (on Android) in the background: they download forecasts under the same weather setting and, if you have used the satellite page, refresh CelesTrak orbit data.'**
  String get privacyNoticeNetworkBodyLocal;

  /// Tooltip of the map button that shows or hides the light-pollution overlay.
  ///
  /// In en, this message translates to:
  /// **'Light pollution layer'**
  String get mapSkyGlowToggle;

  /// Heading of the light-pollution legend.
  ///
  /// In en, this message translates to:
  /// **'Bortle class: the higher, the brighter the sky'**
  String get mapSkyGlowLegendTitle;

  /// Legend entry for areas the light-pollution grid does not cover.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get mapSkyGlowNoData;

  /// Credit shown on the map while the overlay is on.
  ///
  /// In en, this message translates to:
  /// **'Light pollution: Falchi et al. (2016), CC BY-NC 4.0'**
  String get mapSkyGlowCredit;

  /// Shown when the bundled grid cannot be read.
  ///
  /// In en, this message translates to:
  /// **'The light pollution data could not be loaded.'**
  String get mapSkyGlowFailed;

  /// Title of the about page and its menu entry.
  ///
  /// In en, this message translates to:
  /// **'About and licences'**
  String get aboutTitle;

  /// App version line.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// Introduction above the credits.
  ///
  /// In en, this message translates to:
  /// **'Star Note is free and not for commercial use. It is built on the work below.'**
  String get aboutIntro;

  /// Button opening the Flutter licence page.
  ///
  /// In en, this message translates to:
  /// **'Licence texts for packages and fonts'**
  String get aboutPackageLicences;

  /// Credits section heading.
  ///
  /// In en, this message translates to:
  /// **'Data included in the app'**
  String get aboutDataHeading;

  /// Credits section heading.
  ///
  /// In en, this message translates to:
  /// **'Online services'**
  String get aboutOnlineHeading;

  /// Credits section heading.
  ///
  /// In en, this message translates to:
  /// **'Code and fonts'**
  String get aboutSoftwareHeading;

  /// Licence line of a credit.
  ///
  /// In en, this message translates to:
  /// **'Licence: {licence}'**
  String aboutLicence(String licence);

  /// Licence line when no licence is recorded.
  ///
  /// In en, this message translates to:
  /// **'Licence: none on record. Credited here; see the provider for its terms.'**
  String get aboutLicenceNotStated;

  /// Shown when a credit link cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser. Go to {url}'**
  String aboutLinkFailed(String url);

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Deep-sky catalogue (Messier, NGC, IC). Reformatted, filtered and given Chinese names; the result is shared under the same licence.'**
  String get creditOpenNgc;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Bright stars and their spectral types. Reformatted, filtered and given Chinese names; shared under the same licence.'**
  String get creditHyg;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Some Chinese star names, from the Chinese sky culture, converted to Traditional Chinese.'**
  String get creditStellarium;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Corrections to the spectral types of 24 stars.'**
  String get creditBsc;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Double stars, filtered from the catalogue maintained at the U.S. Naval Observatory. Used non-commercially.'**
  String get creditWds;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Variable stars, filtered from the database operated at AAVSO. Used non-commercially.'**
  String get creditVsx;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'This research has made use of the VizieR catalogue access tool, which supplied the double and variable star extracts.'**
  String get creditVizier;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Light-pollution grid, reduced from 30 arc-seconds to 3 arc-minutes. Non-commercial use only.'**
  String get creditSkyGlow;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Finds the time zone for coordinates. Boundaries are derived from OpenStreetMap, © OpenStreetMap contributors.'**
  String get creditTimeZoneBoundaries;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Time zone and daylight saving rules.'**
  String get creditIana;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Meteor shower parameters.'**
  String get creditImo;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'The object list behind the Herschel 400 progress. Taken from Wikipedia tables and the League\'s printed manual.'**
  String get creditHerschel;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Map tiles in the map picker. © OpenStreetMap contributors.'**
  String get creditOsm;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Place-name search. Place data © OpenStreetMap contributors.'**
  String get creditNominatim;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Weather forecasts. Weather data by Open-Meteo.com.'**
  String get creditOpenMeteo;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Sunspot regions and solar X-ray flares.'**
  String get creditNoaa;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Reference images of the Sun.'**
  String get creditSdo;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Hydrogen-alpha reference image of the Sun.'**
  String get creditGong;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Orbital elements for satellite passes.'**
  String get creditCelesTrak;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Orbital elements of comets and asteroids.'**
  String get creditMpc;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'The optional AI guide, with your own key.'**
  String get creditClaude;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Positions of the Sun, Moon and planets, rise and set times.'**
  String get creditAstronomyEngine;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Method for predicting satellite positions, reimplemented in this app.'**
  String get creditSgp4;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Headings in Latin script.'**
  String get creditFontFraunces;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Body text and figures.'**
  String get creditFontPlex;

  /// Credit note.
  ///
  /// In en, this message translates to:
  /// **'Chinese headings.'**
  String get creditFontNotoSerif;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Jupiter\'s moons'**
  String get jupiterMoonsHeading;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Time shown'**
  String get jupiterTimeLabel;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Diagram of Jupiter and its four large moons'**
  String get jupiterDiagramLabel;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'North up, east left, as in the sky seen by eye. A telescope may flip or mirror this.'**
  String get jupiterOrientation;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Io'**
  String get jupiterMoonIo;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Europa'**
  String get jupiterMoonEuropa;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Ganymede'**
  String get jupiterMoonGanymede;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Callisto'**
  String get jupiterMoonCallisto;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'East {radii}'**
  String jupiterMoonEast(String radii);

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'West {radii}'**
  String jupiterMoonWest(String radii);

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'In front of the disc'**
  String get jupiterMoonTransit;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Behind the disc, hidden'**
  String get jupiterMoonOcculted;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'In Jupiter\'s shadow, dark'**
  String get jupiterMoonEclipsed;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Distances are from Jupiter\'s centre, in Jupiter radii.'**
  String get jupiterRadiiNote;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Great Red Spot at mid-disc'**
  String get redSpotHeading;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Jupiter {altitude}° up'**
  String redSpotTransit(int altitude);

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'No crossing between sunset and sunrise while Jupiter is above the horizon.'**
  String get redSpotNone;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Times are approximate and may be off by 10 minutes or more: the spot drifts. Based on System II longitude {longitude}° measured on {date}, drifting {drift}° every 30 days. It can be seen for about 50 minutes either side.'**
  String redSpotCaveat(int longitude, String date, String drift);

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'No times shown: the spot\'s longitude in this version was measured on {date}, too long before or after this night to be reliable.'**
  String redSpotStale(String date);

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Saturn\'s rings'**
  String get saturnRingsHeading;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Tilt towards us'**
  String get saturnTiltLabel;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Face shown'**
  String get saturnFaceLabel;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'North face'**
  String get saturnFaceNorth;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'South face'**
  String get saturnFaceSouth;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Nearly edge-on: the rings show as a thin line or not at all.'**
  String get saturnEdgeOn;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Landmarks near the terminator'**
  String get moonFeaturesHeading;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'For {time}, when the Moon is highest in the dark sky.'**
  String moonFeaturesTime(String time);

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'The Moon does not rise 10° above the horizon in the dark tonight.'**
  String get moonFeaturesMoonDown;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'None of the listed landmarks is near the terminator tonight.'**
  String get moonFeaturesNone;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Sun {altitude}° up there, just after local sunrise'**
  String moonFeatureSunrise(int altitude);

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Sun {altitude}° up there, before local sunset'**
  String moonFeatureSunset(int altitude);

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'{direction, select, n{North part of the disc} s{South part of the disc} e{East part of the disc} w{West part of the disc} ne{North-east part of the disc} nw{North-west part of the disc} se{South-east part of the disc} sw{South-west part of the disc} other{Middle of the disc}}'**
  String moonFeaturePlace(String direction);

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Directions are as seen by eye: north up, east left. A telescope may flip or mirror them. Low Sun means long shadows.'**
  String get moonFeaturesOrientation;

  /// Jupiter, Saturn and Moon details on the target page.
  ///
  /// In en, this message translates to:
  /// **'Names and coordinates: IAU/USGS Gazetteer of Planetary Nomenclature.'**
  String get moonFeaturesSource;

  /// Button that records an observation in the journal
  ///
  /// In en, this message translates to:
  /// **'Log this observation'**
  String get journalLogObservation;

  /// Same button once an entry exists for that date
  ///
  /// In en, this message translates to:
  /// **'Open the journal entry'**
  String get journalOpenLogged;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Sketches'**
  String get journalSketchesHeading;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Sketches stay on this device and are not uploaded.'**
  String get journalSketchesLocalNote;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get journalDrawSketch;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Attach image'**
  String get journalAddSketchImage;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Remove sketch'**
  String get journalRemoveSketch;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Choose a sketch image'**
  String get journalSketchPickerTitle;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Eyepiece sketch'**
  String get journalSketchTitle;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Pen'**
  String get journalSketchPen;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get journalSketchEraser;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get journalSketchUndo;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Keep sketch'**
  String get journalSketchDone;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'Discard this sketch?'**
  String get journalSketchDiscardTitle;

  /// Journal sketches
  ///
  /// In en, this message translates to:
  /// **'The drawing has not been added to the entry.'**
  String get journalSketchDiscardBody;

  /// Number of sketches attached to an entry.
  ///
  /// In en, this message translates to:
  /// **'{count} sketches'**
  String journalSketchCount(int count);

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Tidy note with AI'**
  String get journalTidyAction;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Add your Claude API key first'**
  String get journalTidyNoKeyTitle;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Tidying uses your own Anthropic account. Create an API key at console.anthropic.com, then paste it into the AI settings. The key stays in this device’s secure storage, and requests are billed to your account.'**
  String get journalTidyNoKeyBody;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Open AI settings'**
  String get journalTidyOpenSettings;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'What will be sent'**
  String get journalTidyDisclosureTitle;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Your note, the target name and the observing conditions below go to Anthropic (api.anthropic.com) using your API key, with instructions to tidy the note without adding anything. The site name, coordinates, equipment, photos and sketches are not sent. Anything you typed in the note is sent as written.'**
  String get journalTidyDisclosureBody;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get journalTidySend;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Tidied note'**
  String get journalTidyTitle;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Waiting for Claude…'**
  String get journalTidyWorking;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Your note'**
  String get journalTidyOriginal;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Tidied'**
  String get journalTidyResult;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Check it against your note. Nothing changes until you accept, and the entry still needs saving.'**
  String get journalTidyReview;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Use tidied text'**
  String get journalTidyAccept;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Keep my note'**
  String get journalTidyKeep;

  /// Journal AI tidy-up
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get journalTidyRetry;

  /// Warning on the AI tidy-up result.
  ///
  /// In en, this message translates to:
  /// **'These numbers are not in your note: {numbers}'**
  String journalTidyNewNumbers(String numbers);

  /// No description provided for @targetStoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get targetStoryHeading;

  /// No description provided for @targetPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Reference photo'**
  String get targetPhotoLabel;

  /// No description provided for @targetPhotoDeepSkyCaveat.
  ///
  /// In en, this message translates to:
  /// **'A camera took this with a long exposure; your eye at the eyepiece sees much less, mostly without colour.'**
  String get targetPhotoDeepSkyCaveat;

  /// No description provided for @targetPhotoSolarCaveat.
  ///
  /// In en, this message translates to:
  /// **'Taken by a camera on a spacecraft or telescope; at the eyepiece you see it much smaller, with far less detail.'**
  String get targetPhotoSolarCaveat;

  /// No description provided for @targetPhotoCredit.
  ///
  /// In en, this message translates to:
  /// **'Photo: {author} · {licence} (scaled down)'**
  String targetPhotoCredit(String author, String licence);

  /// No description provided for @photoCreditsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reference photo credits'**
  String get photoCreditsTitle;

  /// No description provided for @photoCreditsIntro.
  ///
  /// In en, this message translates to:
  /// **'Author, licence and source page of each photo. All photos were scaled down and re-encoded. Photos marked CC BY-SA, including these smaller copies, are shared alike: if you pass one on or adapt it, credit the author and use the same licence.'**
  String get photoCreditsIntro;

  /// No description provided for @creditTargetPhotos.
  ///
  /// In en, this message translates to:
  /// **'Reference photos of the Moon, planets and deep-sky objects. Each author and licence is listed under Reference photo credits; CC BY-SA photos are shared under the same licence.'**
  String get creditTargetPhotos;

  /// Tooltip of the observing date button.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get tonightPickDate;

  /// Button that limits the plan to part of the night.
  ///
  /// In en, this message translates to:
  /// **'Observing hours'**
  String get tonightRangeButton;

  /// The active custom time range.
  ///
  /// In en, this message translates to:
  /// **'Observing hours {range}'**
  String tonightRangeActive(String range);

  /// Clears the custom time range.
  ///
  /// In en, this message translates to:
  /// **'Use the whole night'**
  String get tonightRangeClear;

  /// Explains the time range.
  ///
  /// In en, this message translates to:
  /// **'Only this part of the night is scored and scheduled. It may cross midnight.'**
  String get rangeDialogHelp;

  /// Time range start field.
  ///
  /// In en, this message translates to:
  /// **'Start (HH:MM)'**
  String get rangeDialogStart;

  /// Time range end field.
  ///
  /// In en, this message translates to:
  /// **'End (HH:MM)'**
  String get rangeDialogEnd;

  /// Invalid time range.
  ///
  /// In en, this message translates to:
  /// **'Enter times such as 20:00. The end must be at least 30 minutes after the start, without passing noon.'**
  String get rangeDialogInvalid;

  /// Applies the time range.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get rangeDialogApply;

  /// Time range entirely in daylight.
  ///
  /// In en, this message translates to:
  /// **'The Sun is up during all of these hours, so no night targets are listed. Choose a later time, or use the Sun page for daytime observing.'**
  String get rangeStatusDaylight;

  /// Time range outside the darkest period.
  ///
  /// In en, this message translates to:
  /// **'The sky is not fully dark during these hours. Only the brighter targets are worth trying.'**
  String get rangeStatusTwilight;

  /// Time range removed by daylight saving.
  ///
  /// In en, this message translates to:
  /// **'The clocks change that night and these hours do not exist. The whole night is shown.'**
  String get rangeStatusSkipped;

  /// Control for how many targets are listed.
  ///
  /// In en, this message translates to:
  /// **'List length'**
  String get tonightListLimit;

  /// No list length limit.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tonightListLimitAll;

  /// Target count when the list is cut short.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} targets'**
  String tonightTargetCountLimited(int shown, int total);

  /// Marks a sky brightness the user entered.
  ///
  /// In en, this message translates to:
  /// **'set by you'**
  String get tonightSkyManual;

  /// Site editor section.
  ///
  /// In en, this message translates to:
  /// **'Light pollution'**
  String get siteSkyTitle;

  /// Explains the sky brightness setting.
  ///
  /// In en, this message translates to:
  /// **'Automatic uses the light-pollution map. Set your own if you know this sky better.'**
  String get siteSkyHelp;

  /// Use the atlas value.
  ///
  /// In en, this message translates to:
  /// **'Use automatic'**
  String get siteSkyAuto;

  /// Set a Bortle class.
  ///
  /// In en, this message translates to:
  /// **'Bortle class'**
  String get siteSkyBortle;

  /// Set a sky quality meter reading.
  ///
  /// In en, this message translates to:
  /// **'Meter reading'**
  String get siteSkySqm;

  /// Sky brightness field.
  ///
  /// In en, this message translates to:
  /// **'mag/arcsec² (larger is darker)'**
  String get siteSkySqmField;

  /// Invalid sky brightness.
  ///
  /// In en, this message translates to:
  /// **'Enter a number between 10 and 23, for example 21.3.'**
  String get siteSkySqmError;

  /// A named target cannot be opened without a site.
  ///
  /// In en, this message translates to:
  /// **'Set an observing location to open {target}.'**
  String nlpTargetNoSite(String target);

  /// A named target is not catalogued.
  ///
  /// In en, this message translates to:
  /// **'{target} is not in the list. Star Note lists deep-sky objects down to magnitude 12, bright stars, planets, and double and variable stars.'**
  String nlpTargetNotListed(String target);

  /// A named target never rises.
  ///
  /// In en, this message translates to:
  /// **'{target} is not in the list: it stays below the horizon here during the hours planned.'**
  String nlpTargetBelowHorizon(String target);

  /// Button that closes the setup wizard on first launch
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get wizardSkip;

  /// Slider name for how much chosen target types are favoured
  ///
  /// In en, this message translates to:
  /// **'Preferred types'**
  String get scoreWeightPreference;

  /// Help under the preference slider
  ///
  /// In en, this message translates to:
  /// **'Raises the chosen types when they can be seen. 0 turns this off.'**
  String get scoreWeightPreferenceHelp;

  /// Asked when leaving the site editor with unsaved input.
  ///
  /// In en, this message translates to:
  /// **'The location you filled in has not been saved.'**
  String get siteDiscardBody;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'Exposure starting points'**
  String get exposureHeading;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'Single exposure'**
  String get exposureSingle;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'Number of frames'**
  String get exposureFrames;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'Total time'**
  String get exposureTotal;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'Longest without tracking'**
  String get exposureUntracked;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String exposureSeconds(String seconds);

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String exposureCount(int count);

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'about {minutes} min'**
  String exposureMinutes(int minutes);

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'For {equipment} · Bortle {bortle} · {tracking}'**
  String exposureBasis(String equipment, int bortle, String tracking);

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'no tracking'**
  String get exposureTrackingNone;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'equatorial mount, unguided'**
  String get exposureTrackingEq;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'equatorial mount, guided'**
  String get exposureTrackingGuided;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'Longer and the stars become trails.'**
  String get exposureLimitTrails;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'Longer and tracking error may show without guiding.'**
  String get exposureLimitDrift;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'Longer mostly brightens the sky background.'**
  String get exposureLimitSky;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'Your narrowband filter darkens the sky, so frames can be longer.'**
  String get exposureLimitFilter;

  /// Exposure advice, when no tracking mount is set
  ///
  /// In en, this message translates to:
  /// **'If your telescope tracks by itself, as smart telescopes do, use its built-in exposure settings. If you have an equatorial mount, tick it under Equipment.'**
  String get exposureSmartNote;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'These are starting points, not exact values. Take a test frame, check the stars and the histogram, then adjust.'**
  String get exposureStartingNote;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'To get exposure suggestions, add a telescope or lens with its focal length and camera under Equipment.'**
  String get exposureAddCamera;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'Planets and the Moon are imaged as video clips with very short frames, not long exposures. See the guide below.'**
  String get exposureVideoNote;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'A single bright star clips quickly. Start well below the limit and shorten until it is not a flat white disc.'**
  String get exposureStarNote;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'Wide-field exposure starting points'**
  String get exposureMilkyWayHeading;

  /// Exposure advice
  ///
  /// In en, this message translates to:
  /// **'{focal} mm f/{ratio} (example lens)'**
  String exposureMilkyWayExample(String focal, String ratio);

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'Apparent diameter'**
  String get targetDetailApparentDiameter;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'Phase (lit)'**
  String get targetDetailPhaseLit;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'From the Moon'**
  String get targetDetailMoonSeparation;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get targetDetailColour;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'Colour index B−V'**
  String get targetDetailColourIndex;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'Colour contrast'**
  String get targetDetailColourContrast;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'blue'**
  String get starColourBlue;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'blue-white'**
  String get starColourBlueWhite;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'white'**
  String get starColourWhite;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'yellow-white'**
  String get starColourYellowWhite;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'yellow'**
  String get starColourYellow;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'orange'**
  String get starColourOrange;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'orange-red'**
  String get starColourRed;

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'{primary} and {companion}'**
  String starColourPair(String primary, String companion);

  /// Target detail
  ///
  /// In en, this message translates to:
  /// **'brighter star {colour}; no catalogue colour for the other'**
  String starColourPrimaryOnly(String colour);

  /// Screen-reader hint on a tappable term
  ///
  /// In en, this message translates to:
  /// **'Explain this term'**
  String get glossaryExplainHint;

  /// Planet occultation: eventsDetailPartial
  ///
  /// In en, this message translates to:
  /// **'Partial only'**
  String get eventsDetailPartial;

  /// Planet occultation: eventsDetailDisappears
  ///
  /// In en, this message translates to:
  /// **'Disappears'**
  String get eventsDetailDisappears;

  /// Planet occultation: eventsDetailReappears
  ///
  /// In en, this message translates to:
  /// **'Reappears'**
  String get eventsDetailReappears;

  /// Planet occultation: eventsDetailPlanetAltitude
  ///
  /// In en, this message translates to:
  /// **'Planet altitude (start / end)'**
  String get eventsDetailPlanetAltitude;

  /// Planet occultation: eventsDaytimeOccultationWarning
  ///
  /// In en, this message translates to:
  /// **'Part of this happens with the Sun up. Do not point binoculars or a telescope anywhere near the Sun; only look for the planet from deep shade with the Sun hidden behind a building, and leave it if you are not sure.'**
  String get eventsDaytimeOccultationWarning;

  /// Messier marathon observing order: marathonOrderTitle
  ///
  /// In en, this message translates to:
  /// **'Observing order'**
  String get marathonOrderTitle;

  /// Messier marathon observing order: marathonOrderPreviousDay
  ///
  /// In en, this message translates to:
  /// **'Previous night'**
  String get marathonOrderPreviousDay;

  /// Messier marathon observing order: marathonOrderNextDay
  ///
  /// In en, this message translates to:
  /// **'Next night'**
  String get marathonOrderNextDay;

  /// Messier marathon observing order: marathonOrderUseWindow
  ///
  /// In en, this message translates to:
  /// **'Plan for the marathon window ({date})'**
  String marathonOrderUseWindow(String date);

  /// Messier marathon observing order: marathonOrderDark
  ///
  /// In en, this message translates to:
  /// **'Dark sky {start} to {end}'**
  String marathonOrderDark(String start, String end);

  /// Messier marathon observing order: marathonOrderNoDark
  ///
  /// In en, this message translates to:
  /// **'The sky does not get properly dark on this night.'**
  String get marathonOrderNoDark;

  /// Messier marathon observing order: marathonOrderCounts
  ///
  /// In en, this message translates to:
  /// **'{visible} of {total} reachable · {logged} logged this night'**
  String marathonOrderCounts(int visible, int total, int logged);

  /// Messier marathon observing order: marathonOrderHow
  ///
  /// In en, this message translates to:
  /// **'Ordered by what drops out of sight first. Times are suggestions at 5° or more above your horizon; ticks come from your journal for this night.'**
  String get marathonOrderHow;

  /// Messier marathon observing order: marathonOrderWindow
  ///
  /// In en, this message translates to:
  /// **'{start}–{end}'**
  String marathonOrderWindow(String start, String end);

  /// Messier marathon observing order: marathonOrderTwilight
  ///
  /// In en, this message translates to:
  /// **'bright twilight only, very hard'**
  String get marathonOrderTwilight;

  /// Messier marathon observing order: marathonOrderShort
  ///
  /// In en, this message translates to:
  /// **'short window'**
  String get marathonOrderShort;

  /// Messier marathon observing order: marathonOrderLatitude
  ///
  /// In en, this message translates to:
  /// **'never high enough from this latitude'**
  String get marathonOrderLatitude;

  /// Messier marathon observing order: marathonOrderNotTonight
  ///
  /// In en, this message translates to:
  /// **'not up while it is dark on this date'**
  String get marathonOrderNotTonight;

  /// Messier marathon observing order: marathonOrderSeenBefore
  ///
  /// In en, this message translates to:
  /// **'logged before'**
  String get marathonOrderSeenBefore;

  /// Messier marathon observing order: marathonOrderLogged
  ///
  /// In en, this message translates to:
  /// **'Logged this night'**
  String get marathonOrderLogged;

  /// Messier marathon observing order: marathonOrderHidden
  ///
  /// In en, this message translates to:
  /// **'Not visible on this night'**
  String get marathonOrderHidden;

  /// Title of the day-ahead clear night reminder.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow night looks clear and moonless'**
  String get remindersClearTomorrowTitle;

  /// Day-ahead clear night reminder body.
  ///
  /// In en, this message translates to:
  /// **'Forecast: cloud {cloud}% · Moon {moon}% · ~{hours} h clear. This is more than a day ahead and clouds often turn out differently, so check again tomorrow.'**
  String remindersClearTomorrowSummary(String cloud, String moon, String hours);

  /// Display page: switch title
  ///
  /// In en, this message translates to:
  /// **'Keep screen on in red light'**
  String get displayKeepAwakeTitle;

  /// Display page: what the switch does, including battery use
  ///
  /// In en, this message translates to:
  /// **'While red light is on and Star Note is in front, the screen does not turn off by itself. This uses more battery, so lock the phone or leave red light when you are done.'**
  String get displayKeepAwakeNote;

  /// Screen reader label of the tick on a reached solar streak milestone
  ///
  /// In en, this message translates to:
  /// **'Reached'**
  String get journalStreakMilestoneReached;

  /// Display page: heading of the keyboard help
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get keyboardHelpHeading;

  /// Keys that move the focus
  ///
  /// In en, this message translates to:
  /// **'Tab, Shift+Tab'**
  String get keyboardHelpMoveKeys;

  /// What Tab does
  ///
  /// In en, this message translates to:
  /// **'Move to the next or previous control'**
  String get keyboardHelpMove;

  /// Keys that press the focused control
  ///
  /// In en, this message translates to:
  /// **'Enter, Space'**
  String get keyboardHelpActivateKeys;

  /// What Enter does
  ///
  /// In en, this message translates to:
  /// **'Press the outlined control'**
  String get keyboardHelpActivate;

  /// What Escape does
  ///
  /// In en, this message translates to:
  /// **'Close a window, or go back'**
  String get keyboardHelpBack;

  /// What Ctrl+R does
  ///
  /// In en, this message translates to:
  /// **'Red light on or off'**
  String get keyboardHelpRedLight;

  /// Limits of the shortcuts
  ///
  /// In en, this message translates to:
  /// **'Ctrl+1 to Ctrl+4 work on the main screen. The Ctrl shortcuts do nothing while you are typing in a text field.'**
  String get keyboardHelpNote;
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
