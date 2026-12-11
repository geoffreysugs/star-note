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
