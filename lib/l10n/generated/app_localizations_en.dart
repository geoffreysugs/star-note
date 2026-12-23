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
  String timelineSemanticsTitle(String start, String end) {
    return 'Night timeline, $start to $end';
  }

  @override
  String timelineTrackVisible(String name, String windows) {
    return '$name: visible $windows';
  }

  @override
  String timelineTrackScheduled(String name, String windows, String scheduled) {
    return '$name: visible $windows, scheduled $scheduled';
  }

  @override
  String timelineTrackNotVisible(String name) {
    return '$name: not visible in this window';
  }

  @override
  String sparklineSemanticsPeak(String altitude) {
    return 'Altitude curve, highest $altitude';
  }

  @override
  String sparklineSemanticsPeakAt(String altitude, String time) {
    return 'Altitude curve, highest $altitude at $time';
  }

  @override
  String get sparklineSemanticsBelowHorizon => 'Below the horizon all night';

  @override
  String locationsZoneReplacedFromCoordinates(String entries) {
    return 'The saved time zone is not in this version\'s time zone data, so it was updated from the coordinates ($entries). Open Edit to check it.';
  }

  @override
  String locationsZoneUpdatedEntry(String name, String zone) {
    return '$name → $zone';
  }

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

  @override
  String get homeNoEquipment => 'No equipment selected (naked eye)';

  @override
  String get homeChooseEquipment => 'Equipment';

  @override
  String get homeOpenWizard => 'Setup wizard';

  @override
  String get equipmentTitle => 'Equipment';

  @override
  String get equipmentAdd => 'Add';

  @override
  String get equipmentWizardAction => 'Setup wizard';

  @override
  String get equipmentEmpty =>
      'No equipment profiles saved yet. Scoring defaults to the unaided eye until you add a setup or pick one from the common list.';

  @override
  String get equipmentInUse => 'In use';

  @override
  String get equipmentEdit => 'Edit';

  @override
  String get equipmentSaveFailed =>
      'Could not save equipment changes. Try again.';

  @override
  String equipmentSetAside(String path) {
    return 'The saved equipment file could not be read. It was renamed to $path, and the list started empty.';
  }

  @override
  String get equipmentReadFailed =>
      'Could not open the saved equipment file (it may be in use by another program). The file was left untouched; changes made now will not be saved.';

  @override
  String get equipmentSessionOnly =>
      'This device did not provide a private storage folder. Equipment changes will be lost when the app closes.';

  @override
  String get equipmentNewTitle => 'Add equipment';

  @override
  String get equipmentEditTitle => 'Edit equipment';

  @override
  String get equipmentPresetsHeading => 'Common instruments';

  @override
  String get equipmentPresetFill => 'Fill from common list';

  @override
  String get equipmentPresetFilled =>
      'Specifications filled from preset. Adjust any field if your setup differs.';

  @override
  String get equipmentName => 'Name';

  @override
  String get equipmentNameHint => 'e.g. 8-inch Dobsonian, 10×50 binoculars';

  @override
  String get equipmentOpticsKind => 'Instrument type';

  @override
  String get opticsNakedEye => 'Naked eye';

  @override
  String get opticsBinoculars => 'Binoculars';

  @override
  String get opticsTelescope => 'Telescope';

  @override
  String get equipmentAperture => 'Aperture (mm)';

  @override
  String get equipmentMagnification => 'Magnification (×)';

  @override
  String get equipmentFocalLength => 'Focal length (mm, optional)';

  @override
  String get equipmentEyepieces => 'Eyepieces (mm, comma-separated, optional)';

  @override
  String get equipmentEyepiecesHint => 'e.g. 25, 10, 6';

  @override
  String get equipmentCameraHeading => 'Camera (optional)';

  @override
  String get equipmentSensorWidth => 'Sensor width (mm)';

  @override
  String get equipmentSensorHeight => 'Sensor height (mm)';

  @override
  String get equipmentPixelSize => 'Pixel size (µm)';

  @override
  String get equipmentMountHeading => 'Mount and guiding';

  @override
  String get equipmentEquatorialMount => 'Equatorial tracking mount';

  @override
  String get equipmentGuider => 'Autoguider';

  @override
  String get equipmentFiltersHeading => 'Filters';

  @override
  String get equipmentSolarFiltersSubheading => 'Solar filters';

  @override
  String get equipmentSolarFilterWarning =>
      'Only tick a solar filter if you have a certified, undamaged filter that covers the front of the objective (or is built into a dedicated solar telescope). Eyepiece \"sun filters\" are not safe and do not count. Without a proper filter, never point a telescope, binoculars or finder at the Sun.';

  @override
  String get equipmentNightFiltersSubheading => 'Night-sky filters';

  @override
  String get filterSolarWhiteLight => 'White-light solar film';

  @override
  String get filterSolarHAlpha => 'Solar H-alpha';

  @override
  String get filterSolarCaK => 'Solar Ca-K';

  @override
  String get filterLightPollution => 'Light pollution (CLS / broadband)';

  @override
  String get filterUhc => 'UHC';

  @override
  String get filterOiii => 'OIII';

  @override
  String get filterDualBand => 'Dual-band (Hα + OIII)';

  @override
  String get filterHAlpha => 'H-alpha (deep-sky)';

  @override
  String get filterSii => 'SII';

  @override
  String get equipmentSpectrographHeading => 'Spectroscopy';

  @override
  String get spectrographNone => 'None';

  @override
  String get spectrographGrating => 'Transmission grating (R ≈ 100)';

  @override
  String get spectrographHighRes => 'Slit spectrograph (R ≈ 1000+)';

  @override
  String get equipmentSummaryHeading => 'Optical summary';

  @override
  String get equipmentGainLabel => 'Mag gain';

  @override
  String get equipmentFocalRatioLabel => 'Focal ratio';

  @override
  String get equipmentPowersLabel => 'Eyepiece powers';

  @override
  String get equipmentCameraFovLabel => 'Camera FOV';

  @override
  String get equipmentSolarSafeTag => 'Solar filter';

  @override
  String get equipmentSave => 'Save';

  @override
  String get equipmentDelete => 'Delete this profile';

  @override
  String equipmentDeleteConfirm(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get equipmentDeleteBody => 'This cannot be undone.';

  @override
  String get equipmentDeleteAction => 'Delete';

  @override
  String get equipmentErrorName => 'Enter a name.';

  @override
  String equipmentErrorNameLong(int max) {
    return 'Name can be at most $max characters.';
  }

  @override
  String get equipmentErrorAperture =>
      'Aperture must be between 7 and 2000 mm.';

  @override
  String get equipmentErrorMagnification =>
      'Magnification must be between 1 and 200×.';

  @override
  String get equipmentErrorFocalLength =>
      'Focal length must be between 50 and 20000 mm.';

  @override
  String get equipmentErrorEyepieces =>
      'Enter eyepiece focal lengths in mm (1–100), separated by commas.';

  @override
  String get equipmentErrorCameraIncomplete =>
      'Fill all three camera fields, or leave them all blank.';

  @override
  String get equipmentErrorCameraSensor =>
      'Sensor width and height must be between 1 and 100 mm.';

  @override
  String get equipmentErrorCameraPixel =>
      'Pixel size must be between 0.5 and 50 µm.';

  @override
  String get presetNakedEye => 'Naked eye';

  @override
  String get presetBino7x50 => '7×50 binoculars';

  @override
  String get presetBino10x50 => '10×50 binoculars';

  @override
  String get presetRefractor70 => '70mm f/10 refractor';

  @override
  String get presetRefractor80Ed => '80mm f/6 ED refractor';

  @override
  String get presetRefractor102Ed => '102mm f/7 ED refractor';

  @override
  String get presetNewtonian130 => '130mm f/5 Newtonian';

  @override
  String get presetDobsonian150 => '150mm f/8 Dobsonian (6\")';

  @override
  String get presetDobsonian200 => '200mm f/6 Dobsonian (8\")';

  @override
  String get presetSct203 => '203mm f/10 SCT (8\")';

  @override
  String get presetDobsonian254 => '254mm f/4.7 Dobsonian (10\")';

  @override
  String get presetSmart50 => '50mm f/5 smart telescope';

  @override
  String get experienceHeading => 'Experience level';

  @override
  String get experienceBeginner => 'Beginner';

  @override
  String get experienceBeginnerDesc =>
      'Plain-language directions, difficulty ratings, and essential times. You can switch to advanced mode anytime.';

  @override
  String get experienceAdvanced => 'Advanced';

  @override
  String get experienceAdvancedDesc =>
      'Full coordinates, airmass, surface brightness, limiting magnitude margins, and scoring parameters.';

  @override
  String get wizardTitle => 'Setup wizard';

  @override
  String wizardStepCounter(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get wizardStepLocation => 'Location';

  @override
  String get wizardStepLocationIntro =>
      'Choose where you observe from so rise, set, twilight, and light-pollution figures match your sky.';

  @override
  String get wizardLocationCurrent => 'Current observing site';

  @override
  String get wizardLocationAdd => 'Add a location';

  @override
  String get wizardLocationManage => 'Choose or edit locations';

  @override
  String get wizardStepEquipment => 'Equipment';

  @override
  String get wizardStepEquipmentIntro =>
      'Pick a common instrument to start, or add your own. This filters out targets too faint for your aperture.';

  @override
  String get wizardEquipmentCustom => 'Add custom equipment';

  @override
  String get wizardStepExperience => 'Experience';

  @override
  String get wizardStepExperienceIntro =>
      'Choose how much detail you want on the observing list. Both modes use the same calculations and can be switched anytime.';

  @override
  String get wizardBack => 'Back';

  @override
  String get wizardNext => 'Next';

  @override
  String get wizardFinish => 'Finish';

  @override
  String get tonightPrevNight => 'Previous night';

  @override
  String get tonightNextNight => 'Next night';

  @override
  String get tonightJumpTonight => 'Tonight';

  @override
  String get tonightCalculating => 'Calculating tonight’s sky…';

  @override
  String get tonightLoadFailed =>
      'Could not build the observing list. Check your location and try again.';

  @override
  String get tonightRetry => 'Retry';

  @override
  String get tonightSetupPromptTitle => 'Set your observing site to begin';

  @override
  String get tonightSetupPromptBody =>
      'Choose a location and instrument so Star Note can calculate twilight, sky darkness, and what you can actually see tonight.';

  @override
  String get tonightDefaultEquipment => 'Naked eye (default)';

  @override
  String get tonightSummaryHeading => 'Tonight’s sky';

  @override
  String get tonightSuitabilityExcellent => 'Excellent night';

  @override
  String get tonightSuitabilityGood => 'Good conditions';

  @override
  String get tonightSuitabilityFair => 'Fair conditions';

  @override
  String get tonightSuitabilityPoor => 'Challenging sky';

  @override
  String get tonightSuitabilityDaylight => 'No astronomical night';

  @override
  String get tonightDarkWindow => 'Darkness';

  @override
  String get tonightDarkWindowNone => 'Sun stays up';

  @override
  String get tonightMoonLabel => 'Moon';

  @override
  String tonightMoonWaxing(int pct) {
    return '$pct% waxing';
  }

  @override
  String tonightMoonWaning(int pct) {
    return '$pct% waning';
  }

  @override
  String get tonightMoonBelowDark => 'Below horizon during dark hours';

  @override
  String get tonightSkyLabel => 'Sky';

  @override
  String tonightSkyBortle(int bortle) {
    return 'Bortle $bortle';
  }

  @override
  String get tonightTopPicks => 'Top picks';

  @override
  String get tonightTopPicksNone =>
      'No targets clear the visibility threshold with the current setup.';

  @override
  String tonightTopPickSemantics(
    String designation,
    String name,
    String time,
    String score,
  ) {
    return '$designation $name, best at $time, score $score';
  }

  @override
  String get tonightCategoryAll => 'All';

  @override
  String get tonightCategoryPlanet => 'Solar System';

  @override
  String get tonightCategoryMinorBody => 'Comets & Asteroids';

  @override
  String get tonightNearSunWarning =>
      'Near the Sun: aim only while the Sun is below the horizon, stop before sunrise, never sweep across the Sun';

  @override
  String get tonightCategoryGalaxy => 'Galaxies';

  @override
  String get tonightCategoryNebula => 'Nebulae';

  @override
  String get tonightCategoryCluster => 'Clusters';

  @override
  String get tonightCategoryStar => 'Stars';

  @override
  String get tonightFilterVisibleOnly => 'Visible only';

  @override
  String get tonightFilterShowAll => 'Include faint';

  @override
  String get tonightFilterHideLogged => 'Hide logged';

  @override
  String tonightHiddenCount(int count) {
    return '$count logged hidden';
  }

  @override
  String tonightAllLoggedHidden(int count) {
    return 'Everything in this list is already in your journal ($count hidden).';
  }

  @override
  String get tonightShowLogged => 'Show logged targets';

  @override
  String get tonightTopPicksAllLogged =>
      'No top picks left after hiding logged targets.';

  @override
  String get scoreWeightsButton => 'Score weights';

  @override
  String get scoreWeightsCustomButton => 'Score weights: custom';

  @override
  String get scoreWeightsTitle => 'Score weights';

  @override
  String get scoreWeightsIntro =>
      '1 is the normal score, 0 ignores that part, 2 counts it twice. A target the model says you cannot see is never scored higher than normal. Beginner mode always uses the normal score.';

  @override
  String get scoreWeightsCustomNotice => 'Scores are using your weights.';

  @override
  String get scoreWeightAltitude => 'Altitude and air mass';

  @override
  String get scoreWeightAltitudeHelp => 'Penalty for targets low in the sky.';

  @override
  String get scoreWeightSky => 'Sky brightness';

  @override
  String get scoreWeightSkyHelp => 'Light pollution, moonlight and twilight.';

  @override
  String get scoreWeightEquipment => 'Equipment capability';

  @override
  String get scoreWeightEquipmentHelp =>
      'How easily your instrument shows the target under a dark sky.';

  @override
  String get scoreWeightWeather => 'Weather';

  @override
  String get scoreWeightWeatherHelp =>
      'Cloud, transparency and seeing. Full overcast still scores 0.';

  @override
  String get scoreWeightDifficulty => 'Prefer easy targets';

  @override
  String get scoreWeightDifficultyHelp =>
      'Lowers targets that are only just visible. 0 is off.';

  @override
  String get scoreWeightsReset => 'Reset to defaults';

  @override
  String get tonightSortLabel => 'Sort';

  @override
  String get tonightSortSchedule => 'Observing order';

  @override
  String get tonightSortScore => 'Observability';

  @override
  String get tonightSortAltitude => 'Highest altitude';

  @override
  String get tonightSortMagnitude => 'Brightest';

  @override
  String get tonightSortBestTime => 'Best time';

  @override
  String tonightTargetCount(int count) {
    return '$count targets';
  }

  @override
  String get tonightEmptyFilter =>
      'No targets match this filter. Try another category or include faint targets.';

  @override
  String tonightScheduledSlot(String window) {
    return 'Scheduled $window';
  }

  @override
  String tonightBestAt(String time) {
    return 'Best $time';
  }

  @override
  String tonightVisibleWindow(String window) {
    return 'Visible $window';
  }

  @override
  String get tonightVisibleWindowSeparator => ', ';

  @override
  String tonightVisibleWindowMore(String windows, int count) {
    return '$windows (+$count)';
  }

  @override
  String tonightBeginnerDirection(String direction, int fists) {
    return 'Look $direction, about $fists fists high';
  }

  @override
  String tonightBeginnerHorizon(String direction) {
    return 'Low toward $direction, near the horizon';
  }

  @override
  String tonightBeginnerOverhead(String direction) {
    return 'Nearly overhead ($direction)';
  }

  @override
  String get tonightDifficultyEasy => 'Easy';

  @override
  String get tonightDifficultyModerate => 'Moderate';

  @override
  String get tonightDifficultyHard => 'Challenging';

  @override
  String get tonightDifficultyFaint => 'Hard to see';

  @override
  String get tonightLimitingAltitude => 'Low altitude';

  @override
  String get tonightLimitingTwilight => 'Bright twilight';

  @override
  String get tonightLimitingMoonlight => 'Moonlight';

  @override
  String get tonightLimitingSky => 'Light pollution';

  @override
  String get tonightLimitingAperture => 'Needs larger aperture';

  @override
  String get compassN => 'north';

  @override
  String get compassNE => 'northeast';

  @override
  String get compassE => 'east';

  @override
  String get compassSE => 'southeast';

  @override
  String get compassS => 'south';

  @override
  String get compassSW => 'southwest';

  @override
  String get compassW => 'west';

  @override
  String get compassNW => 'northwest';

  @override
  String get tonightAdvScore => 'Score';

  @override
  String get tonightAdvMag => 'Mag';

  @override
  String get tonightAdvSb => 'SB';

  @override
  String get tonightAdvAltAz => 'Alt / Az';

  @override
  String get tonightAdvAirmass => 'Airmass';

  @override
  String get tonightAdvMargin => 'Margin';

  @override
  String get tonightAdvSky => 'Sky';

  @override
  String get tonightAdvRaDec => 'RA / Dec';

  @override
  String get targetTypeGalaxy => 'Galaxy';

  @override
  String get targetTypeGalaxyPair => 'Galaxy pair';

  @override
  String get targetTypeGalaxyGroup => 'Galaxy group';

  @override
  String get targetTypeOpenCluster => 'Open cluster';

  @override
  String get targetTypeGlobularCluster => 'Globular cluster';

  @override
  String get targetTypePlanetaryNebula => 'Planetary nebula';

  @override
  String get targetTypeEmissionNebula => 'Emission nebula';

  @override
  String get targetTypeReflectionNebula => 'Reflection nebula';

  @override
  String get targetTypeSupernovaRemnant => 'Supernova remnant';

  @override
  String get targetTypeDarkNebula => 'Dark nebula';

  @override
  String get targetTypeClusterNebula => 'Cluster with nebulosity';

  @override
  String get targetTypeNebula => 'Nebula';

  @override
  String get targetTypeAsterism => 'Asterism';

  @override
  String get targetTypeStar => 'Bright star';

  @override
  String get targetTypePlanet => 'Planet';

  @override
  String get targetTypeMoon => 'Moon';

  @override
  String get targetDetailNoteHeading => 'Observing note';

  @override
  String get targetDetailTimelineHeading => 'Tonight’s visibility & altitude';

  @override
  String get targetDetailRise => 'Rises';

  @override
  String get targetDetailTransit => 'Culminates';

  @override
  String get targetDetailTransitOutside => 'Not tonight';

  @override
  String get targetDetailSet => 'Sets';

  @override
  String get targetDetailAlwaysUp => 'Above horizon all night';

  @override
  String get targetDetailVisibleWindows => 'Visible windows';

  @override
  String get targetDetailVisibleNone => 'Below threshold tonight';

  @override
  String get targetDetailScheduled => 'Scheduled slot';

  @override
  String targetDetailScheduledDetail(String window, int minutes) {
    return '$window · $minutes min';
  }

  @override
  String get targetDetailConditionsHeading => 'Observing details';

  @override
  String get targetDetailCatalogueHeading => 'Catalogue & sky data';

  @override
  String get targetDetailDirection => 'Direction';

  @override
  String get targetDetailPeakAlt => 'Peak altitude';

  @override
  String get targetDetailDarkPeakAlt => 'Highest after dark';

  @override
  String get targetDetailMagnitude => 'Visual magnitude';

  @override
  String get targetDetailSurfaceBrightness => 'Surface brightness';

  @override
  String get targetDetailAngularSize => 'Angular size';

  @override
  String get targetDetailSpectralType => 'Spectral type';

  @override
  String get targetDetailConstellation => 'Constellation';

  @override
  String get targetDetailEquipment => 'Active setup';

  @override
  String get targetDetailSiteSky => 'Site & sky';

  @override
  String get targetDetailMoon => 'Moon tonight';

  @override
  String get targetDetailLimiting => 'Main constraint';

  @override
  String get targetDetailLimitingNone => 'Clear of major limits';

  @override
  String get targetDetailHourlyHeading => 'Nightly ephemeris';

  @override
  String get targetDetailColTime => 'Time';

  @override
  String get targetDetailColAlt => 'Alt';

  @override
  String get targetDetailColAz => 'Az';

  @override
  String get targetDetailColAirmass => 'Airmass';

  @override
  String get targetDetailColScore => 'Score';

  @override
  String targetDetailPeakFists(String deg, int fists) {
    return '$deg (about $fists fists)';
  }

  @override
  String targetDetailSizeMoonCompare(String size, String ratio) {
    return '$size (about $ratio× full Moon)';
  }

  @override
  String targetNoteScheduled(String window, String peakAlt, String peakTime) {
    return 'Scheduled for $window; reaches $peakAlt around $peakTime, when the airmass is lowest.';
  }

  @override
  String targetNoteScheduledDark(
    String window,
    String peakAlt,
    String peakTime,
  ) {
    return 'Scheduled for $window; highest after dark at $peakTime ($peakAlt).';
  }

  @override
  String targetNoteBestTime(String bestTime, String peakAlt, String peakTime) {
    return 'Best around $bestTime, peaking at $peakAlt near $peakTime.';
  }

  @override
  String targetNoteBestTimeDark(
    String bestTime,
    String peakAlt,
    String peakTime,
  ) {
    return 'Best around $bestTime; highest after dark at $peakTime ($peakAlt).';
  }

  @override
  String targetNoteFaint(String peakAlt, String peakTime) {
    return 'Peaks at $peakAlt near $peakTime, but remains below the visibility threshold for the current setup.';
  }

  @override
  String targetNoteFaintDark(String peakAlt, String peakTime) {
    return 'Highest after dark $peakAlt at $peakTime, but remains below the visibility threshold for the current setup.';
  }

  @override
  String get targetExpectPlanet =>
      'Bright enough to hold steady magnification; let the optics reach ambient temperature for sharper detail.';

  @override
  String get targetExpectMoon =>
      'High-contrast surface detail along the terminator; lower magnification frames the full disc cleanly.';

  @override
  String get targetExpectStar =>
      'Clean point source; notice its colour tint and check focus against nearby field stars.';

  @override
  String get targetExpectDsoEasy =>
      'Stands out clearly with the current setup; direct vision shows the core and main structure.';

  @override
  String get targetExpectDsoModerate =>
      'Shows as a soft glow against the sky background; allow 15–20 minutes of dark adaptation and try averted vision.';

  @override
  String get targetExpectDsoHard =>
      'Near the detection limit; wait for peak altitude, shield stray light, and use averted vision.';

  @override
  String get targetExpectBelowLimit =>
      'Likely unresolved with the current instrument and sky; a darker site or larger aperture is needed.';

  @override
  String get targetLimitExplainAltitude =>
      'Stays low in the sky, so thick atmosphere dims and blurs the view.';

  @override
  String get targetLimitExplainTwilight =>
      'Highest while twilight still brightens the sky background.';

  @override
  String get targetLimitExplainMoonlight =>
      'Scattered moonlight raises sky brightness and lowers contrast.';

  @override
  String get targetLimitExplainSky =>
      'Local light pollution washes out faint outer structure.';

  @override
  String get targetLimitExplainAperture =>
      'Fainter than the comfortable reach of the active aperture.';

  @override
  String targetCardSummary(String type, String peakAlt, String peakTime) {
    return '$type · Peaks $peakAlt at $peakTime';
  }

  @override
  String targetCardSummaryDark(String type, String peakAlt, String peakTime) {
    return '$type · Highest after dark $peakAlt at $peakTime';
  }

  @override
  String targetCardSummarySize(
    String type,
    String size,
    String peakAlt,
    String peakTime,
  ) {
    return '$type · $size · Peaks $peakAlt at $peakTime';
  }

  @override
  String targetCardSummarySizeDark(
    String type,
    String size,
    String peakAlt,
    String peakTime,
  ) {
    return '$type · $size · Highest after dark $peakAlt at $peakTime';
  }

  @override
  String get targetCardOpenTooltip => 'View target details';

  @override
  String get displayTitle => 'Display';

  @override
  String get displayRedLightToggleOn => 'Switch to red-light mode';

  @override
  String get displayRedLightToggleOff => 'Exit red-light mode';

  @override
  String get displayAppearanceHeading => 'Appearance';

  @override
  String get displayAppearanceNight => 'Night';

  @override
  String get displayAppearanceNightDesc =>
      'Warm paper text on near-black ink to reduce glare.';

  @override
  String get displayAppearanceDay => 'Paper';

  @override
  String get displayAppearanceDayDesc =>
      'Paper background for planning at a desk in daylight.';

  @override
  String get displayAppearanceRed => 'Red light';

  @override
  String get displayAppearanceRedDesc =>
      'Pure red on black with zero green or blue output to preserve dark adaptation.';

  @override
  String get displayRedBrightnessHeading => 'Red-light brightness';

  @override
  String displayRedBrightnessValue(int percent) {
    return '$percent%';
  }

  @override
  String get displayRedBrightnessDarkSite => 'Dark site';

  @override
  String get displayRedBrightnessMedium => 'Medium';

  @override
  String get displayRedBrightnessFull => 'Full';

  @override
  String get displayRedLightNote =>
      'Every pixel is restricted to the red channel; maps and images are filtered to monochrome red. Lower this slider or your screen brightness if the display still feels bright at the eyepiece.';

  @override
  String get displayLanguageHeading => 'Language';

  @override
  String get displayLanguageSystem => 'Same as this device';

  @override
  String get displayLanguageSystemDesc =>
      'Chinese if the device is set to Chinese, otherwise English.';

  @override
  String get displayLanguageOwnName => 'English';

  @override
  String get displayTextSizeHeading => 'Text size';

  @override
  String get displayTextSizeStandard => 'Standard';

  @override
  String get displayTextSizeStandardDesc =>
      'Default notebook density (100%). Follows system text size.';

  @override
  String get displayTextSizeLarge => 'Large';

  @override
  String get displayTextSizeLargeDesc =>
      'Observing mode (125%) for easier reading in the dark.';

  @override
  String get displayTextSizeExtraLarge => 'Extra large';

  @override
  String get displayTextSizeExtraLargeDesc =>
      'High legibility at the eyepiece (145%).';

  @override
  String get displayPreviewHeading => 'Preview';

  @override
  String get displayPreviewName => 'Orion Nebula';

  @override
  String get displayPreviewFigures => '22:40 · 61° · mag 4.0';

  @override
  String get displayPreviewNote =>
      'Best near 22:40 at 61° altitude. Look for the Trapezium at the core.';

  @override
  String get displayReadFailed =>
      'Saved display settings could not be read. Changes made now will not be saved, so the existing file is not overwritten.';

  @override
  String get displaySaveFailed => 'Could not save display settings. Try again.';

  @override
  String get displaySessionOnly =>
      'This device did not provide a storage folder, so display changes will reset when you close the app.';

  @override
  String get gpsUseCurrent => 'Use current location';

  @override
  String get gpsLocating => 'Locating…';

  @override
  String get gpsRationaleTitle => 'Location permission';

  @override
  String get gpsRationaleBody =>
      'Star Note reads your coordinates and elevation once when you tap this button so sky altitudes and twilight times match where you stand. Your location stays on this device, is never uploaded, and is never read in the background.';

  @override
  String get gpsRationaleContinue => 'Continue';

  @override
  String get gpsPermissionDenied =>
      'Location permission was not granted. You can try again, or enter coordinates by hand, search by place name, or pick on the map.';

  @override
  String get gpsPermissionPermanentlyDenied =>
      'Location permission is turned off in Android settings. Open app settings to allow it, or enter coordinates by hand, search by place name, or pick on the map.';

  @override
  String get gpsOpenAppSettings => 'Open app settings';

  @override
  String get gpsServiceDisabled =>
      'Location services are turned off on this device. Turn them on in settings to read GPS, or enter coordinates another way.';

  @override
  String get gpsOpenLocationSettings => 'Open location settings';

  @override
  String get gpsTimeout =>
      'Could not get a GPS fix in time. Move to an open sky and try again, or use place search or the map.';

  @override
  String get gpsUnavailable =>
      'Could not read the current location on this device. Enter coordinates by hand, search by place name, or pick on the map.';

  @override
  String get gpsFilled =>
      'Coordinates and elevation filled from GPS. Check them and name this site.';

  @override
  String get gpsFilledNoElevation =>
      'Coordinates filled from GPS. Elevation was not reported; enter it if known.';

  @override
  String get gpsFilledApproximate =>
      'Approximate coordinates and elevation filled. You can refine the position on the map.';

  @override
  String get gpsFilledApproximateNoElevation =>
      'Approximate coordinates filled. Elevation was not reported; you can refine the position on the map.';

  @override
  String get solarNavLabel => 'Solar';

  @override
  String get solarPageTitle => 'Solar observing';

  @override
  String get solarSafetyNoticeHeading => 'Solar observing safety notice';

  @override
  String get solarSafetyNoticeLead =>
      'Looking at the Sun through a telescope, binoculars, finderscope, or camera lens without a certified front-mounted solar filter causes immediate, permanent eye injury. The retina has no pain receptors, so damage is not felt when it happens.';

  @override
  String get solarSafetyRule1 =>
      'Mount a certified solar filter on the front (objective) end of every optical tube before pointing at the Sun. Visual observing requires ND 5.0 white-light film or glass, or a complete solar H-alpha system.';

  @override
  String get solarSafetyRule2 =>
      'Never use eyepiece-mounted \"SUN\" filters, sunglasses, smoked glass, exposed film, CDs, or uncertified DIY filters. Concentrated sunlight can shatter an eyepiece filter in seconds.';

  @override
  String get solarSafetyRule3 =>
      'Inspect the filter indoors or away from the Sun before every session for pinholes, scratches, cracks, or loose mounting. Discard and replace any damaged filter.';

  @override
  String get solarSafetyRule4 =>
      'Remove or cap finderscopes, guide scopes, and unused optical openings. Align on the Sun using the tube\'s shadow rather than looking along the tube.';

  @override
  String get solarSafetyRule5 =>
      'Never leave a solar telescope unattended, especially when children or bystanders are nearby. Nighttime deep-sky H-alpha filters are not solar filters; Ca-K (393.4 nm) is intended for camera imaging rather than visual viewing.';

  @override
  String get solarSafetyCheckboxLabel =>
      'I have read and understood these solar observing safety requirements.';

  @override
  String get solarSafetyConfirmButton => 'Confirm and continue';

  @override
  String get solarSafetyOpenGuide => 'Read Solar Safety Guide';

  @override
  String get solarSafetyGuideTitle => 'Solar safety guide';

  @override
  String get solarSafetyGuideLoadError =>
      'Could not load the offline solar safety guide.';

  @override
  String get solarSafetySaveError =>
      'Could not save your confirmation on this device. Your confirmation applies for this session.';

  @override
  String get solarDaytimeHeading => 'Daytime solar window';

  @override
  String get solarDaylightNormal => 'Good solar altitude';

  @override
  String get solarDaylightLowSun => 'Low Sun all day';

  @override
  String get solarDaylightPolarDay => 'Polar day';

  @override
  String get solarDaylightPolarNight => 'Polar night';

  @override
  String get solarMetricSunrise => 'Sunrise';

  @override
  String get solarMetricNoon => 'Solar noon';

  @override
  String get solarMetricSunset => 'Sunset';

  @override
  String get solarMetricOptimal => 'Above 20° window';

  @override
  String solarMetricPeakAlt(String alt) {
    return 'Peak $alt';
  }

  @override
  String get solarMetricNoneToday => 'None today';

  @override
  String solarOptimalSummary(String duration) {
    return 'Sun stays at or above 20° for $duration, reducing atmospheric dispersion and improving daytime seeing.';
  }

  @override
  String solarLowSunSummary(String alt) {
    return 'Peak altitude reaches $alt, below the 20° seeing threshold. Expect stronger atmospheric shimmer.';
  }

  @override
  String get solarPolarNightSummary =>
      'The Sun remains below the horizon for this entire local day.';

  @override
  String get solarChartThresholdLabel => '20° optimal';

  @override
  String get solarFilterGateHeading => 'Solar filter & observing targets';

  @override
  String get solarBlockedNoEquipmentTitle => 'No equipment profile configured';

  @override
  String get solarBlockedNoFilterTitle =>
      'No certified solar filter configured';

  @override
  String get solarBlockedBody =>
      'Telescope solar recommendations are hidden until your active equipment profile lists a certified solar filter (white-light ND 5.0, solar H-alpha, or solar Ca-K). Without one, observe indirectly by pinhole projection or view live observatory imagery below.';

  @override
  String get solarNightHAlphaWarning =>
      'Your profile includes a nighttime deep-sky H-alpha filter. That filter is NOT a solar filter and transmits dangerous heat and light; never point it at the Sun.';

  @override
  String get solarOpenEquipment => 'Configure equipment';

  @override
  String get solarActiveFiltersLabel => 'Certified solar filters';

  @override
  String get solarImagingOnlyBadge => 'Camera imaging only';

  @override
  String get solarImagingOnlyNote =>
      'Ca-K (393.4 nm) sits near ultraviolet where the eye has little sensitivity. Use with a camera only, not visual eyepieces.';

  @override
  String get solarFeatureSunspots => 'Sunspots';

  @override
  String get solarFeatureSunspotsNote =>
      'Dark umbrae and fibrous penumbrae in active regions on the photosphere.';

  @override
  String get solarFeatureFaculae => 'Faculae';

  @override
  String get solarFeatureFaculaeNote =>
      'Bright magnetic patches easiest to trace near the darkened solar limb.';

  @override
  String get solarFeatureGranulation => 'Granulation';

  @override
  String get solarFeatureGranulationNote =>
      'Fine convection cells across the disc; needs steady morning seeing and medium power.';

  @override
  String get solarFeatureLimbDarkening => 'Limb darkening';

  @override
  String get solarFeatureLimbDarkeningNote =>
      'Gradual drop in photospheric brightness toward the edge of the disc.';

  @override
  String get solarFeatureProminences => 'Prominences';

  @override
  String get solarFeatureProminencesNote =>
      'Plasma loops and pillars projecting beyond the limb in 656.3 nm H-alpha.';

  @override
  String get solarFeatureFilaments => 'Filaments';

  @override
  String get solarFeatureFilamentsNote =>
      'Dark ribbon-like prominences seen in absorption against the chromosphere.';

  @override
  String get solarFeaturePlages => 'Plages';

  @override
  String get solarFeaturePlagesNote =>
      'Bright chromospheric regions surrounding active sunspot groups.';

  @override
  String get solarFeatureSpicules => 'Spicules';

  @override
  String get solarFeatureSpiculesNote =>
      'Fine vertical jets along the limb, visible at higher magnification in steady seeing.';

  @override
  String get solarFeatureFlares => 'Solar flares';

  @override
  String get solarFeatureFlaresNote =>
      'Sudden localized brightenings inside magnetically complex active regions.';

  @override
  String get solarFeatureChromosphericNetwork => 'Chromospheric network';

  @override
  String get solarFeatureChromosphericNetworkNote =>
      'Cellular magnetic web across the lower chromosphere at 393.4 nm; capture with a monochrome camera.';

  @override
  String get solarFeatureCalciumPlages => 'Calcium plages';

  @override
  String get solarFeatureCalciumPlagesNote =>
      'High-contrast bright fields around active regions; capture with a camera.';

  @override
  String get solarFeatureActiveRegionBrightening => 'Active region brightening';

  @override
  String get solarFeatureActiveRegionBrighteningNote =>
      'Compact Ca-K brightenings tracing emerging flux; capture with a camera.';

  @override
  String get solarActivityHeading => 'Real-time solar activity';

  @override
  String get solarRefreshAction => 'Refresh';

  @override
  String solarSourceLive(String time) {
    return 'Live · $time';
  }

  @override
  String solarSourceCached(String time) {
    return 'Cached · $time';
  }

  @override
  String solarSourceStaleCache(String time) {
    return 'Offline · cached $time';
  }

  @override
  String get solarSourceUnavailable => 'Offline · no cached data';

  @override
  String get solarActivityPartialNotice =>
      'One NOAA SWPC feed did not respond; showing available data from the remaining feed.';

  @override
  String get solarActivityOfflineBody =>
      'Cannot reach NOAA SWPC right now and no local snapshot is cached. Connect to refresh sunspot counts, active regions, and GOES X-ray flare status.';

  @override
  String get solarMetricSunspotNumber => 'Sunspot number';

  @override
  String get solarMetricTotalSpots => 'Total spots';

  @override
  String get solarMetricActiveRegions => 'Active regions';

  @override
  String get solarMetricLatestFlare => 'Latest GOES flare';

  @override
  String get solarNoRecentFlare => 'None reported';

  @override
  String get solarRegionsTableHeading => 'NOAA active regions';

  @override
  String get solarRegionsEmpty =>
      'No numbered active regions reported on the solar disc.';

  @override
  String get solarColRegion => 'AR';

  @override
  String get solarColLocation => 'Pos';

  @override
  String get solarColArea => 'Area';

  @override
  String get solarColSpots => 'Spots';

  @override
  String get solarColMagClass => 'Mag';

  @override
  String get solarColFlareProb => 'C / M / X';

  @override
  String get solarImageryHeading => 'SDO & GONG reference imagery';

  @override
  String get solarImageryChannelWhiteLight => 'White-light';

  @override
  String get solarImageryChannelHAlpha => 'GONG Hα';

  @override
  String get solarImageryChannelAia304 => 'AIA 304 Å';

  @override
  String get solarImageryChannelAia1600 => 'AIA 1600 Å';

  @override
  String get solarImageryChannelAia171 => 'AIA 171 Å';

  @override
  String get solarImageryChannelMagnetogram => 'Magnetogram';

  @override
  String get solarImageryOfflineBody =>
      'Reference image unavailable offline. Tap Refresh when connected to download and cache it.';

  @override
  String solarImageryAttribution(String observatory) {
    return 'Source: $observatory';
  }

  @override
  String get solarEventsHeading => 'Upcoming solar events';

  @override
  String get solarEventsLocalEclipses => 'Visible from this site';

  @override
  String get solarEventsGlobalEclipses => 'Global solar eclipses';

  @override
  String get solarEventsTransits => 'Planetary transits';

  @override
  String get solarEventsNoLocal =>
      'No solar eclipse visible from this site within the next 10 years.';

  @override
  String get solarEventsSafetyNote =>
      'Use a certified solar filter for the whole of every partial or annular eclipse and every planetary transit. During a total eclipse, remove the filter only during totality (second to third contact). The partial phases before and after still need the filter, so put it back on before the Sun\'s edge reappears.';

  @override
  String get solarEclipsePartial => 'Partial eclipse';

  @override
  String get solarEclipseAnnular => 'Annular eclipse';

  @override
  String get solarEclipseTotal => 'Total eclipse';

  @override
  String solarEclipseObscuration(String percent, String alt) {
    return '$percent% covered · peak $alt';
  }

  @override
  String solarTransitTitle(String planet) {
    return 'Transit of $planet';
  }

  @override
  String solarTransitDetail(String time, String duration, String sep) {
    return 'Peak $time · $duration · min sep $sep';
  }

  @override
  String get solarNoSitePrompt =>
      'Select or add an observing site to calculate daytime solar altitude and local eclipses.';

  @override
  String get solarDateToday => 'Today';

  @override
  String get solarDatePrev => 'Previous day';

  @override
  String get solarDateNext => 'Next day';

  @override
  String solarDurationHm(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String solarDurationH(int hours) {
    return '${hours}h';
  }

  @override
  String solarDurationM(int minutes) {
    return '${minutes}m';
  }

  @override
  String get spectrumNavLabel => 'Spectrum';

  @override
  String get spectrumPageTitle => 'Spectroscopy';

  @override
  String get spectrumCalculating => 'Calculating tonight’s spectroscopy list…';

  @override
  String get spectrumCalculatingNight =>
      'Calculating the spectroscopy list for this night…';

  @override
  String get spectrumLoadFailed =>
      'Could not build the spectroscopy list. Check your location and try again.';

  @override
  String get spectrumNoSitePrompt =>
      'Choose or add an observing site to plan tonight’s spectral targets and A0V calibration stars.';

  @override
  String get spectrumPolarDayNotice =>
      'The Sun stays above the horizon all day on this date (midnight sun), so there is no dark window for stellar spectroscopy.';

  @override
  String get spectrumDefaultGratingTitle =>
      'Estimated with an entry-level transmission grating (R ≈ 100)';

  @override
  String get spectrumDefaultGratingBody =>
      'Your active equipment profile has no spectrograph set. Limiting magnitudes and extended-nebula filters are estimated for a Star Analyser-class grating; add your spectrograph in Equipment for accurate reach.';

  @override
  String get spectrumDefaultGratingAndApertureBody =>
      'No telescope or spectrograph is set on your active profile. Reach is estimated for an 80 mm scope with an entry-level transmission grating (R ≈ 100). Configure your gear in Equipment to refine this list.';

  @override
  String get spectrumOpenEquipment => 'Equipment settings';

  @override
  String get spectrumSummaryHeading => 'Spectroscopic reach';

  @override
  String get spectrumSummaryBeginnerNote =>
      'Dispersion spreads starlight across many pixels, so spectroscopic reach is several magnitudes brighter than visual or imaging limits.';

  @override
  String get spectrumMetricSetup => 'Setup';

  @override
  String spectrumSetupValue(int aperture, String r) {
    return '$aperture mm · R ≈ $r';
  }

  @override
  String get spectrumMetricContinuumLimit => 'Continuum limit';

  @override
  String get spectrumMetricEmissionLimit => 'Emission limit';

  @override
  String get spectrumMetricTourCoverage => 'OBAFGKM';

  @override
  String spectrumTourCoverageValue(int count) {
    return '$count / 7';
  }

  @override
  String spectrumFilteredOutNote(int count) {
    return '$count catalogue targets hidden (below 15°, too faint, or too extended for a slitless grating).';
  }

  @override
  String get spectrumFilterAll => 'All';

  @override
  String get spectrumFilterTour => 'OBAFGKM';

  @override
  String get spectrumFilterSpecial => 'Special stars';

  @override
  String get spectrumCategoryPlanet => 'Planet';

  @override
  String get spectrumCategoryMoonlight => 'Moonlight';

  @override
  String get spectrumFilterPlanets => 'Planets & Moon';

  @override
  String get spectrumSectionPlanetsTitle => 'Planets and moonlight';

  @override
  String get spectrumSectionPlanetsSubtitle =>
      'Reflected sunlight. The Sun itself is not listed: never point a grating or spectrograph at it without a proper solar filter.';

  @override
  String get spectrumNoteGasGiant =>
      'Sunlight reflected by the cloud tops. Compare it with a solar-type spectrum and look for methane near 619 and 727 nm. 727 nm is at the red edge of this chart; an even stronger band at 890 nm lies beyond it.';

  @override
  String get spectrumNoteIceGiant =>
      'Deep methane bands cut into the reflected sunlight, mostly in the red, which is why this planet looks blue-green. The disk is faint, so expose longer.';

  @override
  String get spectrumNoteMoonlight =>
      'Moonlight is reflected sunlight, so you see the Sun\'s absorption lines: Ca II, the G band, Mg b and Na D. A safe way to record the solar spectrum at night.';

  @override
  String spectrumSkippedLow(String name) {
    return '$name: not high enough while the Sun is down tonight.';
  }

  @override
  String spectrumSkippedFaint(String name) {
    return '$name: too faint for this setup.';
  }

  @override
  String spectrumSkippedLarge(String name) {
    return '$name: too wide for a slitless grating; a slit spectrograph is needed.';
  }

  @override
  String get spectrumFilterEmission => 'Emission nebulae';

  @override
  String get spectrumSectionTourTitle => 'OBAFGKM spectral-type tour';

  @override
  String get spectrumSectionTourSubtitle =>
      'One bright, high-altitude star for each temperature class from hot O to cool M.';

  @override
  String spectrumMissingClasses(String classes) {
    return 'No feasible representative tonight (below 15° or beyond your setup\'s reach): $classes';
  }

  @override
  String get spectrumSectionSpecialTitle => 'Special spectral stars';

  @override
  String get spectrumSectionSpecialSubtitle =>
      'Emission disks, carbon Swan bands, Wolf-Rayet winds, and deep TiO bands.';

  @override
  String get spectrumSectionEmissionTitle => 'Emission-line targets';

  @override
  String get spectrumSectionEmissionSubtitle =>
      'Gaseous nebulae shining in discrete [O III] and hydrogen Balmer lines.';

  @override
  String get spectrumSectionEmpty =>
      'No targets in this group meet altitude and equipment limits tonight.';

  @override
  String get spectrumEmissionSlitlessNote =>
      'Extended nebulae larger than 2′ overlap in slitless gratings; switch to a slit spectrograph (R ≈ 1000+) to include diffuse H II regions.';

  @override
  String get spectrumCategoryTour => 'OBAFGKM tour';

  @override
  String get spectrumCategoryBeStar => 'Be star';

  @override
  String get spectrumCategoryCarbonStar => 'Carbon star';

  @override
  String get spectrumCategoryWolfRayet => 'Wolf-Rayet';

  @override
  String get spectrumCategoryMType => 'M-type star';

  @override
  String get spectrumCategoryPlanetaryNebula => 'Planetary nebula';

  @override
  String get spectrumCategoryHiiRegion => 'H II region';

  @override
  String spectrumBestWindowLabel(String time, String alt) {
    return 'Best $time · $alt';
  }

  @override
  String spectrumStandardShort(String name, String deltaAlt, String sep) {
    return 'A0V std: $name · Δalt $deltaAlt · sep $sep';
  }

  @override
  String spectrumStandardBeginnerShort(String name, String deltaAlt) {
    return 'Calibration star (A0V): $name (similar height, $deltaAlt apart)';
  }

  @override
  String get spectrumStandardNone => 'No A0V standard above 15° at this time';

  @override
  String get spectrumDetailChartHeading => 'Reference spectrum (380–720 nm)';

  @override
  String get spectrumChartLegendAbsorption => 'Absorption';

  @override
  String get spectrumChartLegendEmission => 'Emission';

  @override
  String get spectrumChartLegendBand => 'Molecular band';

  @override
  String get spectrumChartLegendPCygni => 'P Cygni';

  @override
  String spectrumChartSemantics(int count) {
    return 'Reference spectrum chart from 380 to 720 nanometres with $count marked features.';
  }

  @override
  String get spectrumDetailStandardHeading => 'A0V calibration standard';

  @override
  String get spectrumDetailStandardBeginnerTip =>
      'Record this A0V star at nearly the same altitude right before or after the target to measure instrument response and cancel atmospheric reddening.';

  @override
  String get spectrumDetailLinesHeading => 'Key spectral features';

  @override
  String get spectrumColWavelength => 'λ (nm)';

  @override
  String get spectrumColFeature => 'Feature';

  @override
  String get spectrumColType => 'Type';

  @override
  String get spectrumColResolution => 'Res.';

  @override
  String get spectrumResGrating => 'R ≈ 100';

  @override
  String get spectrumResHigh => 'R ≈ 1000+';

  @override
  String get spectrumDetailWindowHeading => 'Observing window';

  @override
  String get spectrumDetailBestTime => 'Best time';

  @override
  String get spectrumDetailPeakAlt => 'Peak altitude';

  @override
  String get spectrumDetailAirmass => 'Airmass';

  @override
  String get spectrumDetailLimit => 'Equipment limit';

  @override
  String get spectrumDetailMargin => 'Magnitude margin';

  @override
  String get spectrumDetailObservableSpans => 'Observable window';

  @override
  String get spectrumDetailAltDiff => 'Altitude diff';

  @override
  String get spectrumDetailAirmassDiff => 'Airmass diff';

  @override
  String get spectrumDetailSeparation => 'Sky separation';

  @override
  String get spectrumNoteClassO =>
      'Very hot blue star. Continuum slopes steeply toward the violet; look for neutral and ionized helium (He I, He II) alongside weak Balmer lines.';

  @override
  String get spectrumNoteClassB =>
      'Hot blue-white star showing both hydrogen Balmer lines and He I absorption at 447 and 588 nm.';

  @override
  String get spectrumNoteClassA =>
      'Hydrogen Balmer absorption lines (Hα through Hδ) reach maximum strength here, making A stars ideal for focusing a grating and wavelength calibration.';

  @override
  String get spectrumNoteClassF =>
      'Balmer lines begin to weaken while ionized calcium (Ca II H & K) and the CH G-band strengthen in the violet.';

  @override
  String get spectrumNoteClassG =>
      'Solar-type spectrum. Ca II H & K, the 430 nm G-band, Mg b triplet, and Na D doublet stand out clearly.';

  @override
  String get spectrumNoteClassK =>
      'Cooler orange star with strong neutral metal lines (Ca I 423 nm, Mg b, Na D) and a redward-rising continuum.';

  @override
  String get spectrumNoteClassM =>
      'Cool red giant or supergiant carved by broad TiO molecular absorption bands, giving the spectrum a stepped profile.';

  @override
  String get spectrumNoteBeStar =>
      'Rapidly rotating B star surrounded by a gaseous disk. Watch for Hα (656.3 nm) standing above the continuum in emission.';

  @override
  String get spectrumNotePCygni =>
      'Luminous blue variable with a dense outflowing wind. Hα and Hβ show classic P Cygni profiles: blue-shifted absorption beside red-shifted emission.';

  @override
  String get spectrumNoteCarbonStar =>
      'Cool carbon-rich giant. Deep C₂ Swan bands at 474, 517, and 564 nm cut sharp troughs into the red-heavy continuum.';

  @override
  String get spectrumNoteWolfRayet =>
      'Evolved massive star with a fast stellar wind, producing unusually broad emission blends of helium, carbon (WC), or nitrogen (WN).';

  @override
  String get spectrumNotePlanetaryNebula =>
      'Compact ionized gas shell. Almost all light is concentrated in sharp [O III] 500.7/495.9 nm and Balmer emission lines over a faint continuum.';

  @override
  String get spectrumNoteHiiRegion =>
      'Extended star-forming nebula dominated by Hα, [O III], and Hβ emission. Use a slit spectrograph to isolate clean 1-D emission lines.';

  @override
  String get updateSectionHeading => 'About & updates';

  @override
  String get updateCurrentVersionLabel => 'Installed version';

  @override
  String get updateStatusUnconfigured =>
      'No version check URL is set, so updates are not checked.';

  @override
  String get updateStatusIdle => 'Not checked yet.';

  @override
  String get updateStatusChecking => 'Checking for updates…';

  @override
  String get updateStatusUpToDate => 'You are on the latest version.';

  @override
  String updateStatusAvailable(String version) {
    return 'Version $version is available.';
  }

  @override
  String get updateStatusOffline =>
      'Could not reach the update server. You can keep observing offline and try again later.';

  @override
  String updateLastChecked(String timestamp) {
    return 'Last checked: $timestamp';
  }

  @override
  String get updateCheckNow => 'Check for updates';

  @override
  String get updateViewDetails => 'Release details';

  @override
  String get updateAutoCheckTitle => 'Check automatically on startup';

  @override
  String get updateAutoCheckDesc =>
      'When a URL is set, checks for a new version at most once every 24 hours. The server sees your IP address and app version; no location or other personal data is sent.';

  @override
  String get updateUrlLabel => 'Update check URL';

  @override
  String get updateUrlNotSet => 'Not configured';

  @override
  String get updateUrlEdit => 'Configure';

  @override
  String get updateUrlDialogTitle => 'Update check URL';

  @override
  String get updateUrlDialogHint => 'https://example.org/star-note/latest.json';

  @override
  String get updateUrlDialogHelper =>
      'Accepts an HTTPS Star Note manifest JSON or GitHub latest-release API URL. Leave blank to disable checks. Star Note never downloads or runs installers automatically.';

  @override
  String get updateUrlInvalid =>
      'Enter a valid https:// URL without spaces or embedded credentials, or leave blank to clear.';

  @override
  String get updateUrlClear => 'Clear';

  @override
  String updateBannerTitle(String current, String latest) {
    return 'Update available: v$current → v$latest';
  }

  @override
  String get updateBannerDismiss => 'Skip this version';

  @override
  String updateDialogTitle(String version) {
    return 'Star Note v$version';
  }

  @override
  String updateDialogVersionCompare(String current, String latest) {
    return 'Installed v$current · Latest v$latest';
  }

  @override
  String get updateDialogNotesHeading => 'Release notes';

  @override
  String get updateDialogNoNotes =>
      'No release notes were included with this version.';

  @override
  String get updateDialogSafetyNote =>
      'Star Note only links to the external download page and never downloads or executes files automatically.';

  @override
  String get updateOpenDownload => 'Open download page';

  @override
  String get updateCopyLink => 'Copy link';

  @override
  String get updateLinkCopied => 'Download link copied to clipboard.';

  @override
  String get updateOpenLinkFailed =>
      'Could not open the browser automatically. Copy the link below to open it manually.';

  @override
  String get updateSettingsReadFailed =>
      'Saved update settings could not be read and were set aside. Using defaults.';

  @override
  String get updateSettingsSaveFailed =>
      'Could not save update settings to disk.';

  @override
  String get tonightLimitingResolution => 'Too close to split';

  @override
  String get targetLimitExplainResolution =>
      'The two stars are too close to separate with this instrument. Higher magnification, more aperture or steadier air would help.';

  @override
  String get tonightLimitingWeather => 'Weather';

  @override
  String get targetLimitExplainWeather =>
      'Clouds, atmospheric haze, or unsteady seeing reduce visibility under the current forecast.';

  @override
  String get weatherSummaryLabel => 'Weather';

  @override
  String get weatherVerdictGo => 'Worth heading out';

  @override
  String get weatherVerdictMarginal => 'Marginal sky';

  @override
  String get weatherVerdictStayHome => 'Better to stay in';

  @override
  String get weatherLevelExcellent => 'Excellent';

  @override
  String get weatherLevelGood => 'Good';

  @override
  String get weatherLevelAverage => 'Fair';

  @override
  String get weatherLevelPoor => 'Poor';

  @override
  String get weatherLevelBad => 'Very poor';

  @override
  String get weatherCloudLabel => 'Cloud';

  @override
  String weatherCloudDetail(int total, int low, int mid, int high) {
    return '$total% (L/M/H $low/$mid/$high%)';
  }

  @override
  String get weatherTransparencyLabel => 'Transparency';

  @override
  String get weatherSeeingLabel => 'Seeing';

  @override
  String get weatherHumidityLabel => 'RH';

  @override
  String get weatherDewPointLabel => 'Dew pt';

  @override
  String weatherDewPointRisk(String dewPointC) {
    return '$dewPointC°C (dew risk)';
  }

  @override
  String get weatherWindLabel => 'Wind';

  @override
  String weatherWindSpeed(int kmh) {
    return '$kmh km/h';
  }

  @override
  String get weatherRefresh => 'Refresh';

  @override
  String get weatherLoading => 'Fetching Open-Meteo forecast…';

  @override
  String get weatherUpdating => 'Updating…';

  @override
  String get weatherOutOfRange =>
      'Selected date is outside the 7-day forecast range.';

  @override
  String get weatherUnavailable =>
      'Weather unavailable (offline; scores reflect sky and moon only).';

  @override
  String weatherStatusUpdated(String time) {
    return 'Updated $time';
  }

  @override
  String weatherStatusCached(String time) {
    return 'Cached $time';
  }

  @override
  String weatherStatusStale(String time) {
    return 'Offline · cached $time';
  }

  @override
  String get weatherStatusOffline => 'Offline';

  @override
  String get weatherSettingsHeading => 'Weather forecast';

  @override
  String get weatherSettingsToggleTitle => 'Fetch weather forecasts';

  @override
  String get weatherPrivacyNote =>
      'When enabled, the app sends your site coordinates rounded to ~1 km to Open-Meteo (api.open-meteo.com) to fetch forecasts; Open-Meteo also sees your IP address. Site names and other data are never sent.';

  @override
  String get weatherDisabled => 'Weather forecast is off.';

  @override
  String get weatherAttribution => 'Weather data by Open-Meteo.com';

  @override
  String get weatherAttributionLicense =>
      'Weather data by Open-Meteo.com (CC BY 4.0).';

  @override
  String get weatherPrivacyLink => 'Privacy';

  @override
  String get exportButton => 'Export';

  @override
  String get exportDialogTitle => 'Export observing list';

  @override
  String get exportFormatHeading => 'Format';

  @override
  String get exportFormatCsvTitle => 'CSV spreadsheet (.csv)';

  @override
  String get exportFormatCsvDesc =>
      'UTF-8 with BOM for Excel, Sheets, or further filtering.';

  @override
  String get exportFormatPdfTitle => 'Printable sheet (.pdf)';

  @override
  String get exportFormatPdfDesc =>
      'A4 observatory logbook layout with schedule, coordinates, and check boxes.';

  @override
  String get exportFormatStellariumTitle => 'Stellarium list (.sol)';

  @override
  String get exportFormatStellariumDesc =>
      'Single observing list JSON for Stellarium 0.21.2 or newer.';

  @override
  String get exportFormatSkySafariTitle => 'SkySafari list (.skylist)';

  @override
  String get exportFormatSkySafariDesc =>
      'Version 3.0 plain-text observing list with catalog IDs and notes.';

  @override
  String get exportFormatNinaJsonTitle => 'N.I.N.A. sequence (.json)';

  @override
  String get exportFormatNinaJsonDesc =>
      'Open it in N.I.N.A. with Load sequence in the Advanced Sequencer. Includes J2000 coordinates.';

  @override
  String get exportScopeHeading => 'Targets to include';

  @override
  String exportScopeScheduled(int count) {
    return 'Scheduled order ($count)';
  }

  @override
  String exportScopeCurrent(int count) {
    return 'Current list ($count)';
  }

  @override
  String exportScopeAllVisible(int count) {
    return 'All visible ($count)';
  }

  @override
  String get exportFolderLabel => 'Destination folder';

  @override
  String get exportFileNameLabel => 'File name';

  @override
  String get exportAction => 'Export file';

  @override
  String get exportChooseLocationAction => 'Choose save location…';

  @override
  String get exportCancelled => 'Export cancelled.';

  @override
  String get exportWorking => 'Exporting…';

  @override
  String get exportClose => 'Close';

  @override
  String get exportCopyPath => 'Copy path';

  @override
  String get exportPathCopied => 'File path copied to clipboard.';

  @override
  String exportSavedSummary(int count, String size) {
    return 'Saved $count targets ($size) to:';
  }

  @override
  String get exportErrorEmptyFolder => 'Enter a destination folder path.';

  @override
  String get exportErrorInvalidFileName => 'Enter a valid file name.';

  @override
  String exportErrorWriteFailed(String reason) {
    return 'Could not write the file: $reason';
  }

  @override
  String get exportErrorFileInUse =>
      'The file is open in another program. Close it and try again.';

  @override
  String get exportErrorAccessDenied =>
      'Permission denied for this folder. Choose another folder.';

  @override
  String get exportErrorPickerUnavailable =>
      'No file picker is available on this device.';

  @override
  String get exportErrorWriteFailedGeneric =>
      'Could not write the file. Try another location.';

  @override
  String get exportSheetTitle => 'Observing Sheet';

  @override
  String get exportScheduleHeading => 'Scheduled Observing Order';

  @override
  String get exportListHeading => 'Observing List';

  @override
  String get exportMetaSite => 'Site';

  @override
  String get exportMetaDate => 'Date';

  @override
  String get exportMetaSky => 'Sky & Conditions';

  @override
  String get exportMetaMoon => 'Moon';

  @override
  String get exportMetaEquipment => 'Equipment';

  @override
  String get exportMetaScope => 'List';

  @override
  String exportMoonRise(String time) {
    return 'Rise $time';
  }

  @override
  String exportMoonSet(String time) {
    return 'Set $time';
  }

  @override
  String exportMoonMaxAlt(int deg) {
    return 'Max alt $deg°';
  }

  @override
  String get exportTwilightSunset => 'Sunset';

  @override
  String get exportTwilightCivilDusk => 'Civil dusk';

  @override
  String get exportTwilightNauticalDusk => 'Naut. dusk';

  @override
  String get exportTwilightAstroDusk => 'Astro dusk';

  @override
  String get exportTwilightAstroDawn => 'Astro dawn';

  @override
  String get exportTwilightNauticalDawn => 'Naut. dawn';

  @override
  String get exportTwilightCivilDawn => 'Civil dawn';

  @override
  String get exportTwilightSunrise => 'Sunrise';

  @override
  String get exportColOrder => 'Order';

  @override
  String get exportColDesignation => 'Designation';

  @override
  String get exportColSecondaryDesignation => 'Secondary ID';

  @override
  String get exportColName => 'Name';

  @override
  String get exportColType => 'Type';

  @override
  String get exportColConstellation => 'Constellation';

  @override
  String get exportColMagnitude => 'Magnitude';

  @override
  String get exportColSurfaceBrightness => 'Surface Brightness';

  @override
  String get exportColAngularSize => 'Angular Size';

  @override
  String get exportColRaJ2000 => 'RA (J2000)';

  @override
  String get exportColDecJ2000 => 'Dec (J2000)';

  @override
  String get exportColRaDeg => 'RA (deg)';

  @override
  String get exportColDecDeg => 'Dec (deg)';

  @override
  String get exportColScheduledWindow => 'Scheduled Window';

  @override
  String get exportColBestTime => 'Best Time';

  @override
  String get exportColAltitudeDeg => 'Altitude (deg)';

  @override
  String get exportColAzimuthDeg => 'Azimuth (deg)';

  @override
  String get exportColDirection => 'Direction';

  @override
  String get exportColPeakAltitudeDeg => 'Peak Alt (deg)';

  @override
  String get exportColPeakTime => 'Peak Time';

  @override
  String get exportColAirmass => 'Airmass';

  @override
  String get exportColScore => 'Score';

  @override
  String get exportColVisibleWindows => 'Visible Windows';

  @override
  String get exportColLimitingFactor => 'Limiting Factor';

  @override
  String get exportColNotes => 'Notes';

  @override
  String get exportPdfColTime => 'Time';

  @override
  String get exportPdfColTarget => 'Target';

  @override
  String get exportPdfColAltAz => 'Alt / Dir';

  @override
  String get exportPdfColLog => 'Log';

  @override
  String get exportPdfColWindow => 'Best / Window';

  @override
  String get exportPdfColAltAir => 'Alt / Air';

  @override
  String get exportPdfEmptyList => 'No targets match this export selection.';

  @override
  String exportPdfPageOf(int page, int total) {
    return 'Page $page / $total';
  }

  @override
  String get tutorialsNavLabel => 'Tutorials';

  @override
  String get glossaryTitle => 'Glossary';

  @override
  String get glossaryEntrySummary =>
      'Plain explanations of common observing words.';

  @override
  String get glossarySearchHint => 'Search terms (English or Chinese)';

  @override
  String get glossaryEmpty => 'No matching terms.';

  @override
  String get glossaryRelated => 'Related';

  @override
  String get glossaryClose => 'Close';

  @override
  String get glossaryLoadFailed => 'Could not load the glossary.';

  @override
  String get tutorialsPageTitle => 'Tutorial centre';

  @override
  String get tutorialsSearchHint => 'Search tutorials, software, or topics';

  @override
  String get tutorialsFilterAllCategories => 'All topics';

  @override
  String get tutorialsFilterAllSoftware => 'All software';

  @override
  String get tutorialsFilterAllLevels => 'All levels';

  @override
  String get tutorialsLevelBeginner => 'Beginner';

  @override
  String get tutorialsLevelAdvanced => 'Advanced';

  @override
  String get tutorialsClearFilters => 'Clear filters';

  @override
  String tutorialsCount(int count) {
    return '$count guides';
  }

  @override
  String get tutorialsEmptyMatch =>
      'No tutorials match the current search or filters.';

  @override
  String get tutorialsLoadFailed =>
      'Could not load the offline tutorial catalogue.';

  @override
  String get tutorialsDocLoadFailed =>
      'Could not load this offline tutorial document.';

  @override
  String get tutorialsQuickAccessHeading => 'Field shortcuts';

  @override
  String get tutorialsCatalogueHeading => 'All guides';

  @override
  String tutorialsEstimatedMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String tutorialsUpdatedDate(String date) {
    return 'Checked $date';
  }

  @override
  String get tutorialsSoftwareHeading => 'Checked software versions';

  @override
  String get tutorialsPrerequisitesHeading => 'Read first';

  @override
  String get tutorialsOfficialLinksHeading => 'Official links';

  @override
  String get tutorialsOfficialLinksNote =>
      'External links open in your browser. Software is not bundled with Star Note.';

  @override
  String get tutorialsCopyLink => 'Copy URL';

  @override
  String get tutorialsLinkCopied => 'Link copied to clipboard.';

  @override
  String get tutorialsOpenLinkFailed =>
      'Could not open the browser automatically. Copy the link to open it manually.';

  @override
  String get tutorialsSolarWarningTitle => 'Solar safety required';

  @override
  String get tutorialsSolarWarningBody =>
      'Read the solar observing safety guide before pointing any telescope, lens, or camera toward the Sun.';

  @override
  String get tutorialsOpenSolarSafety => 'Open safety guide';

  @override
  String get tutorialsSolarTag => 'Solar safety';

  @override
  String get tutorialsScreenshotPending => 'Screenshot pending';

  @override
  String get tutorialsViewStructured => 'Structured view';

  @override
  String get tutorialsViewFullText => 'Full article';

  @override
  String get tutorialsWorkflowStepsHeading => 'Step-by-step workflow';

  @override
  String tutorialsWorkflowStepLabel(int index) {
    return 'Step $index';
  }

  @override
  String get tutorialsWorkflowChecklistHeading => 'Tonight’s checklist';

  @override
  String tutorialsWorkflowChecklistProgress(int done, int total) {
    return '$done / $total checked';
  }

  @override
  String get tutorialsWorkflowRelatedGuides => 'Related guides';

  @override
  String get tutorialsTroubleshootSearchHint =>
      'Filter by symptom, cause, or fix';

  @override
  String get tutorialsTroubleshootAllStages => 'All stages';

  @override
  String get tutorialsTroubleshootCause => 'Cause';

  @override
  String get tutorialsTroubleshootFix => 'Fix';

  @override
  String get tutorialsTroubleshootSeeAlso => 'Details';

  @override
  String get tutorialsTroubleshootNoMatch =>
      'No matching symptoms found. Try a broader term or switch to All stages.';

  @override
  String get tutorialsCategorySafety => 'Safety';

  @override
  String get tutorialsCategoryCapture => 'Capture';

  @override
  String get tutorialsCategoryGuiding => 'Guiding';

  @override
  String get tutorialsCategoryAutomation => 'Automation';

  @override
  String get tutorialsCategoryPlateSolving => 'Plate solving';

  @override
  String get tutorialsCategoryPlanetaryProcessing => 'Planetary & lunar';

  @override
  String get tutorialsCategoryDeepSkyProcessing => 'Deep-sky processing';

  @override
  String get tutorialsCategorySpectroscopy => 'Spectroscopy';

  @override
  String get tutorialsCategoryWorkflow => 'Workflow';

  @override
  String get tutorialsCategoryTroubleshooting => 'Troubleshooting';

  @override
  String get targetDetailHowToImageHeading => 'How to photograph this';

  @override
  String get targetDetailHowToImageM42 =>
      'Follow the complete M42 night workflow: polar alignment, guiding, dual-exposure sequence, and Siril stacking.';

  @override
  String get targetDetailHowToImageDeepSky =>
      'Long-exposure deep-sky workflow: polar align, guide with PHD2, frame and sequence in N.I.N.A., then stack in Siril. Set exposure and framing for this target\'s brightness and size.';

  @override
  String get targetDetailHowToImageSolar =>
      'Fit a certified full-aperture solar filter on the front of the telescope and cap the finder before anything else, then record in SharpCap, stack, and sharpen in ImPPG.';

  @override
  String get targetDetailHowToImagePlanetary =>
      'Lucky imaging workflow: record high-frame-rate SER video in SharpCap, then stack and sharpen in AutoStakkert.';

  @override
  String get targetDetailHowToImageStar =>
      'Capture stellar spectra or short exposures in SharpCap and reduce wavelength-calibrated profiles in BASS Project.';

  @override
  String get targetDetailOpenWorkflow => 'Open workflow';

  @override
  String targetDetailOpenTutorialNamed(String title) {
    return 'Open: $title';
  }

  @override
  String get targetDetailOpenTutorials => 'Tutorial centre';

  @override
  String get tonightNavLabel => 'Night';

  @override
  String get navToolsHeading => 'Setup & tools';

  @override
  String get journalTitle => 'Observing journal';

  @override
  String get journalViewList => 'List';

  @override
  String get journalViewCalendar => 'Calendar';

  @override
  String get journalSearchHint => 'Search target, site, equipment or notes';

  @override
  String journalSummary(int entries, int targets) {
    return '$entries entries · $targets targets';
  }

  @override
  String get journalEmptyTitle => 'Nothing logged yet';

  @override
  String get journalEmptyBody =>
      'In the Night list, tap Log beside a target. The time, site, equipment, Moon and sky brightness are written down for you; add notes and photos afterwards.';

  @override
  String get journalNoMatches => 'No entries match this search.';

  @override
  String get journalLoadFailed =>
      'The journal could not be read. Nothing has been changed; restart the app to try again.';

  @override
  String get journalSessionOnly =>
      'No app folder is available, so entries are kept only until the app closes.';

  @override
  String journalNightCount(int count) {
    return '$count entries';
  }

  @override
  String get journalNoNotes => 'No notes';

  @override
  String journalPhotoCount(int count) {
    return '$count photos';
  }

  @override
  String get journalCalendarPrev => 'Previous month';

  @override
  String get journalCalendarNext => 'Next month';

  @override
  String get journalCalendarNoEntries => 'No entries on this night.';

  @override
  String journalCalendarDaySemantics(String date, int count) {
    return '$date, $count entries';
  }

  @override
  String get journalLogAction => 'Log';

  @override
  String get journalLoggedAction => 'Logged';

  @override
  String get journalLogTooltip => 'Add to the observing journal';

  @override
  String get journalLoggedTooltip => 'Logged this night; open the entry';

  @override
  String journalLoggedSnack(String target, String time) {
    return 'Logged $target at $time';
  }

  @override
  String get journalSnackEdit => 'Edit';

  @override
  String get journalLogFailed => 'Could not save to the journal.';

  @override
  String get journalEditorTitle => 'Journal entry';

  @override
  String get journalFieldTime => 'Observed at';

  @override
  String get journalChangeTime => 'Change time';

  @override
  String get journalFieldSite => 'Site';

  @override
  String get journalFieldEquipment => 'Equipment';

  @override
  String get journalEquipmentNakedEye => 'Naked eye';

  @override
  String journalEquipmentAperture(String aperture) {
    return '$aperture mm aperture';
  }

  @override
  String get journalFieldMoon => 'Moon';

  @override
  String get journalMoonBelow => 'below the horizon';

  @override
  String get journalFieldSky => 'Sky brightness';

  @override
  String journalSkyValue(String value) {
    return '$value mag/arcsec²';
  }

  @override
  String get journalFieldWeather => 'Weather';

  @override
  String journalWeatherCloud(int pct) {
    return 'cloud $pct%';
  }

  @override
  String journalWeatherHumidity(int pct) {
    return 'humidity $pct%';
  }

  @override
  String get journalWeatherNone => 'No forecast was available';

  @override
  String get journalSnapshotHeading => 'Recorded conditions';

  @override
  String get journalSeeingLabel => 'Seeing';

  @override
  String get journalTransparencyLabel => 'Transparency';

  @override
  String get journalSeeingHint =>
      'How steady were the stars? 1 is boiling, 5 is rock steady.';

  @override
  String get journalTransparencyHint =>
      'How clear was the sky? 1 is hazy, 5 is crystal clear.';

  @override
  String get journalRating1 => 'Poor';

  @override
  String get journalRating2 => 'Below average';

  @override
  String get journalRating3 => 'Average';

  @override
  String get journalRating4 => 'Good';

  @override
  String get journalRating5 => 'Excellent';

  @override
  String get journalRatingNone => 'Not rated';

  @override
  String get journalRatingClear => 'Clear';

  @override
  String journalRatingSemantics(String label, int rating) {
    return '$label $rating of 5';
  }

  @override
  String get journalSkyFieldLabel => 'Sky brightness (mag/arcsec²)';

  @override
  String get journalSkyFieldHelp =>
      'Enter an SQM reading if you have one; prefilled with the model estimate, or left empty while the sky is still bright.';

  @override
  String get journalSkyFieldError =>
      'Enter a value from 10 to 25, or leave it empty.';

  @override
  String get journalNotesLabel => 'Notes';

  @override
  String get journalNotesHint =>
      'What did you see? Eyepiece, details, anything worth remembering.';

  @override
  String get journalPhotosHeading => 'Photos';

  @override
  String get journalPhotosLocalNote =>
      'Photos stay on this device and are not uploaded.';

  @override
  String get journalAddPhoto => 'Add photo';

  @override
  String get journalRemovePhoto => 'Remove photo';

  @override
  String get journalPhotoMissing => 'Photo file not found';

  @override
  String get journalPhotoUnavailable =>
      'Photos cannot be attached on this device.';

  @override
  String get journalPhotoUnsupported =>
      'Choose a JPG, PNG, WebP, GIF or BMP image.';

  @override
  String get journalPhotoTooLarge => 'That image is larger than 40 MB.';

  @override
  String get journalPhotoReadFailed => 'The image could not be read.';

  @override
  String get journalPhotoWriteFailed =>
      'The image could not be copied into the app folder.';

  @override
  String get journalPickerTitle => 'Choose a photo for the journal';

  @override
  String get journalSave => 'Save';

  @override
  String get journalDelete => 'Delete entry';

  @override
  String get journalDeleteConfirmTitle => 'Delete this entry?';

  @override
  String get journalDeleteConfirmBody =>
      'The entry and its photos in the app folder will be removed.';

  @override
  String get journalDeleteConfirm => 'Delete';

  @override
  String get journalCancel => 'Cancel';

  @override
  String get journalSaveFailed =>
      'Could not save. Your changes are still here; try again.';

  @override
  String get journalEntryMissing => 'This entry no longer exists.';

  @override
  String get journalDiscardTitle => 'Discard changes?';

  @override
  String get journalDiscardBody =>
      'Notes, ratings, photos and sketches added here will not be kept.';

  @override
  String get journalDiscard => 'Discard';

  @override
  String get journalKeepEditing => 'Keep editing';

  @override
  String get journalAchievementsTitle => 'Achievements & stats';

  @override
  String get journalAchievementsButton => 'Achievements';

  @override
  String get journalAchievementsHeading => 'Collections';

  @override
  String get journalAchievementsMessier => 'Messier';

  @override
  String get journalAchievementsCaldwell => 'Caldwell';

  @override
  String get journalAchievementsHerschel400 => 'Herschel 400';

  @override
  String get journalAchievementsSpectral => 'Spectral classes';

  @override
  String journalAchievementsProgress(int observed, int total) {
    return '$observed / $total';
  }

  @override
  String journalAchievementsCompletedOn(String date) {
    return 'Completed $date';
  }

  @override
  String journalAchievementsMissingCount(int count) {
    return '$count remaining';
  }

  @override
  String get journalAchievementsShowMissing => 'Show remaining';

  @override
  String get journalAchievementsHideMissing => 'Hide remaining';

  @override
  String get journalAchievementsCompleteAll =>
      'Every item in this list has been logged.';

  @override
  String get journalStreakHeading => 'Streaks';

  @override
  String get journalStreakSolarTitle => 'Solar observing streak';

  @override
  String get journalStreakCurrent => 'Current';

  @override
  String get journalStreakLongest => 'Longest';

  @override
  String get journalStreakTotalDays => 'Total solar days';

  @override
  String get journalStreakNightLongest => 'Longest night streak';

  @override
  String journalStreakDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String journalStreakRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get journalStreakMilestones => 'Milestones';

  @override
  String journalStreakMilestoneItem(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String journalStreakNextMilestone(int days) {
    return 'Next milestone: $days consecutive days';
  }

  @override
  String get journalStreakAllMilestones =>
      'All solar streak milestones reached.';

  @override
  String get journalStatsHeading => 'Journal statistics';

  @override
  String get journalStatsEmpty =>
      'No observations logged yet. Once you record targets from Tonight, Solar or Spectrum, progress and statistics appear here.';

  @override
  String get journalStatsEntries => 'Entries';

  @override
  String get journalStatsTargets => 'Distinct targets';

  @override
  String get journalStatsNights => 'Observing nights';

  @override
  String get journalStatsSites => 'Sites';

  @override
  String get journalStatsPhotos => 'With photos';

  @override
  String get journalStatsSpan => 'Span';

  @override
  String get journalStatsConditionsHeading => 'Recorded conditions';

  @override
  String get journalStatsAvgSeeing => 'Average seeing';

  @override
  String get journalStatsAvgTransparency => 'Average transparency';

  @override
  String get journalStatsDarkestSky => 'Darkest sky';

  @override
  String get journalStatsByKindHeading => 'By module';

  @override
  String get journalStatsKindNight => 'Night sky';

  @override
  String get journalStatsKindSolar => 'Solar';

  @override
  String get journalStatsKindSpectrum => 'Spectrum';

  @override
  String get journalStatsByCategoryHeading => 'Targets by category';

  @override
  String get journalStatsCategoryOther => 'Other';

  @override
  String get journalStatsMostObservedHeading => 'Most observed';

  @override
  String journalStatsTargetCount(int nights, int entries) {
    String _temp0 = intl.Intl.pluralLogic(
      nights,
      locale: localeName,
      other: '$nights nights',
      one: '1 night',
    );
    String _temp1 = intl.Intl.pluralLogic(
      entries,
      locale: localeName,
      other: '$entries entries',
      one: '1 entry',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get journalStatsMonthlyHeading => 'Monthly activity';

  @override
  String journalStatsMonthSummary(int entries, int nights) {
    String _temp0 = intl.Intl.pluralLogic(
      entries,
      locale: localeName,
      other: '$entries entries',
      one: '1 entry',
    );
    String _temp1 = intl.Intl.pluralLogic(
      nights,
      locale: localeName,
      other: '$nights nights',
      one: '1 night',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get privacyTitle => 'Privacy & sharing';

  @override
  String get privacySettingsEntryDesc =>
      'Coordinate fuzzing for sync and sharing, plain-language privacy notice, and imported lists.';

  @override
  String get privacyLocationHeading => 'Observing site privacy';

  @override
  String get privacySyncFuzzTitle => 'Fuzz site coordinates during sync';

  @override
  String get privacySyncFuzzDesc =>
      'Your local database keeps exact coordinates. When enabled, coordinates pushed to cloud sync are snapped to the grid below.';

  @override
  String get privacySyncPrecisionLabel => 'Sync coordinate precision';

  @override
  String get privacySyncPrecisionReuploadHint =>
      'After choosing a coarser precision, the next sync re-uploads existing sites and journal entries at the new precision.';

  @override
  String get privacyShareDefaultLabel => 'Default location in shared lists';

  @override
  String get privacyPrecisionExact => 'Exact';

  @override
  String get privacyPrecisionApprox1km => 'Approx. 1 km (0.01°)';

  @override
  String get privacyPrecisionApprox10km => 'Approx. 10 km (0.1°)';

  @override
  String get privacyPrecisionApprox50km => 'Approx. 50 km (0.5°)';

  @override
  String get privacyShareOmit => 'Omit location (private)';

  @override
  String privacyFuzzPreviewLabel(String from, String to) {
    return 'Example: $from → $to';
  }

  @override
  String get privacyNoticeHeading => 'How Star Note handles your data';

  @override
  String get privacyNoticeLocalTitle => 'Local-first storage';

  @override
  String get privacyNoticeLocalBody =>
      'Saved sites, equipment profiles, observing journal entries, and preferences are stored in a local SQLite database on this device.';

  @override
  String get privacyNoticeSitesTitle =>
      'Observing sites are private by default';

  @override
  String get privacyNoticeSitesBody =>
      'Shared observing lists omit site names and coordinates unless you opt in. Cloud sync fuzzes site and journal coordinates by default, with selectable precision.';

  @override
  String get privacyNoticePhotosTitle => 'Journal photos stay on this device';

  @override
  String get privacyNoticePhotosBody =>
      'Attached photos and sketches are copied into the app\'s private folder and are not uploaded during cloud sync by default.';

  @override
  String get privacyNoticeNetworkTitle => 'Optional network requests';

  @override
  String get privacyNoticeNetworkBody =>
      'Star Note includes no analytics, advertising, or tracking SDKs. Network requests happen only for features you use: Open-Meteo weather (optional toggle, coordinates rounded to 0.01°), Nominatim place search when you search, OpenStreetMap tiles when you open the map picker, NOAA, SDO and GONG solar feeds on the Solar tab, CelesTrak orbital elements when you open satellite passes, Minor Planet Center elements when you open comets and asteroids, optional update checks, Google Firebase authentication when you sign in (identitytoolkit.googleapis.com and securetoken.googleapis.com; sends your email and password, or opens accounts.google.com in your browser for Google sign-in), cloud sync while signed in (firestore.googleapis.com; while you are signed in, sites, equipment and journal entries upload automatically when the app starts, when you return to it, and about 30 seconds after a change, with coordinates fuzzed per your privacy settings and original photos never uploaded), and the optional Claude AI guide once you add your own key (api.anthropic.com; sends your question and tonight\'s summary with coordinates rounded to 0.01° and no site name; when you ask it to tidy a journal note: the note text, target name and observing conditions, without site, coordinates, photos or sketches). With system notifications turned on, reminders also check while the app is in use or (on Android) in the background: they download forecasts under the same weather setting and, if you have used the satellite page, refresh CelesTrak orbit data.';

  @override
  String get privacyNoticeKeysTitle => 'Account and keys';

  @override
  String get privacyNoticeKeysBody =>
      'Sign-in is optional; Star Note works offline without an account. If you sign in or enable the AI observing guide, your sign-in tokens and Anthropic API key are stored only in the system\'s secure storage (Windows Credential Manager, Android Keystore) and are never synced, uploaded, or written to settings or log files.';

  @override
  String get privacyImportedHeading => 'Imported shared lists';

  @override
  String get privacyImportedEmpty =>
      'No shared lists imported yet. Use Import list to open a JSON or CSV file from a fellow observer.';

  @override
  String privacyImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count targets',
      one: '1 target',
    );
    return '$_temp0';
  }

  @override
  String get privacyDeleteImportedTooltip => 'Remove imported list';

  @override
  String get shareListButton => 'Share list';

  @override
  String get shareListDialogTitle => 'Share observing list';

  @override
  String get shareListFormatHeading => 'File format';

  @override
  String get shareListFormatBoth => 'JSON + CSV';

  @override
  String get shareListFormatBothDesc =>
      'Creates both a Star Note JSON file (for re-importing) and a readable CSV table.';

  @override
  String get shareListFormatJson => 'Star Note JSON (.json)';

  @override
  String get shareListFormatJsonDesc =>
      'Structured file with optional note and location privacy metadata; can be re-imported directly.';

  @override
  String get shareListFormatCsv => 'Readable CSV (.csv)';

  @override
  String get shareListFormatCsvDesc =>
      'Spreadsheet-ready UTF-8 table that can also be imported back into Star Note. No location or note.';

  @override
  String get shareListLocationHeading => 'Location privacy';

  @override
  String get shareListLocationOmittedPreview =>
      'Site name and coordinates will not be included.';

  @override
  String shareListLocationFuzzedPreview(String coords) {
    return 'Approximate coordinates only ($coords); site name omitted.';
  }

  @override
  String shareListLocationExactPreview(String name, String coords) {
    return 'Exact site coordinates ($name: $coords).';
  }

  @override
  String get shareListNoteLabel => 'Note for recipient (optional)';

  @override
  String get shareListNoteHint => 'Short observing note or meeting time';

  @override
  String get shareListSaveAction => 'Create share file';

  @override
  String get shareListSavedTitle => 'Share file created';

  @override
  String shareListSavedSummary(int count, int targets) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files saved',
      one: '1 file saved',
    );
    String _temp1 = intl.Intl.pluralLogic(
      targets,
      locale: localeName,
      other: '$targets targets',
      one: '1 target',
    );
    return '$_temp0 ($_temp1)';
  }

  @override
  String get shareListOpenPrivacy => 'Privacy settings';

  @override
  String get importListButton => 'Import list';

  @override
  String get importListDialogTitle => 'Import shared list';

  @override
  String get importListModeFile => 'From file path';

  @override
  String get importListModeFilePicker => 'From file';

  @override
  String get importListChooseFileButton => 'Choose file (.json / .csv)';

  @override
  String get importListNoFileSelected => 'No file selected yet (up to 4 MB).';

  @override
  String importListSelectedFile(String name) {
    return 'Selected: $name';
  }

  @override
  String get importListErrorNoFileSelected =>
      'Choose a .json or .csv file first.';

  @override
  String get importListErrorTooLarge =>
      'File exceeds the 4 MB limit and cannot be imported.';

  @override
  String get importListModePaste => 'Paste JSON or CSV';

  @override
  String get importListPathLabel => 'File path (.json or .csv)';

  @override
  String get importListPathHint =>
      'Path to a shared Star Note JSON or CSV file';

  @override
  String get importListPasteLabel => 'JSON or CSV content';

  @override
  String get importListPasteHint =>
      'Paste the contents of a shared .json or .csv file';

  @override
  String get importListConfirmAction => 'Import';

  @override
  String get importListErrorEmpty =>
      'Enter a file path or paste JSON/CSV content first.';

  @override
  String get importListErrorNotFound => 'File not found or unreadable.';

  @override
  String get importListErrorFormat =>
      'Could not parse this list. Make sure it is a valid Star Note JSON or CSV file.';

  @override
  String get sharedListDetailTitle => 'Shared list';

  @override
  String get sharedListLocationOmitted => 'Location omitted (private)';

  @override
  String sharedListLocationApprox(int km, String coords) {
    return 'Approximate location (~$km km): $coords';
  }

  @override
  String sharedListLocationExact(String coords) {
    return 'Location: $coords';
  }

  @override
  String get sharedListEmptyItems => 'This shared list has no targets.';

  @override
  String get importListFilterLists => 'Star Note lists';

  @override
  String get importListFilterAll => 'All files';

  @override
  String get journalPhotoFilterImages => 'Images';

  @override
  String get remindersTitle => 'Reminders';

  @override
  String get remindersMenuAction => 'Reminders';

  @override
  String get remindersSectionActive => 'Active reminders';

  @override
  String get remindersSectionUpcoming => 'Upcoming';

  @override
  String get remindersSectionDismissed => 'Dismissed';

  @override
  String get remindersSectionRules => 'Rules';

  @override
  String get remindersEmpty =>
      'No reminders match right now. Clear dark nights, approaching events, and clearing forecasts will appear here.';

  @override
  String get remindersSessionOnlyBanner =>
      'Local storage is unavailable. Reminder settings and dismissed items apply only for this session.';

  @override
  String get remindersSaveFailedBanner =>
      'Could not save reminder settings. Try again later.';

  @override
  String get remindersNoSiteNote =>
      'No observing site selected. Reminders need a site to be calculated.';

  @override
  String get remindersLocalOnlyNote =>
      'Reminder rules, dismissed items, and delivered history stay on this device and are not synced.';

  @override
  String get remindersDismissAction => 'Dismiss';

  @override
  String get remindersRestoreAction => 'Restore';

  @override
  String get remindersClearNewMoonTitle => 'Clear new-moon night';

  @override
  String remindersClearNewMoonSummary(String cloud, String moon, String hours) {
    return 'Cloud $cloud% · Moon $moon% · ~$hours h clear';
  }

  @override
  String get remindersWeatherImprovingTitle => 'Forecast clearing';

  @override
  String remindersWeatherImprovingSummary(String prev, String curr) {
    return 'Cloud cover dropped from $prev% to $curr%';
  }

  @override
  String remindersEventSolarEclipse(String kind) {
    return 'Solar eclipse ($kind)';
  }

  @override
  String get remindersEventTransitMercury => 'Mercury transit';

  @override
  String get remindersEventTransitVenus => 'Venus transit';

  @override
  String get remindersEventOther => 'Astronomical event';

  @override
  String remindersEventMeteorPeak(String name) {
    return '$name maximum';
  }

  @override
  String remindersEventStationPass(String name) {
    return '$name pass';
  }

  @override
  String remindersEventPassSummary(String time, String elevation) {
    return 'Starts: $time · highest $elevation°';
  }

  @override
  String remindersEventStartsAt(String time) {
    return 'Starts: $time';
  }

  @override
  String remindersScheduledAt(String time) {
    return 'Scheduled: $time';
  }

  @override
  String get remindersEclipseKindTotal => 'Total';

  @override
  String get remindersEclipseKindAnnular => 'Annular';

  @override
  String get remindersEclipseKindPartial => 'Partial';

  @override
  String get remindersEclipseKindHybrid => 'Hybrid';

  @override
  String get remindersRuleClearNewMoon =>
      'Clear night near new moon, tonight or tomorrow';

  @override
  String remindersRuleClearNewMoonHint(String cloud, String moon) {
    return 'Cloud ≤ $cloud%, moon ≤ $moon%';
  }

  @override
  String get remindersRuleEventStarting => 'Before astronomical events';

  @override
  String remindersRuleEventStartingHint(String hours, String days) {
    return '$hours h before start (next $days days); space station passes 10 min before';
  }

  @override
  String get remindersRuleWeatherImproving => 'Forecast improving';

  @override
  String remindersRuleWeatherImprovingHint(String drop, String max) {
    return 'Drop ≥ $drop%, ending ≤ $max% cloud';
  }

  @override
  String get remindersSolarSafetyLine =>
      'Looking at the Sun can damage your eyes. Use only a certified front-aperture solar filter or eclipse glasses, and read the solar safety guide first.';

  @override
  String get remindersOpenSolarAction => 'Solar page';

  @override
  String get remindersSectionSystemNotifications => 'System notifications';

  @override
  String get remindersSystemSwitchTitle => 'Send system notifications';

  @override
  String get remindersSystemPermissionGranted =>
      'Permission granted. Due reminders are sent once per ID.';

  @override
  String get remindersSystemPermissionDenied =>
      'Permission not granted yet. Enable it to receive OS alerts.';

  @override
  String get remindersSystemPermissionPermanentlyDenied =>
      'Notifications are blocked in system settings. Enable them there to receive alerts.';

  @override
  String get remindersSystemUnsupported =>
      'System notifications are not available on this platform yet. Reminders still appear in this list.';

  @override
  String get remindersRequestPermissionAction => 'Grant permission';

  @override
  String get remindersSendTestAction => 'Send test notification';

  @override
  String get remindersTestNotificationTitle => 'Star Note reminder test';

  @override
  String get remindersTestNotificationBody =>
      'System notifications are working for this device.';

  @override
  String get remindersTestNotificationSent => 'Test notification sent.';

  @override
  String get remindersTestNotificationFailed =>
      'Could not send test notification. Check notification permission.';

  @override
  String get aiSettingsTitle => 'AI assistant (Claude API)';

  @override
  String get aiSettingsEntryDesc =>
      'Bring your own Claude API key for observing guides and Q&A.';

  @override
  String get aiSettingsStatusHeading => 'API key status';

  @override
  String get aiSettingsStatusSaved => 'Saved in device secure storage';

  @override
  String get aiSettingsStatusNotSet => 'Not configured';

  @override
  String get aiSettingsStatusUnsupported =>
      'Secure storage is unavailable on this platform. Keys are not stored in plain text.';

  @override
  String get aiSettingsKeyHeading => 'Anthropic API key';

  @override
  String get aiSettingsKeyLabel => 'Claude API key';

  @override
  String get aiSettingsKeyHint => 'sk-ant-...';

  @override
  String get aiSettingsKeyReplaceHint =>
      'Enter a new key to replace the saved key.';

  @override
  String get aiSettingsKeyShow => 'Show';

  @override
  String get aiSettingsKeyHide => 'Hide';

  @override
  String get aiSettingsSaveAction => 'Save key';

  @override
  String get aiSettingsTestAction => 'Test connection';

  @override
  String get aiSettingsTestingAction => 'Testing…';

  @override
  String get aiSettingsDeleteAction => 'Delete key';

  @override
  String get aiSettingsDeleteDialogTitle => 'Delete Claude API key';

  @override
  String get aiSettingsDeleteDialogBody =>
      'This removes the key from this device\'s secure storage. AI features will stay off until you enter another key.';

  @override
  String get aiSettingsDeleteConfirm => 'Delete';

  @override
  String get aiSettingsFeedbackSaved => 'Key saved to device secure storage.';

  @override
  String get aiSettingsFeedbackDeleted => 'Saved key deleted.';

  @override
  String aiSettingsFeedbackTestOk(String model) {
    return 'Connection verified ($model).';
  }

  @override
  String get aiSettingsFeedbackMissingKey => 'Enter an API key first.';

  @override
  String get aiSettingsFeedbackInvalidKey =>
      'The API key is invalid or was rejected by Anthropic.';

  @override
  String get aiSettingsFeedbackQuotaExceeded =>
      'Anthropic account credit or billing quota is exhausted.';

  @override
  String get aiSettingsFeedbackRateLimited =>
      'Rate limit reached. Try again shortly.';

  @override
  String aiSettingsFeedbackRateLimitedRetry(String seconds) {
    return 'Rate limit reached. Try again in $seconds s.';
  }

  @override
  String get aiSettingsFeedbackOverloaded =>
      'Anthropic\'s service is temporarily busy. Try again later.';

  @override
  String get aiSettingsFeedbackOffline =>
      'Could not reach api.anthropic.com. Check your network connection.';

  @override
  String get aiSettingsFeedbackTimeout =>
      'Connection timed out. Try again when the network is steady.';

  @override
  String get aiSettingsFeedbackModelUnavailable =>
      'The Claude model this version uses is no longer available. Please update Star Note.';

  @override
  String get aiSettingsFeedbackServerError =>
      'Anthropic returned a service error. Try again later.';

  @override
  String get aiSettingsFeedbackStorageError =>
      'Could not access device secure storage.';

  @override
  String get aiSettingsNotesHeading => 'How your key and data are handled';

  @override
  String get aiSettingsNoteStorage =>
      'Stored only in this device\'s secure storage (Windows Credential Manager or Android Keystore). Never synced or sent to Star Note.';

  @override
  String get aiSettingsNoteBilling =>
      'Requests are sent directly over HTTPS to api.anthropic.com and billed to your own Anthropic account. Each request includes your question and tonight\'s observing summary (coordinates rounded to 0.01°, date, equipment, and target list). Tidying a journal note sends only the note text, target name and observing conditions.';

  @override
  String get aiSettingsNoteGrounding =>
      'Sky positions, times, and scores always come from the local calculation engine. AI only interprets those figures and never bypasses solar filter safety checks.';

  @override
  String get aiGuideTitle => 'Tonight\'s guide and Q&A';

  @override
  String get aiGuideTargetTitle => 'Target observing Q&A';

  @override
  String get aiGuideTonightButton => 'Tonight\'s guide';

  @override
  String get aiGuideTargetButton => 'Ask about this target';

  @override
  String get aiGuideClearAction => 'Clear';

  @override
  String get aiGuideDisabledTitle => 'AI observing guide is not enabled';

  @override
  String get aiGuideDisabledBody =>
      'This feature is optional; all ephemeris calculations and observing lists work without a key. To enable tonight\'s guide and Q&A, open Display settings -> AI assistant (Claude API) and enter your own Anthropic API key (stored only on this device).';

  @override
  String get aiGuideOpenSettings => 'Open API key settings';

  @override
  String get aiGuideIntroHeading => 'Tonight\'s observing guide';

  @override
  String aiGuideTargetHeading(String target) {
    return 'Guide for $target';
  }

  @override
  String get aiGuideIntroBody =>
      'Replies are grounded in tonight\'s locally computed times, altitudes, moon phase, and sky conditions, and numbers in each reply are checked against engine data.';

  @override
  String get aiGuideGenerateAction => 'Generate tonight\'s guide';

  @override
  String get aiGuideGenerateTargetAction => 'Generate target guide';

  @override
  String get aiGuideSuggestionsHeading => 'Quick questions';

  @override
  String get aiGuideSuggestOrder =>
      'What order should I observe targets in tonight?';

  @override
  String get aiGuideSuggestConditions =>
      'How much will moonlight and weather affect tonight?';

  @override
  String get aiGuideSuggestBeginnerStart =>
      'As a beginner, which target is easiest to start with tonight?';

  @override
  String aiGuideSuggestTargetTiming(String target) {
    return 'When is the best time to observe $target tonight?';
  }

  @override
  String aiGuideSuggestTargetImaging(String target) {
    return 'Which tutorials help with photographing $target?';
  }

  @override
  String get aiGuideRoleUser => 'Your question';

  @override
  String get aiGuideRoleAssistant => 'Observing guide';

  @override
  String get aiGuideStreaming => 'Writing...';

  @override
  String get aiGuideThinking => 'Reading tonight\'s engine data...';

  @override
  String get aiGuideCitedTutorialsHeading => 'Referenced tutorials';

  @override
  String get aiGuideDiscrepancyTitle =>
      'Some figures do not match the local engine; rely on the star table:';

  @override
  String aiGuideDiscrepancyItem(String claimed, String nearest) {
    return 'Reply stated $claimed (nearest engine value: $nearest)';
  }

  @override
  String aiGuideDiscrepancyItemNoNearest(String claimed) {
    return 'Reply stated $claimed (not present in current engine data)';
  }

  @override
  String aiGuideVerifiedFigures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Checked $count figures against engine data',
      one: 'Checked 1 figure against engine data',
    );
    return '$_temp0';
  }

  @override
  String get aiGuideIncompleteNote =>
      'This answer was cut off and may be incomplete.';

  @override
  String get aiGuideInputHint =>
      'Ask about tonight\'s list, equipment, or observing order...';

  @override
  String get aiGuideSendAction => 'Send';

  @override
  String get aiGuideStopAction => 'Stop';

  @override
  String get recommendationsTitle => 'Personalised picks';

  @override
  String get recommendationsAction => 'Picks';

  @override
  String get recommendationsSubtitle =>
      'Ranked from your observing log, category preferences, and tonight\'s sky conditions.';

  @override
  String get recommendationsSubtitleNoJournal =>
      'No journal entries yet. Showing top targets for tonight; log observations to tailor future picks.';

  @override
  String get recommendationsExcludeObserved => 'Exclude already observed';

  @override
  String get recommendationsPreferredCategories => 'Preferred categories';

  @override
  String get recommendationsWriteReasonsAi => 'Write reasons with AI';

  @override
  String get recommendationsGeneratingAi => 'Writing reasons…';

  @override
  String get recommendationsAiFailed =>
      'Could not load AI reasons. Showing rule-based notes instead.';

  @override
  String get recommendationsAiLabel => 'AI note';

  @override
  String get recommendationsEmpty =>
      'No targets match the current filter. Try turning off the observed filter or choosing another category.';

  @override
  String get recommendationsNoneVisible =>
      'Nothing clears tonight\'s visibility threshold. Try another night or different equipment.';

  @override
  String recommendationsObservedCount(int count) {
    return 'Logged $count×';
  }

  @override
  String get recommendationsReasonUnobserved => 'Not yet observed';

  @override
  String get recommendationsReasonMessier => 'Advances Messier';

  @override
  String get recommendationsReasonCaldwell => 'Advances Caldwell';

  @override
  String get recommendationsReasonFavoriteCategory => 'Matches your preference';

  @override
  String get recommendationsReasonHighScore => 'Strong score tonight';

  @override
  String get recommendationsReasonOptimalAltitude => 'High altitude';

  @override
  String get recommendationsReasonRevisit => 'Worth revisiting';

  @override
  String get nlpQueryHint =>
      'Try “nebulae at Hehuanshan this weekend” or “sun tomorrow”';

  @override
  String get nlpQueryLabel => 'Natural-language query';

  @override
  String get nlpQuerySubmit => 'Go';

  @override
  String get nlpQueryClear => 'Clear input';

  @override
  String get nlpQueryResolving => 'Parsing query and location…';

  @override
  String nlpQueryApplied(String summary) {
    return 'Applied: $summary';
  }

  @override
  String get nlpQueryAiTag => 'Parsed with AI';

  @override
  String get nlpQueryOsmAttribution => '© OpenStreetMap';

  @override
  String get nlpQueryUnrecognized =>
      'Could not parse that query. Try a time, place, or target, such as “nebulae at Hehuanshan next Saturday” or “tomorrow daytime”.';

  @override
  String nlpQueryPlaceNotFound(String place) {
    return 'Could not find “$place”; applied the rest of the query.';
  }

  @override
  String nlpQueryPlaceSearchFailed(String place) {
    return 'Place lookup for “$place” failed; check your connection or pick a site manually.';
  }

  @override
  String get nlpQueryAiFailed =>
      'AI parsing is unavailable right now; try a simpler time, place, or target category.';

  @override
  String get nlpQueryDismiss => 'Dismiss notice';

  @override
  String get nlpQueryPrivacyNote =>
      'Submitting an unsaved place name sends it and the app language to OpenStreetMap\'s Nominatim service, which also sees your IP address. Nothing is sent while you type.';

  @override
  String nlpQueryConfirmSite(String place) {
    return 'Add & switch to “$place” (© OpenStreetMap)';
  }

  @override
  String nlpQuerySiteFound(String place) {
    return 'Found “$place” via OpenStreetMap; confirm below to add and switch.';
  }

  @override
  String get tonightLimitingHorizon => 'Blocked by horizon';

  @override
  String get targetLimitExplainHorizon =>
      'Blocked by the local horizon profile recorded for this site during this window.';

  @override
  String get siteHorizonTitle => 'Horizon obstruction';

  @override
  String get siteHorizonClear => 'Clear horizon (0°)';

  @override
  String siteHorizonSummary(int maxDeg, int meanDeg) {
    return 'Max $maxDeg° · Mean $meanDeg°';
  }

  @override
  String get siteHorizonEdit => 'Edit horizon';

  @override
  String siteHorizonTag(int maxDeg) {
    return 'Horizon ≤$maxDeg°';
  }

  @override
  String get horizonEditorTitle => 'Horizon obstruction';

  @override
  String get horizonEditorHint =>
      'Drag across the chart to trace buildings, trees, or ridges. Targets below the line are excluded from scoring and scheduling.';

  @override
  String get horizonEditorApply => 'Apply';

  @override
  String get horizonEditorUndo => 'Undo';

  @override
  String get horizonEditorClear => 'Clear (0°)';

  @override
  String horizonEditorPresetFlat(int deg) {
    return 'Uniform $deg°';
  }

  @override
  String horizonEditorReadout(int azDeg, String dir, int altDeg) {
    return 'Azimuth $azDeg° ($dir) · Obstruction $altDeg°';
  }

  @override
  String horizonEditorSummary(int maxDeg, int meanDeg, int percent) {
    return 'Max $maxDeg° · Mean $meanDeg° · Obstructed $percent%';
  }

  @override
  String get horizonEditorSectorsTitle => 'Compass sector adjustments (45°)';

  @override
  String get horizonEditorChartSemantics =>
      'Interactive horizon profile chart from 0 to 360 degrees azimuth and 0 to 90 degrees altitude';

  @override
  String horizonEditorDecreaseSector(String dir) {
    return 'Lower $dir by 5 degrees';
  }

  @override
  String horizonEditorIncreaseSector(String dir) {
    return 'Raise $dir by 5 degrees';
  }

  @override
  String get skyPointerButton => 'Point to sky';

  @override
  String get skyPointerTitle => 'Sky pointer';

  @override
  String get skyPointerHint =>
      'Aim the back of the phone at the sky and follow the arrow toward the target.';

  @override
  String get skyPointerTargetLabel => 'Target';

  @override
  String get skyPointerAimLabel => 'Aiming';

  @override
  String get skyPointerSeparationLabel => 'Separation';

  @override
  String get skyPointerOnTarget => 'On target';

  @override
  String get skyPointerBehindNote => 'Target is behind you. Turn around.';

  @override
  String skyPointerTurnLeft(String deg) {
    return 'Turn left $deg°';
  }

  @override
  String skyPointerTurnRight(String deg) {
    return 'Turn right $deg°';
  }

  @override
  String skyPointerRaise(String deg) {
    return 'Raise $deg°';
  }

  @override
  String skyPointerLower(String deg) {
    return 'Lower $deg°';
  }

  @override
  String get skyPointerAligned => 'Aligned';

  @override
  String get skyPointerBelowHorizon =>
      'Target is currently below the horizon and cannot be pointed to directly.';

  @override
  String get skyPointerOutsideWindow =>
      'Current time is outside this night\'s grid; showing the planned time position.';

  @override
  String get skyPointerAccuracyLabel => 'Sensor accuracy';

  @override
  String get skyPointerAccuracyHigh => 'High';

  @override
  String get skyPointerAccuracyMedium => 'Medium';

  @override
  String get skyPointerAccuracyLow => 'Low';

  @override
  String get skyPointerAccuracyUnreliable => 'Unreliable';

  @override
  String get skyPointerAccuracyUnknown => 'Unknown';

  @override
  String get skyPointerCalibrationHint =>
      'Move the phone slowly in a figure-8 to calibrate the compass.';

  @override
  String get skyPointerMagneticNote =>
      'Headings are converted to true north using local magnetic declination; nearby metal or magnets can still cause drift.';

  @override
  String get skyPointerDeclinationLabel => 'Magnetic declination';

  @override
  String skyPointerDeclinationApplied(String deg) {
    return '$deg (applied)';
  }

  @override
  String get skyPointerSourceRotationVector => 'Gyro + compass fusion';

  @override
  String get skyPointerSourceGeomagnetic => 'Accelerometer + magnetometer';

  @override
  String get skyPointerSourceAccelMag => 'Basic magnetometer';

  @override
  String get skyPointerSourceSimulated => 'Manual preview';

  @override
  String get skyPointerWaitingSensor =>
      'Waiting for orientation sensor readings…';

  @override
  String get skyPointerUnsupportedTitle => 'Orientation sensor unavailable';

  @override
  String get skyPointerUnsupportedBody =>
      'This device does not provide gyroscope and compass data for live sky pointing. Use the manual sliders below to preview the reticle.';

  @override
  String get skyPointerPreviewHeading => 'Manual orientation preview';

  @override
  String get skyPointerPreviewAzimuth => 'Azimuth';

  @override
  String get skyPointerPreviewAltitude => 'Altitude';

  @override
  String skyPointerReticleSemantics(String deg) {
    return 'Sky pointer reticle, target separation $deg degrees';
  }

  @override
  String get horizonScanOpen => 'Scan with phone';

  @override
  String get horizonScanTitle => 'Horizon scan';

  @override
  String get horizonScanHint =>
      'Hold the phone upright and aim the back along the top edge of trees, buildings, or hills as you turn a full circle.';

  @override
  String get horizonScanStart => 'Start scan';

  @override
  String get horizonScanPause => 'Pause';

  @override
  String get horizonScanResume => 'Resume scan';

  @override
  String get horizonScanRecordPoint => 'Record direction';

  @override
  String get horizonScanReset => 'Reset';

  @override
  String get horizonScanApply => 'Apply';

  @override
  String horizonScanCoverage(int covered, int total, int percent) {
    return '$covered / $total sectors · $percent%';
  }

  @override
  String get horizonScanComplete =>
      'Full 360° horizon recorded. Review the silhouette and tap Apply.';

  @override
  String horizonScanPartialNote(int percent) {
    return '$percent% of the horizon is unscanned; gaps up to 30° are filled from neighbouring heights, wider gaps are treated as clear.';
  }

  @override
  String horizonScanPartialMergeNote(int percent) {
    return '$percent% of the horizon was not re-scanned and will keep the existing profile.';
  }

  @override
  String get horizonScanStatusIdle => 'Ready to scan';

  @override
  String get horizonScanStatusRecording => 'Recording skyline — turn slowly';

  @override
  String get horizonScanStatusPaused => 'Paused';

  @override
  String get horizonScanStatusUnreliable =>
      'Compass accuracy is unreliable; recording is paused until calibrated.';

  @override
  String get horizonScanUnsupportedTitle =>
      'Live horizon scan requires phone sensors';

  @override
  String get horizonScanUnsupportedBody =>
      'This device lacks a gyroscope and compass for live scanning. Use the manual sliders below to record sample points, or draw the skyline in the editor.';

  @override
  String horizonScanDialSemantics(int percent) {
    return '360-degree horizon scan compass dial, $percent percent covered';
  }

  @override
  String get horizonScanPanoramaSemantics =>
      'Live scanned horizon silhouette from 0 to 360 degrees azimuth';

  @override
  String get horizonScanCurrentAim => 'Current aim';

  @override
  String get horizonScanRecordedPeak => 'Recorded peak';

  @override
  String get horizonScanNoDeclination =>
      'No site coordinates yet, so headings use magnetic north and may be off by over ten degrees. Enter latitude and longitude first.';

  @override
  String get eventsNavLabel => 'Events';

  @override
  String get eventsPageTitle => 'Upcoming events';

  @override
  String get eventsNoSiteTitle => 'No observing site selected';

  @override
  String get eventsNoSiteBody =>
      'Add or select a site first to compute local altitudes, lunar occultation times, and eclipse visibility.';

  @override
  String get eventsOpenLocations => 'Open locations';

  @override
  String get eventsHorizon30 => '30 days';

  @override
  String get eventsHorizon90 => '90 days';

  @override
  String get eventsHorizon180 => '180 days';

  @override
  String get eventsFilterAll => 'All';

  @override
  String get eventsFilterMeteor => 'Meteors';

  @override
  String get eventsFilterConjunction => 'Conjunctions';

  @override
  String get eventsFilterOpposition => 'Oppositions';

  @override
  String get eventsFilterElongation => 'Elongations';

  @override
  String get eventsFilterOccultation => 'Occultations';

  @override
  String get eventsFilterEclipse => 'Eclipses';

  @override
  String get eventsLoading => 'Calculating upcoming events…';

  @override
  String get eventsLoadFailed =>
      'Could not calculate celestial events. Please try again.';

  @override
  String get eventsRetry => 'Retry';

  @override
  String get eventsEmptyTitle => 'No matching events in this window';

  @override
  String get eventsEmptyBody =>
      'Try a longer time range or switch to another category.';

  @override
  String get eventsLocalTimeLabel => 'Local time';

  @override
  String get eventsUtcTimeLabel => 'UTC';

  @override
  String get eventsDetailRate => 'Est. visible rate';

  @override
  String eventsDetailRateValue(String rate, int zhr) {
    return '~$rate/hr (ZHR $zhr)';
  }

  @override
  String eventsDetailRateVariable(String rate, int zhr) {
    return '~$rate/hr (ZHR ~$zhr, variable)';
  }

  @override
  String get eventsDetailRadiantPeak => 'Radiant peak alt.';

  @override
  String get eventsDetailMoonImpact => 'Moon interference';

  @override
  String get eventsDetailParentBody => 'Parent body';

  @override
  String get eventsDetailSeparation => 'Min. separation';

  @override
  String get eventsDetailNightSeparation => 'Darkest-hour sep.';

  @override
  String get eventsDetailSunElongation => 'Solar elongation';

  @override
  String get eventsDetailAltitudes => 'Alt. at closest';

  @override
  String get eventsDetailObservable => 'Nighttime visible';

  @override
  String get eventsDetailDistance => 'Distance';

  @override
  String get eventsDetailMagnitude => 'Magnitude';

  @override
  String get eventsDetailDiameter => 'Apparent dia.';

  @override
  String get eventsDetailElongationAngle => 'Elongation';

  @override
  String get eventsDetailIllumination => 'Illumination';

  @override
  String get eventsDetailTwilightAlt => 'Twilight alt.';

  @override
  String get eventsDetailPolarNoTwilight => 'No twilight (polar day/night)';

  @override
  String get eventsDetailOccultationTimes => 'Immersion / emersion';

  @override
  String get eventsDetailDuration => 'Duration';

  @override
  String get eventsDetailGrazing => 'Grazing';

  @override
  String get eventsDetailImmersionLimb => 'Immersion limb';

  @override
  String get eventsLimbDark => 'dark limb';

  @override
  String get eventsLimbBright => 'bright limb';

  @override
  String eventsDurationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String eventsTitleOpposition(String body) {
    return '$body at opposition';
  }

  @override
  String eventsTitleOccultation(String star) {
    return 'Moon occults $star';
  }

  @override
  String get eventsDetailEclipseKind => 'Eclipse type';

  @override
  String get eventsDetailEclipseVisibility => 'Local visibility';

  @override
  String get eventsDetailVisible => 'Visible';

  @override
  String get eventsDetailNotVisible => 'Not visible locally';

  @override
  String get eventsDetailPeakAlt => 'Alt. at maximum';

  @override
  String get eventsDetailYes => 'Yes';

  @override
  String get eventsDetailNo => 'No';

  @override
  String get eventsSunSafetyWarning =>
      'This event is close to the Sun. In the evening, wait until the Sun is fully below the horizon; in the morning, stop before sunrise. Never sweep binoculars, a finder, or a telescope across this part of the sky while the Sun is up.';

  @override
  String get eventsOpenSolarSafety => 'Read solar safety guide';

  @override
  String get eventsMoonMinimal => 'Minimal';

  @override
  String get eventsMoonModerate => 'Moderate';

  @override
  String get eventsMoonSevere => 'Severe';

  @override
  String get eventsElongationEast => 'Greatest eastern (evening)';

  @override
  String get eventsElongationWest => 'Greatest western (morning)';

  @override
  String get eventsEclipsePenumbral => 'Penumbral lunar eclipse';

  @override
  String get eventsEclipsePartial => 'Partial lunar eclipse';

  @override
  String get eventsEclipseTotal => 'Total lunar eclipse';

  @override
  String get eventsShowerQua => 'Quadrantids';

  @override
  String get eventsShowerLyr => 'Lyrids';

  @override
  String get eventsShowerEta => 'Eta Aquariids';

  @override
  String get eventsShowerSda => 'Southern Delta Aquariids';

  @override
  String get eventsShowerPer => 'Perseids';

  @override
  String get eventsShowerDra => 'Draconids';

  @override
  String get eventsShowerOri => 'Orionids';

  @override
  String get eventsShowerSta => 'Southern Taurids';

  @override
  String get eventsShowerNta => 'Northern Taurids';

  @override
  String get eventsShowerLeo => 'Leonids';

  @override
  String get eventsShowerGem => 'Geminids';

  @override
  String get eventsShowerUrs => 'Ursids';

  @override
  String get eventsTonightHeading => 'Tonight\'s events';

  @override
  String get eventsTonightEmpty => 'No special events listed for tonight.';

  @override
  String get eventsTonightViewAll => 'View upcoming';

  @override
  String eventsTonightMore(int count) {
    return '$count more';
  }

  @override
  String get eventsMarathonTitle => 'Messier Marathon';

  @override
  String get eventsMarathonPrimeBadge => 'Prime window';

  @override
  String get eventsMarathonShoulderBadge => 'Near window';

  @override
  String get eventsMarathonOffBadge => 'Off season';

  @override
  String get eventsMarathonPrimeBody =>
      'Mid-March to early April is the prime northern window to attempt all 110 Messier objects in one night around the New Moon.';

  @override
  String get eventsMarathonShoulderBody =>
      'Approaching the marathon window—good time to rehearse the low western dusk and pre-dawn Sagittarius sequences.';

  @override
  String eventsMarathonOffBody(String start, int days) {
    return 'Next prime window opens $start (~$days days away). Good time to practice fainter entries ahead of spring.';
  }

  @override
  String get eventsMarathonSouthernNote =>
      'From the Southern Hemisphere, far-northern Messier targets (M81, M82, M103) stay low or below the horizon; plan a southern deep-sky run instead.';

  @override
  String eventsMarathonProgress(int observed, int total) {
    return 'Logged $observed / $total';
  }

  @override
  String get eventsMarathonOpenAchievements => 'View progress';

  @override
  String eventsMarathonMoonGood(int pct) {
    return 'Favorable dark sky (Moon $pct%)';
  }

  @override
  String eventsMarathonMoonFair(int pct) {
    return 'Moderate moonlight (Moon $pct%)';
  }

  @override
  String eventsMarathonMoonBright(int pct) {
    return 'Bright Moon ($pct%); consider a closer New Moon night';
  }

  @override
  String get satellitesPageTitle => 'Satellite passes';

  @override
  String get satellitesEntryTitle => 'Satellite passes';

  @override
  String get satellitesEntrySubtitle =>
      'ISS, Tiangong, and bright satellite flyovers computed locally from CelesTrak orbital elements.';

  @override
  String get satellitesEntryAction => 'View passes';

  @override
  String get satellitesRefreshTooltip => 'Update orbital elements';

  @override
  String satellitesSourceAttribution(int count) {
    return 'Orbital elements: CelesTrak · $count satellites';
  }

  @override
  String satellitesUpdatedAt(String time) {
    return 'Updated $time';
  }

  @override
  String get satellitesBadgeCached => 'Cached';

  @override
  String get satellitesBadgeOfflineCache => 'Offline cache';

  @override
  String get satellitesBadgeRateLimited => 'Updated within 2 h';

  @override
  String satellitesStaleWarning(String days) {
    return 'Orbital elements are $days days old; pass timing may drift by a few minutes. Refresh when online.';
  }

  @override
  String get satellitesHorizon3 => '3 days';

  @override
  String get satellitesHorizon7 => '7 days';

  @override
  String get satellitesFilterAll => 'All bright';

  @override
  String get satellitesFilterStations => 'Stations';

  @override
  String get satellitesFilterBright => 'Bright ≤ 2m';

  @override
  String get satellitesVisibleOnlyToggle => 'Visible passes only';

  @override
  String get satellitesStationBadge => 'Station';

  @override
  String get satellitesEclipsedBadge => 'Not sunlit';

  @override
  String get satellitesLoadingTle =>
      'Downloading CelesTrak orbital elements...';

  @override
  String get satellitesComputing => 'Computing satellite passes...';

  @override
  String get satellitesOfflineEmptyTitle => 'Orbital elements not downloaded';

  @override
  String get satellitesOfflineEmptyBody =>
      'Connect once to download CelesTrak orbital elements. Once cached, pass predictions run offline.';

  @override
  String get satellitesRetry => 'Try again';

  @override
  String get satellitesEmpty =>
      'No matching satellite passes in this window. Try 7 days or turn off Visible passes only.';

  @override
  String get satellitesDetailRise => 'Rise';

  @override
  String get satellitesDetailMax => 'Highest';

  @override
  String get satellitesDetailSet => 'Set';

  @override
  String get satellitesDetailSunlit => 'Sunlit window';

  @override
  String get satellitesDetailDuration => 'Duration';

  @override
  String satellitesDetailRange(int km) {
    return '$km km';
  }

  @override
  String get satellitesDetailTleAge => 'Element age';

  @override
  String satellitesDetailTleAgeDays(String days) {
    return '$days d';
  }

  @override
  String get satellitesTrackLegend =>
      'Solid: visible · Dashed: in shadow or blocked by horizon';

  @override
  String get satellitesTrackNorth => 'N';

  @override
  String get satellitesTrackSouth => 'S';

  @override
  String get satellitesTrackEast => 'E';

  @override
  String get satellitesTrackWest => 'W';

  @override
  String satellitesPassDurationMinSec(int min, int sec) {
    return '${min}m ${sec}s';
  }

  @override
  String get targetTypeComet => 'Comet';

  @override
  String get targetTypeAsteroid => 'Asteroid';

  @override
  String get minorBodiesPageTitle => 'Comets & asteroids';

  @override
  String get minorBodiesEntryTitle => 'Comets & asteroids';

  @override
  String get minorBodiesEntrySubtitle =>
      'Local positions and estimated brightness from Minor Planet Center elements; pin targets to tonight\'s list.';

  @override
  String get minorBodiesEntryAction => 'View minor bodies';

  @override
  String get minorBodiesRefreshTooltip => 'Refresh MPC elements';

  @override
  String minorBodiesSourceAttribution(int comets, int asteroids) {
    return 'Elements: Minor Planet Center · $comets comets, $asteroids asteroids';
  }

  @override
  String minorBodiesUpdatedAt(String time) {
    return 'Updated $time';
  }

  @override
  String get minorBodiesBadgeCached => 'Cached';

  @override
  String get minorBodiesBadgeOfflineCache => 'Offline cache';

  @override
  String get minorBodiesBadgeRateLimited => 'Updated within 2 h';

  @override
  String minorBodiesStaleWarning(int days) {
    return 'Orbital elements are $days days old. Comet positions and brightness estimates may drift; refresh when online.';
  }

  @override
  String get minorBodiesFilterAll => 'All';

  @override
  String get minorBodiesFilterComets => 'Comets';

  @override
  String get minorBodiesFilterAsteroids => 'Asteroids';

  @override
  String minorBodiesFilterPinned(int count) {
    return 'In list ($count)';
  }

  @override
  String minorBodiesMagLimit(int mag) {
    return '≤ $mag mag';
  }

  @override
  String get minorBodiesAboveHorizonToggle => 'Above horizon tonight';

  @override
  String get minorBodiesLoadingElements =>
      'Downloading MPC orbital elements...';

  @override
  String get minorBodiesComputing =>
      'Computing tonight\'s positions and brightness...';

  @override
  String get minorBodiesOfflineEmptyTitle => 'No orbital elements cached';

  @override
  String get minorBodiesOfflineEmptyBody =>
      'Connect once to download Minor Planet Center comet and bright asteroid elements; ephemerides are then computed offline.';

  @override
  String get minorBodiesRetry => 'Try again';

  @override
  String get minorBodiesEmpty =>
      'No comets or asteroids match this filter tonight. Try raising the magnitude limit or showing targets below the horizon.';

  @override
  String get minorBodiesAddToList => 'Add to list';

  @override
  String get minorBodiesInList => 'In list';

  @override
  String get minorBodiesBelowHorizonBadge => 'Below horizon';

  @override
  String minorBodiesNearSunWarning(int deg) {
    return 'Within $deg° of the Sun. Never sweep near the Sun with unfiltered optics.';
  }

  @override
  String minorBodiesPeakSummary(int alt, String dir, String time) {
    return 'Peak $alt° $dir at $time';
  }

  @override
  String minorBodiesVisibleHours(String hours) {
    return '$hours h above 10°';
  }

  @override
  String get minorBodiesDetailRaDec => 'J2000 RA / Dec';

  @override
  String get minorBodiesDetailHelio => 'Sun dist (r)';

  @override
  String get minorBodiesDetailGeo => 'Earth dist (Δ)';

  @override
  String get minorBodiesDetailElongation => 'Elongation';

  @override
  String get minorBodiesDetailPhase => 'Phase angle';

  @override
  String get minorBodiesDetailEccentricity => 'Eccentricity (e)';

  @override
  String minorBodiesDetailAu(String au) {
    return '$au AU';
  }

  @override
  String minorBodiesDetailDeg(String deg) {
    return '$deg°';
  }

  @override
  String get bestNightsTitle => 'Best Nights';

  @override
  String get bestNightsOpenAction => 'Best nights';

  @override
  String get bestNightsRange7 => '7 nights';

  @override
  String get bestNightsRange14 => '14 nights';

  @override
  String get bestNightsTopPick => 'Best upcoming night';

  @override
  String get bestNightsWeightsNote =>
      'The score combines weather and lunar darkness; forecasts get less reliable further out, so the weather weight drops from 65% to 35%. Nights beyond the forecast use the Moon only.';

  @override
  String get bestNightsMoonOnlyNote =>
      'No weather forecast loaded. Showing lunar darkness scores only.';

  @override
  String get bestNightsMoonOnlyBadge => 'Moon only';

  @override
  String get bestNightsRatingExcellent => 'Excellent';

  @override
  String get bestNightsRatingGood => 'Good';

  @override
  String get bestNightsRatingFair => 'Fair';

  @override
  String get bestNightsRatingPoor => 'Poor';

  @override
  String get bestNightsRatingPolarDay => 'Midnight sun';

  @override
  String get bestNightsScoreLabel => 'Score';

  @override
  String get bestNightsMoonScoreLabel => 'Moon darkness';

  @override
  String get bestNightsWeatherScoreLabel => 'Weather';

  @override
  String get bestNightsMoonUpLabel => 'Moon up in dark window';

  @override
  String get bestNightsMoonIllumLabel => 'Moon illumination';

  @override
  String get bestNightsDarkWindowLabel => 'Dark window';

  @override
  String bestNightsClearHoursValue(String hours) {
    return '$hours h clear';
  }

  @override
  String bestNightsCloudValue(int pct) {
    return 'Cloud $pct%';
  }

  @override
  String get bestNightsOpenTonight => 'Open this night';

  @override
  String get bestNightsAllPolarDay =>
      'No dark window falls within this range at the current site.';

  @override
  String get bestNightsWeekdayMon => 'M';

  @override
  String get bestNightsWeekdayTue => 'T';

  @override
  String get bestNightsWeekdayWed => 'W';

  @override
  String get bestNightsWeekdayThu => 'T';

  @override
  String get bestNightsWeekdayFri => 'F';

  @override
  String get bestNightsWeekdaySat => 'S';

  @override
  String get bestNightsWeekdaySun => 'S';

  @override
  String get bestNightsWeatherWeightLabel => 'Weather weight';

  @override
  String bestNightsCellSemantics(String date, int score, String rating) {
    return '$date, score $score, $rating';
  }

  @override
  String get fovSimOpenButton => 'Field of view';

  @override
  String get fovSimTitle => 'Field of view';

  @override
  String get fovSimModeCamera => 'Camera';

  @override
  String get fovSimModeEyepiece => 'Eyepiece';

  @override
  String get fovSimNoOpticsHint =>
      'Add a telescope focal length and aperture in Equipment to match your gear. Missing values use a 400 mm focal length / 80 mm aperture reference.';

  @override
  String get fovSimNoCameraHint =>
      'No camera sensor is configured on the active equipment. Showing a full-frame (36×24 mm, 5.9 µm) reference sensor.';

  @override
  String get fovSimEyepieceLabel => 'Eyepiece';

  @override
  String get fovSimAfovLabel => 'Apparent FOV';

  @override
  String get fovSimRotationLabel => 'Rotation';

  @override
  String get fovSimRotateReset => '0°';

  @override
  String get fovSimRotate90 => '+90°';

  @override
  String get fovSimDragHint =>
      'Drag across the chart or adjust the slider to rotate the frame.';

  @override
  String get fovSimFovSizeLabel => 'Field size';

  @override
  String get fovSimMagnificationLabel => 'Magnification';

  @override
  String get fovSimImageScaleLabel => 'Image scale';

  @override
  String get fovSimSamplingLabel => 'Sampling';

  @override
  String get fovSimSamplingOptimal => 'Well matched';

  @override
  String get fovSimSamplingOversampled => 'Oversampled';

  @override
  String get fovSimSamplingUndersampled => 'Undersampled';

  @override
  String get fovSimFitsLabel => 'Target fit';

  @override
  String get fovSimFitsYes => 'Fits comfortably';

  @override
  String get fovSimFitsTight => 'Larger than frame';

  @override
  String get fovSimStarCountLabel => 'Catalog stars';

  @override
  String get fovSimLoadError =>
      'Could not load catalog stars. Showing the framing reticle without background stars.';

  @override
  String fovSimCanvasSemantics(String target, String deg, int stars) {
    return 'Field-of-view simulation centered on $target, rotated $deg degrees, showing $stars stars';
  }

  @override
  String get fovSimNorth => 'N';

  @override
  String get fovSimEast => 'E';

  @override
  String get starHopOpenButton => 'Star-hop';

  @override
  String get starHopTitle => 'Star-hop';

  @override
  String get starHopFinderLabel => 'Finder FOV';

  @override
  String get starHopPresetEyepiece => '1.5° Eyepiece';

  @override
  String get starHopPresetFinder => '5° Finder';

  @override
  String get starHopPresetBinocular => '7° Binocular';

  @override
  String get starHopShowCircles => 'Finder circles';

  @override
  String get starHopAnchorLabel => 'Starting star';

  @override
  String get starHopStepsLabel => 'Route';

  @override
  String starHopStepsValue(int count, String total, String direct) {
    return '$count hops · $total° total ($direct° direct)';
  }

  @override
  String get starHopStepsHeading => 'Step-by-step hops';

  @override
  String get starHopStepHint =>
      'Tap any step to highlight that leg and its finder circle on the chart. Directions are celestial: north points toward the celestial pole, east toward where stars rise.';

  @override
  String starHopLegDetail(
    String direction,
    String pa,
    String dist,
    String fields,
  ) {
    return 'Move $direction (PA $pa°) $dist° · ~$fields fields';
  }

  @override
  String starHopAnchorRelaxedNotice(String star, String mag) {
    return 'No star brighter than mag 3.5 lies nearby; starting from $star (mag $mag) instead.';
  }

  @override
  String starHopAnchorRelaxedAltitudeNotice(String star, String mag) {
    return 'Brighter stars nearby are too low at this time, so the route starts from $star (mag $mag), which is fainter but higher.';
  }

  @override
  String starHopAnchorLowNotice(String star, String alt) {
    return 'No bright starting star stands high enough around this time; $star is only $alt° up and may be blocked by terrain.';
  }

  @override
  String get starHopLoadError =>
      'Could not load catalog stars. Please try again later.';

  @override
  String get starHopNoRoute =>
      'Not enough catalog guide stars in this region to plan a star-hop route.';

  @override
  String get starHopLoading => 'Planning star-hop route…';

  @override
  String starHopCanvasSemantics(
    String anchor,
    String target,
    int steps,
    String total,
  ) {
    return 'Star-hop chart from $anchor to $target in $steps hops totaling $total degrees';
  }

  @override
  String get starHopCardinalN => 'N';

  @override
  String get starHopCardinalNE => 'NE';

  @override
  String get starHopCardinalE => 'E';

  @override
  String get starHopCardinalSE => 'SE';

  @override
  String get starHopCardinalS => 'S';

  @override
  String get starHopCardinalSW => 'SW';

  @override
  String get starHopCardinalW => 'W';

  @override
  String get starHopCardinalNW => 'NW';

  @override
  String get milkyWayEntryTitle => 'Milky Way Guide';

  @override
  String get milkyWayEntrySubtitle =>
      'Galactic core rise, transit, arch panoramas, and season overview';

  @override
  String get milkyWayPageTitle => 'Milky Way Guide';

  @override
  String get milkyWayLoading => 'Calculating galactic core and arch windows…';

  @override
  String get milkyWayPrevNight => 'Previous night';

  @override
  String get milkyWayNextNight => 'Next night';

  @override
  String get milkyWayRatingExcellent => 'Excellent';

  @override
  String get milkyWayRatingGood => 'Good';

  @override
  String get milkyWayRatingFair => 'Fair';

  @override
  String get milkyWayRatingPoor => 'Poor';

  @override
  String get milkyWayRatingNotVisible => 'Not visible';

  @override
  String get milkyWayPolarDayNotice =>
      'The Sun never sets on this date, so the Milky Way cannot be observed.';

  @override
  String get milkyWayNeverRisesNotice =>
      'At this latitude the galactic core stays below the horizon all year.';

  @override
  String get milkyWayCoreHeading => 'Galactic core (Sgr A*)';

  @override
  String get milkyWayCoreRiseLabel => 'Core rise';

  @override
  String get milkyWayCoreTransitLabel => 'Transit';

  @override
  String get milkyWayCoreSetLabel => 'Core set';

  @override
  String get milkyWayCoreWindowLabel => 'Dark-sky window';

  @override
  String get milkyWayCoreNoWindow =>
      'No dark-sky window above the horizon threshold';

  @override
  String milkyWayCoreDuration(int hours, int minutes) {
    return '$hours h $minutes m';
  }

  @override
  String get milkyWayMoonLabel => 'Moon at midnight';

  @override
  String get milkyWayMoonDownAllWindow =>
      'Moon below horizon throughout window';

  @override
  String milkyWayMoonUpDetail(int pct, int sep) {
    return 'Moon down $pct% of window · closest $sep° from core';
  }

  @override
  String milkyWayBortleWarning(int bortle) {
    return 'Bortle $bortle sky glow significantly reduces core contrast; darker skies are recommended.';
  }

  @override
  String get milkyWayChartHeading => 'Core altitude curve';

  @override
  String get milkyWayChartSemantics =>
      'Galactic core altitude curve across the night';

  @override
  String get milkyWayChartLegendCore => 'Core alt.';

  @override
  String get milkyWayChartLegendThreshold => '10° usable';

  @override
  String get milkyWayArchHeading => 'Milky Way arch panorama';

  @override
  String get milkyWayArchBestWindow => 'Best window';

  @override
  String get milkyWayArchPeakLabel => 'Best moment';

  @override
  String get milkyWayArchBandAltLabel => 'Band peak altitude';

  @override
  String get milkyWayArchCoreAltLabel => 'Core altitude & az.';

  @override
  String get milkyWayArchDirectionRising => 'Rising arch (east)';

  @override
  String get milkyWayArchDirectionSetting => 'Setting arch (west)';

  @override
  String get milkyWayArchScoreLabel => 'Suitability';

  @override
  String get milkyWayArchNone =>
      'No suitable arch window tonight. The band may be too high overhead, too low, washed out by moonlight, or blocked by your horizon.';

  @override
  String get milkyWaySeasonHeading => '12-month season overview';

  @override
  String get milkyWaySeasonHint =>
      'Each month is sampled near new moon. Tap a row to jump to that night.';

  @override
  String milkyWayMonthCoreHours(String hours) {
    return '$hours h';
  }

  @override
  String milkyWayAzFormat(String az, String dir) {
    return '$az° ($dir)';
  }

  @override
  String milkyWayAltFormat(String alt) {
    return '$alt°';
  }

  @override
  String get accountTitle => 'Account';

  @override
  String get accountSettingsEntryDesc =>
      'Optional account sign-in. Star Note works offline without an account.';

  @override
  String accountSettingsEntrySignedIn(String email) {
    return 'Signed in as $email';
  }

  @override
  String get accountSettingsEntryOffline =>
      'Offline mode (Firebase not set up)';

  @override
  String get accountStatusHeading => 'Account status';

  @override
  String get accountStatusOfflineTitle => 'Offline mode';

  @override
  String get accountStatusOfflineBody =>
      'Accounts and sync are optional and need your own free Firebase project. Without one, observing plans, solar safety tools, spectroscopy lists, journals, and exports all work offline.';

  @override
  String get accountStatusInvalidConfigTitle =>
      'Firebase settings could not be read';

  @override
  String get accountStatusInvalidConfigBody =>
      'The Firebase settings are invalid, so account features are temporarily disabled. All other features continue working offline.';

  @override
  String get accountStatusSignedOut => 'Not signed in. Sign in is optional.';

  @override
  String get accountStatusSignedIn => 'Signed in';

  @override
  String get accountOfflineRefreshPending =>
      'Offline — sign-in status will refresh automatically when back online.';

  @override
  String get accountSessionOnlyNotice =>
      'Local storage is unavailable for this session. Sign-in metadata will not persist after closing the app.';

  @override
  String get accountModeSignIn => 'Sign in';

  @override
  String get accountModeSignUp => 'Create account';

  @override
  String get accountEmailLabel => 'Email';

  @override
  String get accountEmailHint => 'observer@example.com';

  @override
  String get accountPasswordLabel => 'Password';

  @override
  String get accountPasswordHint => 'At least 6 characters';

  @override
  String get accountDisplayNameLabel => 'Display name (optional)';

  @override
  String get accountDisplayNameHint => 'Name shown on your profile';

  @override
  String get accountShowPasswordTooltip => 'Show password';

  @override
  String get accountHidePasswordTooltip => 'Hide password';

  @override
  String get accountSignInButton => 'Sign in';

  @override
  String get accountSignUpButton => 'Create account';

  @override
  String get accountForgotPasswordButton => 'Reset password';

  @override
  String get accountGoogleSignInButton => 'Sign in with Google';

  @override
  String get accountGoogleHint =>
      'Opens your system browser to complete sign-in.';

  @override
  String get accountGoogleWaiting =>
      'Browser sign-in opened. Complete sign-in there and return here.';

  @override
  String get accountGoogleCancelButton => 'Cancel';

  @override
  String get accountProfileHeading => 'Profile';

  @override
  String get accountProfileEmailLabel => 'Email';

  @override
  String get accountProfileNameLabel => 'Display name';

  @override
  String get accountProfileProviderLabel => 'Sign-in method';

  @override
  String get accountProviderPassword => 'Email and password';

  @override
  String get accountProviderGoogle => 'Google';

  @override
  String get accountSignOutButton => 'Sign out';

  @override
  String get accountSignOutDialogTitle => 'Sign out?';

  @override
  String get accountSignOutDialogBody =>
      'Sign-in tokens will be removed from this device\'s secure storage. Your local observing sites, equipment, and journal entries will stay on this device.';

  @override
  String get accountSignOutConfirm => 'Sign out';

  @override
  String get accountResetDialogTitle => 'Reset password';

  @override
  String get accountResetDialogBody =>
      'Enter your account email to receive a password reset link.';

  @override
  String get accountResetSendButton => 'Send reset email';

  @override
  String get accountSecurityNoteHeading => 'How credentials are stored';

  @override
  String get accountSecurityNoteBody =>
      'Passwords are never saved on this device. Sign-in tokens are stored only in the system secure storage (Windows Credential Manager or Android Keystore) and are cleared when you sign out. Sign-in and password reset send your email (and password) over HTTPS to Google Firebase Authentication; Star Note itself does not store passwords.';

  @override
  String get accountFeedbackSignedIn => 'Signed in.';

  @override
  String get accountFeedbackSignedUp => 'Account created and signed in.';

  @override
  String get accountFeedbackSignedOut =>
      'Signed out. Local data remains on this device.';

  @override
  String accountFeedbackResetSent(String email) {
    return 'Password reset email sent to $email.';
  }

  @override
  String get accountErrorNotConfigured =>
      'Set up Firebase to use account features.';

  @override
  String get accountErrorInvalidEmail => 'Enter a valid email address.';

  @override
  String get accountErrorWeakPassword =>
      'Password must be at least 6 characters.';

  @override
  String get accountErrorEmailInUse =>
      'An account with this email already exists.';

  @override
  String get accountErrorInvalidCredentials =>
      'Email or password is incorrect.';

  @override
  String get accountErrorUserDisabled => 'This account has been disabled.';

  @override
  String get accountErrorTooManyRequests =>
      'Too many attempts. Wait a moment and try again.';

  @override
  String get accountErrorSessionExpired =>
      'Your session expired. Sign in again to continue.';

  @override
  String get accountErrorNetwork =>
      'Network unavailable or request timed out. Check your connection and try again.';

  @override
  String get accountErrorCancelled => 'Sign-in was cancelled.';

  @override
  String get accountErrorOAuthNotConfigured => 'Google sign-in is not set up.';

  @override
  String get accountErrorOAuthFailed =>
      'Google sign-in could not be completed. Try again.';

  @override
  String get accountErrorStorage =>
      'Could not access system secure storage on this device.';

  @override
  String get accountErrorService =>
      'Authentication service returned an unexpected response. Try again later.';

  @override
  String get accountOAuthPageReceived =>
      'Sign-in received. You may close this tab and return to Star Note.';

  @override
  String get accountOAuthPageCancelled =>
      'Sign-in was cancelled. You may close this tab and return to Star Note.';

  @override
  String get accountOAuthPageFailed =>
      'Sign-in could not be completed. You may close this tab and return to Star Note.';

  @override
  String get accountOAuthPageVerificationFailed =>
      'Sign-in verification failed. Please retry from Star Note.';

  @override
  String get accountOAuthPageAlreadyCompleted =>
      'Sign-in has already completed. You may close this tab.';

  @override
  String get accountSyncHeading => 'Cloud sync';

  @override
  String get accountSyncStatusLabel => 'Sync status';

  @override
  String get accountSyncStatusSynced => 'Up to date';

  @override
  String get accountSyncStatusSyncing => 'Syncing…';

  @override
  String get accountSyncStatusPending => 'Changes waiting to sync';

  @override
  String get accountSyncStatusOfflineQueued =>
      'Offline · changes queued locally';

  @override
  String get accountSyncStatusBackoff =>
      'Temporarily paused · wait before retrying';

  @override
  String get accountSyncStatusNeedsMergeConfirmation =>
      'Confirmation needed before syncing';

  @override
  String get accountSyncStatusUnauthorized =>
      'Sign-in expired · sign in again to sync';

  @override
  String get accountSyncStatusError => 'Sync could not be completed';

  @override
  String get accountSyncStatusLocalOnly => 'Sync unavailable in this session';

  @override
  String get accountSyncSignedOutNotice =>
      'Cloud sync is paused while signed out. Your saved sites, equipment, and journal entries stay on this device.';

  @override
  String get accountSyncLastSyncedLabel => 'Last synced';

  @override
  String get accountSyncLastSyncedNever => 'Not synced yet';

  @override
  String get accountSyncPendingLabel => 'Pending changes';

  @override
  String get accountSyncPendingNone => 'None';

  @override
  String accountSyncPendingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting',
      one: '1 change waiting',
    );
    return '$_temp0';
  }

  @override
  String get accountSyncAutoHint =>
      'While signed in, sync runs automatically when the app starts, when you return to it, and about 30 seconds after a change.';

  @override
  String get accountSyncOfflineQueueHint =>
      'Changes are safely stored in your local database and will upload when you sync online.';

  @override
  String accountSyncRetryHint(String time) {
    return 'Will retry automatically around $time, or tap Sync now.';
  }

  @override
  String get accountSyncMergeWarning =>
      'This device has sites, equipment, and journal entries left from another account. Syncing will upload them to the currently signed-in account.';

  @override
  String get accountSyncMergeConfirmButton => 'Merge and sync';

  @override
  String get accountSyncMergeCancelButton => 'Not now';

  @override
  String accountSyncSummaryResult(int pulled, int pushed) {
    return 'Pulled $pulled · Pushed $pushed';
  }

  @override
  String get accountSyncSummaryUpToDate => 'Checked · already up to date';

  @override
  String get accountSyncNowButton => 'Sync now';

  @override
  String get accountSyncNowBusyButton => 'Syncing…';

  @override
  String get accountSyncErrorOffline =>
      'Could not reach the sync server. Your local changes remain queued safely.';

  @override
  String get accountSyncErrorRateLimited =>
      'Sync server rate limit reached. Wait a moment and try again.';

  @override
  String get accountSyncErrorUnauthorized =>
      'Your session could not be verified. Sign in again to resume syncing.';

  @override
  String get accountSyncErrorServer =>
      'The sync service returned an unexpected error. Try again later.';

  @override
  String get accountSyncErrorInvalidData =>
      'Some remote records could not be read cleanly. Local data was kept intact.';

  @override
  String get accountSyncPrivacyLabel => 'Location privacy';

  @override
  String accountSyncPrivacyFuzzed(String precision) {
    return 'Fuzzed to $precision before upload';
  }

  @override
  String get accountSyncPrivacyExact => 'Exact coordinates uploaded';

  @override
  String get accountSyncPrivacyManageButton => 'Privacy settings';

  @override
  String get accountSyncThumbnailsTitle => 'Sync journal photo thumbnails';

  @override
  String get accountSyncThumbnailsDesc =>
      'Off by default. Original photos stay on this device. When enabled, a small thumbnail (up to 64 KiB, with camera and GPS metadata removed) is uploaded instead.';

  @override
  String get accountSyncQuotaHeading => 'Free-tier quota note';

  @override
  String get accountSyncQuotaBody =>
      'Firebase Spark free plan provides 50,000 reads and 20,000 writes per day, plus 1 GiB of storage. Typical personal observing lists and logs use a tiny fraction; enabling thumbnails uses more reads and storage. If daily quota is reached, sync pauses until reset and local data stays intact.';

  @override
  String get firebaseSettingsEntryAction => 'Firebase settings';

  @override
  String get firebaseSettingsTitle => 'Firebase settings';

  @override
  String get firebaseSettingsIntro =>
      'Sign-in and sync run on a Firebase project you own. The free plan is enough for personal use and needs no credit card.';

  @override
  String get firebaseSettingsStatusNotSet => 'No project saved yet.';

  @override
  String firebaseSettingsStatusSaved(String projectId) {
    return 'Saved project: $projectId';
  }

  @override
  String get firebaseSettingsProjectIdLabel => 'Project ID';

  @override
  String get firebaseSettingsWebApiKeyLabel => 'Web API key';

  @override
  String get firebaseSettingsGoogleOptional =>
      'Optional: only needed for signing in with Google. Leave empty to use email sign-in.';

  @override
  String get firebaseSettingsClientIdLabel => 'Google client ID';

  @override
  String get firebaseSettingsClientSecretLabel => 'Google client secret';

  @override
  String get firebaseSettingsSaveAction => 'Save settings';

  @override
  String get firebaseSettingsDeleteAction => 'Delete settings';

  @override
  String get firebaseSettingsDeleteDialogTitle => 'Delete Firebase settings?';

  @override
  String get firebaseSettingsDeleteDialogBody =>
      'You will be signed out and sync will stop. Observing data on this device and in your Firebase project is kept.';

  @override
  String get firebaseSettingsFeedbackSaved =>
      'Saved. Restart Star Note to sign in.';

  @override
  String get firebaseSettingsFeedbackDeleted =>
      'Deleted. Restart Star Note to finish.';

  @override
  String get firebaseSettingsFeedbackInvalidProjectId =>
      'Check the project ID: lowercase letters, digits, and hyphens only, such as star-note-12345.';

  @override
  String get firebaseSettingsFeedbackInvalidWebApiKey =>
      'Enter the Web API key without spaces.';

  @override
  String get firebaseSettingsFeedbackInvalidGoogleClient =>
      'The Google client ID and secret cannot contain spaces.';

  @override
  String get firebaseSettingsFeedbackStorageError =>
      'The system secure storage rejected the change. Nothing was saved to a plain file.';

  @override
  String get firebaseSettingsFeedbackRulesCopied => 'Security rules copied.';

  @override
  String firebaseSettingsFeedbackLinkFailed(String url) {
    return 'Could not open the browser. Go to $url';
  }

  @override
  String get firebaseSettingsStepsHeading => 'Setting up a project';

  @override
  String get firebaseSettingsStepsBody =>
      '1. Open the Firebase console and create a project. Google Analytics is not needed.\n2. In Authentication, turn on Email/Password.\n3. Create a Firestore database in production mode, then paste the security rules into its Rules tab and publish.\n4. In Project settings, copy the project ID and Web API key into the fields above.';

  @override
  String get firebaseSettingsOpenConsoleAction => 'Open Firebase console';

  @override
  String get firebaseSettingsCopyRulesAction => 'Copy security rules';

  @override
  String get firebaseSettingsStorageNote =>
      'These values are kept only in this device\'s system secure storage. Enter them again on each device.';

  @override
  String get tonightCategoryDoubleStar => 'Doubles';

  @override
  String get tonightCategoryVariableStar => 'Variables';

  @override
  String get targetTypeDoubleStar => 'Double star';

  @override
  String get targetTypeVariableStar => 'Variable star';

  @override
  String get targetTypeVariableEstimated =>
      'Variable star (estimated brightness)';

  @override
  String get targetTypeDoubleEstimated => 'Double star (estimated brightness)';

  @override
  String targetCardSeparation(String value) {
    return '$value″ apart';
  }

  @override
  String get targetExpectDouble =>
      'Two stars side by side. Compare their brightness and colour.';

  @override
  String get targetExpectDoubleUnsplit =>
      'This setup cannot split the pair in typical seeing, so it shows as one star.';

  @override
  String get targetExpectVariable =>
      'Compare it with nearby stars of known brightness, then look again on a later night.';

  @override
  String variableEstimateValue(String magnitude) {
    return 'about $magnitude (estimated)';
  }

  @override
  String variableRangeValue(String brightest, String faintest) {
    return '$brightest to $faintest mag';
  }

  @override
  String get targetDetailDoubleHeading => 'Double star';

  @override
  String get targetDetailVariableHeading => 'Variable star';

  @override
  String get targetDetailSeparation => 'Separation';

  @override
  String get targetDetailPositionAngle => 'Position angle (N through E)';

  @override
  String get targetDetailPairMagnitudes => 'Magnitudes of the two';

  @override
  String get targetDetailMeasured => 'Measured in';

  @override
  String get targetDetailOtherPairs => 'Other components';

  @override
  String get targetDetailSplit => 'With this setup';

  @override
  String get targetDetailSplitYes => 'Can be split';

  @override
  String get targetDetailSplitNo => 'Too close to split';

  @override
  String get targetDetailSplitFaint =>
      'Wide enough, but the companion is not visible tonight';

  @override
  String get targetDetailVariableType => 'Variability type (VSX)';

  @override
  String get targetDetailPeriod => 'Period';

  @override
  String targetDetailPeriodDays(String days) {
    return '$days days';
  }

  @override
  String get targetDetailRange => 'Range';

  @override
  String get targetDetailTonight => 'Tonight';

  @override
  String get variableNoEstimate =>
      'Cannot be estimated from the catalogue data';

  @override
  String get variableEstimateCaveat =>
      'Estimated from the catalogued period. The real brightness and eclipse times can differ a lot, so do not treat this as a forecast.';

  @override
  String get doubleStarSource =>
      'Data: Washington Double Star Catalog (US Naval Observatory), via CDS VizieR.';

  @override
  String get variableStarSource =>
      'Data: AAVSO International Variable Star Index (VSX), via CDS VizieR.';

  @override
  String get privacySettingsEntryDescLocal =>
      'Location privacy when sharing, plain-language privacy notice, and imported lists.';

  @override
  String get privacyNoticeSitesBodyLocal =>
      'Shared observing lists omit site names and coordinates unless you opt in.';

  @override
  String get privacyNoticePhotosBodyLocal =>
      'Attached photos and sketches are copied into the app\'s private folder and are never uploaded.';

  @override
  String get privacyNoticeKeysTitleLocal => 'API key';

  @override
  String get privacyNoticeKeysBodyLocal =>
      'If you enable the AI observing guide, your Anthropic API key is stored only in the system\'s secure storage (Windows Credential Manager, Android Keystore) and is never written to settings or log files. It is sent only to api.anthropic.com when you use the guide or tidy a note.';

  @override
  String get privacyNoticeNetworkBodyLocal =>
      'Star Note includes no analytics, advertising, or tracking SDKs. Network requests happen only for features you use: Open-Meteo weather (optional toggle, coordinates rounded to 0.01°), Nominatim place search when you search, OpenStreetMap tiles when you open the map picker, NOAA, SDO and GONG solar feeds on the Solar tab, CelesTrak orbital elements when you open satellite passes, Minor Planet Center elements when you open comets and asteroids, optional update checks, and the optional Claude AI guide once you add your own key (api.anthropic.com; sends your question and tonight\'s summary with coordinates rounded to 0.01° and no site name; when you ask it to tidy a journal note: the note text, target name and observing conditions, without site, coordinates, photos or sketches). With system notifications turned on, reminders also check while the app is in use or (on Android) in the background: they download forecasts under the same weather setting and, if you have used the satellite page, refresh CelesTrak orbit data.';

  @override
  String get mapSkyGlowToggle => 'Light pollution layer';

  @override
  String get mapSkyGlowLegendTitle =>
      'Bortle class: the higher, the brighter the sky';

  @override
  String get mapSkyGlowNoData => 'No data';

  @override
  String get mapSkyGlowCredit =>
      'Light pollution: Falchi et al. (2016), CC BY-NC 4.0';

  @override
  String get mapSkyGlowFailed =>
      'The light pollution data could not be loaded.';

  @override
  String get aboutTitle => 'About and licences';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutIntro =>
      'Star Note is free and not for commercial use. It is built on the work below.';

  @override
  String get aboutPackageLicences => 'Licence texts for packages and fonts';

  @override
  String get aboutDataHeading => 'Data included in the app';

  @override
  String get aboutOnlineHeading => 'Online services';

  @override
  String get aboutSoftwareHeading => 'Code and fonts';

  @override
  String aboutLicence(String licence) {
    return 'Licence: $licence';
  }

  @override
  String get aboutLicenceNotStated =>
      'Licence: none on record. Credited here; see the provider for its terms.';

  @override
  String aboutLinkFailed(String url) {
    return 'Could not open the browser. Go to $url';
  }

  @override
  String get creditOpenNgc =>
      'Deep-sky catalogue (Messier, NGC, IC). Reformatted, filtered and given Chinese names; the result is shared under the same licence.';

  @override
  String get creditHyg =>
      'Bright stars and their spectral types. Reformatted, filtered and given Chinese names; shared under the same licence.';

  @override
  String get creditStellarium =>
      'Some Chinese star names, from the Chinese sky culture, converted to Traditional Chinese.';

  @override
  String get creditBsc => 'Corrections to the spectral types of 24 stars.';

  @override
  String get creditWds =>
      'Double stars, filtered from the catalogue maintained at the U.S. Naval Observatory. Used non-commercially.';

  @override
  String get creditVsx =>
      'Variable stars, filtered from the database operated at AAVSO. Used non-commercially.';

  @override
  String get creditVizier =>
      'This research has made use of the VizieR catalogue access tool, which supplied the double and variable star extracts.';

  @override
  String get creditSkyGlow =>
      'Light-pollution grid, reduced from 30 arc-seconds to 3 arc-minutes. Non-commercial use only.';

  @override
  String get creditTimeZoneBoundaries =>
      'Finds the time zone for coordinates. Boundaries are derived from OpenStreetMap, © OpenStreetMap contributors.';

  @override
  String get creditIana => 'Time zone and daylight saving rules.';

  @override
  String get creditImo => 'Meteor shower parameters.';

  @override
  String get creditHerschel =>
      'The object list behind the Herschel 400 progress. Taken from Wikipedia tables and the League\'s printed manual.';

  @override
  String get creditOsm =>
      'Map tiles in the map picker. © OpenStreetMap contributors.';

  @override
  String get creditNominatim =>
      'Place-name search. Place data © OpenStreetMap contributors.';

  @override
  String get creditOpenMeteo =>
      'Weather forecasts. Weather data by Open-Meteo.com.';

  @override
  String get creditNoaa => 'Sunspot regions and solar X-ray flares.';

  @override
  String get creditSdo => 'Reference images of the Sun.';

  @override
  String get creditGong => 'Hydrogen-alpha reference image of the Sun.';

  @override
  String get creditCelesTrak => 'Orbital elements for satellite passes.';

  @override
  String get creditMpc => 'Orbital elements of comets and asteroids.';

  @override
  String get creditClaude => 'The optional AI guide, with your own key.';

  @override
  String get creditAstronomyEngine =>
      'Positions of the Sun, Moon and planets, rise and set times.';

  @override
  String get creditSgp4 =>
      'Method for predicting satellite positions, reimplemented in this app.';

  @override
  String get creditFontFraunces => 'Headings in Latin script.';

  @override
  String get creditFontPlex => 'Body text and figures.';

  @override
  String get creditFontNotoSerif => 'Chinese headings.';

  @override
  String get jupiterMoonsHeading => 'Jupiter\'s moons';

  @override
  String get jupiterTimeLabel => 'Time shown';

  @override
  String get jupiterDiagramLabel =>
      'Diagram of Jupiter and its four large moons';

  @override
  String get jupiterOrientation =>
      'North up, east left, as in the sky seen by eye. A telescope may flip or mirror this.';

  @override
  String get jupiterMoonIo => 'Io';

  @override
  String get jupiterMoonEuropa => 'Europa';

  @override
  String get jupiterMoonGanymede => 'Ganymede';

  @override
  String get jupiterMoonCallisto => 'Callisto';

  @override
  String jupiterMoonEast(String radii) {
    return 'East $radii';
  }

  @override
  String jupiterMoonWest(String radii) {
    return 'West $radii';
  }

  @override
  String get jupiterMoonTransit => 'In front of the disc';

  @override
  String get jupiterMoonOcculted => 'Behind the disc, hidden';

  @override
  String get jupiterMoonEclipsed => 'In Jupiter\'s shadow, dark';

  @override
  String get jupiterRadiiNote =>
      'Distances are from Jupiter\'s centre, in Jupiter radii.';

  @override
  String get redSpotHeading => 'Great Red Spot at mid-disc';

  @override
  String redSpotTransit(int altitude) {
    return 'Jupiter $altitude° up';
  }

  @override
  String get redSpotNone =>
      'No crossing between sunset and sunrise while Jupiter is above the horizon.';

  @override
  String redSpotCaveat(int longitude, String date, String drift) {
    return 'Times are approximate and may be off by 10 minutes or more: the spot drifts. Based on System II longitude $longitude° measured on $date, drifting $drift° every 30 days. It can be seen for about 50 minutes either side.';
  }

  @override
  String redSpotStale(String date) {
    return 'No times shown: the spot\'s longitude in this version was measured on $date, too long before or after this night to be reliable.';
  }

  @override
  String get saturnRingsHeading => 'Saturn\'s rings';

  @override
  String get saturnTiltLabel => 'Tilt towards us';

  @override
  String get saturnFaceLabel => 'Face shown';

  @override
  String get saturnFaceNorth => 'North face';

  @override
  String get saturnFaceSouth => 'South face';

  @override
  String get saturnEdgeOn =>
      'Nearly edge-on: the rings show as a thin line or not at all.';

  @override
  String get moonFeaturesHeading => 'Landmarks near the terminator';

  @override
  String moonFeaturesTime(String time) {
    return 'For $time, when the Moon is highest in the dark sky.';
  }

  @override
  String get moonFeaturesMoonDown =>
      'The Moon does not rise 10° above the horizon in the dark tonight.';

  @override
  String get moonFeaturesNone =>
      'None of the listed landmarks is near the terminator tonight.';

  @override
  String moonFeatureSunrise(int altitude) {
    return 'Sun $altitude° up there, just after local sunrise';
  }

  @override
  String moonFeatureSunset(int altitude) {
    return 'Sun $altitude° up there, before local sunset';
  }

  @override
  String moonFeaturePlace(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'n': 'North part of the disc',
      's': 'South part of the disc',
      'e': 'East part of the disc',
      'w': 'West part of the disc',
      'ne': 'North-east part of the disc',
      'nw': 'North-west part of the disc',
      'se': 'South-east part of the disc',
      'sw': 'South-west part of the disc',
      'other': 'Middle of the disc',
    });
    return '$_temp0';
  }

  @override
  String get moonFeaturesOrientation =>
      'Directions are as seen by eye: north up, east left. A telescope may flip or mirror them. Low Sun means long shadows.';

  @override
  String get moonFeaturesSource =>
      'Names and coordinates: IAU/USGS Gazetteer of Planetary Nomenclature.';

  @override
  String get journalLogObservation => 'Log this observation';

  @override
  String get journalOpenLogged => 'Open the journal entry';

  @override
  String get journalSketchesHeading => 'Sketches';

  @override
  String get journalSketchesLocalNote =>
      'Sketches stay on this device and are not uploaded.';

  @override
  String get journalDrawSketch => 'Draw';

  @override
  String get journalAddSketchImage => 'Attach image';

  @override
  String get journalRemoveSketch => 'Remove sketch';

  @override
  String get journalSketchPickerTitle => 'Choose a sketch image';

  @override
  String get journalSketchTitle => 'Eyepiece sketch';

  @override
  String get journalSketchPen => 'Pen';

  @override
  String get journalSketchEraser => 'Eraser';

  @override
  String get journalSketchUndo => 'Undo';

  @override
  String get journalSketchDone => 'Keep sketch';

  @override
  String get journalSketchDiscardTitle => 'Discard this sketch?';

  @override
  String get journalSketchDiscardBody =>
      'The drawing has not been added to the entry.';

  @override
  String journalSketchCount(int count) {
    return '$count sketches';
  }

  @override
  String get journalTidyAction => 'Tidy note with AI';

  @override
  String get journalTidyNoKeyTitle => 'Add your Claude API key first';

  @override
  String get journalTidyNoKeyBody =>
      'Tidying uses your own Anthropic account. Create an API key at console.anthropic.com, then paste it into the AI settings. The key stays in this device’s secure storage, and requests are billed to your account.';

  @override
  String get journalTidyOpenSettings => 'Open AI settings';

  @override
  String get journalTidyDisclosureTitle => 'What will be sent';

  @override
  String get journalTidyDisclosureBody =>
      'Your note, the target name and the observing conditions below go to Anthropic (api.anthropic.com) using your API key, with instructions to tidy the note without adding anything. The site name, coordinates, equipment, photos and sketches are not sent. Anything you typed in the note is sent as written.';

  @override
  String get journalTidySend => 'Send';

  @override
  String get journalTidyTitle => 'Tidied note';

  @override
  String get journalTidyWorking => 'Waiting for Claude…';

  @override
  String get journalTidyOriginal => 'Your note';

  @override
  String get journalTidyResult => 'Tidied';

  @override
  String get journalTidyReview =>
      'Check it against your note. Nothing changes until you accept, and the entry still needs saving.';

  @override
  String get journalTidyAccept => 'Use tidied text';

  @override
  String get journalTidyKeep => 'Keep my note';

  @override
  String get journalTidyRetry => 'Try again';

  @override
  String journalTidyNewNumbers(String numbers) {
    return 'These numbers are not in your note: $numbers';
  }

  @override
  String get targetStoryHeading => 'Story';

  @override
  String get targetPhotoLabel => 'Reference photo';

  @override
  String get targetPhotoDeepSkyCaveat =>
      'A camera took this with a long exposure; your eye at the eyepiece sees much less, mostly without colour.';

  @override
  String get targetPhotoSolarCaveat =>
      'Taken by a camera on a spacecraft or telescope; at the eyepiece you see it much smaller, with far less detail.';

  @override
  String targetPhotoCredit(String author, String licence) {
    return 'Photo: $author · $licence (scaled down)';
  }

  @override
  String get photoCreditsTitle => 'Reference photo credits';

  @override
  String get photoCreditsIntro =>
      'Author, licence and source page of each photo. All photos were scaled down and re-encoded. Photos marked CC BY-SA, including these smaller copies, are shared alike: if you pass one on or adapt it, credit the author and use the same licence.';

  @override
  String get creditTargetPhotos =>
      'Reference photos of the Moon, planets and deep-sky objects. Each author and licence is listed under Reference photo credits; CC BY-SA photos are shared under the same licence.';

  @override
  String get tonightPickDate => 'Choose a date';

  @override
  String get tonightRangeButton => 'Observing hours';

  @override
  String tonightRangeActive(String range) {
    return 'Observing hours $range';
  }

  @override
  String get tonightRangeClear => 'Use the whole night';

  @override
  String get rangeDialogHelp =>
      'Only this part of the night is scored and scheduled. It may cross midnight.';

  @override
  String get rangeDialogStart => 'Start (HH:MM)';

  @override
  String get rangeDialogEnd => 'End (HH:MM)';

  @override
  String get rangeDialogInvalid =>
      'Enter times such as 20:00. The end must be at least 30 minutes after the start, without passing noon.';

  @override
  String get rangeDialogApply => 'Apply';

  @override
  String get rangeStatusDaylight =>
      'The Sun is up during all of these hours, so no night targets are listed. Choose a later time, or use the Sun page for daytime observing.';

  @override
  String get rangeStatusTwilight =>
      'The sky is not fully dark during these hours. Only the brighter targets are worth trying.';

  @override
  String get rangeStatusSkipped =>
      'The clocks change that night and these hours do not exist. The whole night is shown.';

  @override
  String get tonightListLimit => 'List length';

  @override
  String get tonightListLimitAll => 'All';

  @override
  String tonightTargetCountLimited(int shown, int total) {
    return '$shown of $total targets';
  }

  @override
  String get tonightSkyManual => 'set by you';

  @override
  String get siteSkyTitle => 'Light pollution';

  @override
  String get siteSkyHelp =>
      'Automatic uses the light-pollution map. Set your own if you know this sky better.';

  @override
  String get siteSkyAuto => 'Use automatic';

  @override
  String get siteSkyBortle => 'Bortle class';

  @override
  String get siteSkySqm => 'Meter reading';

  @override
  String get siteSkySqmField => 'mag/arcsec² (larger is darker)';

  @override
  String get siteSkySqmError =>
      'Enter a number between 10 and 23, for example 21.3.';

  @override
  String nlpTargetNoSite(String target) {
    return 'Set an observing location to open $target.';
  }

  @override
  String nlpTargetNotListed(String target) {
    return '$target is not in the list. Star Note lists deep-sky objects down to magnitude 12, bright stars, planets, and double and variable stars.';
  }

  @override
  String nlpTargetBelowHorizon(String target) {
    return '$target is not in the list: it stays below the horizon here during the hours planned.';
  }

  @override
  String get wizardSkip => 'Skip';

  @override
  String get scoreWeightPreference => 'Preferred types';

  @override
  String get scoreWeightPreferenceHelp =>
      'Raises the chosen types when they can be seen. 0 turns this off.';

  @override
  String get siteDiscardBody =>
      'The location you filled in has not been saved.';

  @override
  String get exposureHeading => 'Exposure starting points';

  @override
  String get exposureSingle => 'Single exposure';

  @override
  String get exposureFrames => 'Number of frames';

  @override
  String get exposureTotal => 'Total time';

  @override
  String get exposureUntracked => 'Longest without tracking';

  @override
  String exposureSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String exposureCount(int count) {
    return '$count';
  }

  @override
  String exposureMinutes(int minutes) {
    return 'about $minutes min';
  }

  @override
  String exposureBasis(String equipment, int bortle, String tracking) {
    return 'For $equipment · Bortle $bortle · $tracking';
  }

  @override
  String get exposureTrackingNone => 'no tracking';

  @override
  String get exposureTrackingEq => 'equatorial mount, unguided';

  @override
  String get exposureTrackingGuided => 'equatorial mount, guided';

  @override
  String get exposureLimitTrails => 'Longer and the stars become trails.';

  @override
  String get exposureLimitDrift =>
      'Longer and tracking error may show without guiding.';

  @override
  String get exposureLimitSky => 'Longer mostly brightens the sky background.';

  @override
  String get exposureLimitFilter =>
      'Your narrowband filter darkens the sky, so frames can be longer.';

  @override
  String get exposureSmartNote =>
      'If your telescope tracks by itself, as smart telescopes do, use its built-in exposure settings. If you have an equatorial mount, tick it under Equipment.';

  @override
  String get exposureStartingNote =>
      'These are starting points, not exact values. Take a test frame, check the stars and the histogram, then adjust.';

  @override
  String get exposureAddCamera =>
      'To get exposure suggestions, add a telescope or lens with its focal length and camera under Equipment.';

  @override
  String get exposureVideoNote =>
      'Planets and the Moon are imaged as video clips with very short frames, not long exposures. See the guide below.';

  @override
  String get exposureStarNote =>
      'A single bright star clips quickly. Start well below the limit and shorten until it is not a flat white disc.';

  @override
  String get exposureMilkyWayHeading => 'Wide-field exposure starting points';

  @override
  String exposureMilkyWayExample(String focal, String ratio) {
    return '$focal mm f/$ratio (example lens)';
  }

  @override
  String get targetDetailApparentDiameter => 'Apparent diameter';

  @override
  String get targetDetailPhaseLit => 'Phase (lit)';

  @override
  String get targetDetailMoonSeparation => 'From the Moon';

  @override
  String get targetDetailColour => 'Colour';

  @override
  String get targetDetailColourIndex => 'Colour index B−V';

  @override
  String get targetDetailColourContrast => 'Colour contrast';

  @override
  String get starColourBlue => 'blue';

  @override
  String get starColourBlueWhite => 'blue-white';

  @override
  String get starColourWhite => 'white';

  @override
  String get starColourYellowWhite => 'yellow-white';

  @override
  String get starColourYellow => 'yellow';

  @override
  String get starColourOrange => 'orange';

  @override
  String get starColourRed => 'orange-red';

  @override
  String starColourPair(String primary, String companion) {
    return '$primary and $companion';
  }

  @override
  String starColourPrimaryOnly(String colour) {
    return 'brighter star $colour; no catalogue colour for the other';
  }

  @override
  String get glossaryExplainHint => 'Explain this term';

  @override
  String get eventsDetailPartial => 'Partial only';

  @override
  String get eventsDetailDisappears => 'Disappears';

  @override
  String get eventsDetailReappears => 'Reappears';

  @override
  String get eventsDetailPlanetAltitude => 'Planet altitude (start / end)';

  @override
  String get eventsDaytimeOccultationWarning =>
      'Part of this happens with the Sun up. Do not point binoculars or a telescope anywhere near the Sun; only look for the planet from deep shade with the Sun hidden behind a building, and leave it if you are not sure.';

  @override
  String get marathonOrderTitle => 'Observing order';

  @override
  String get marathonOrderPreviousDay => 'Previous night';

  @override
  String get marathonOrderNextDay => 'Next night';

  @override
  String marathonOrderUseWindow(String date) {
    return 'Plan for the marathon window ($date)';
  }

  @override
  String marathonOrderDark(String start, String end) {
    return 'Dark sky $start to $end';
  }

  @override
  String get marathonOrderNoDark =>
      'The sky does not get properly dark on this night.';

  @override
  String marathonOrderCounts(int visible, int total, int logged) {
    return '$visible of $total reachable · $logged logged this night';
  }

  @override
  String get marathonOrderHow =>
      'Ordered by what drops out of sight first. Times are suggestions at 5° or more above your horizon; ticks come from your journal for this night.';

  @override
  String marathonOrderWindow(String start, String end) {
    return '$start–$end';
  }

  @override
  String get marathonOrderTwilight => 'bright twilight only, very hard';

  @override
  String get marathonOrderShort => 'short window';

  @override
  String get marathonOrderLatitude => 'never high enough from this latitude';

  @override
  String get marathonOrderNotTonight => 'not up while it is dark on this date';

  @override
  String get marathonOrderSeenBefore => 'logged before';

  @override
  String get marathonOrderLogged => 'Logged this night';

  @override
  String get marathonOrderHidden => 'Not visible on this night';

  @override
  String get remindersClearTomorrowTitle =>
      'Tomorrow night looks clear and moonless';

  @override
  String remindersClearTomorrowSummary(
    String cloud,
    String moon,
    String hours,
  ) {
    return 'Forecast: cloud $cloud% · Moon $moon% · ~$hours h clear. This is more than a day ahead and clouds often turn out differently, so check again tomorrow.';
  }

  @override
  String get displayKeepAwakeTitle => 'Keep screen on in red light';

  @override
  String get displayKeepAwakeNote =>
      'While red light is on and Star Note is in front, the screen does not turn off by itself. This uses more battery, so lock the phone or leave red light when you are done.';

  @override
  String get journalStreakMilestoneReached => 'Reached';

  @override
  String get keyboardHelpHeading => 'Keyboard';

  @override
  String get keyboardHelpMoveKeys => 'Tab, Shift+Tab';

  @override
  String get keyboardHelpMove => 'Move to the next or previous control';

  @override
  String get keyboardHelpActivateKeys => 'Enter, Space';

  @override
  String get keyboardHelpActivate => 'Press the outlined control';

  @override
  String get keyboardHelpBack => 'Close a window, or go back';

  @override
  String get keyboardHelpRedLight => 'Red light on or off';

  @override
  String get keyboardHelpNote =>
      'Ctrl+1 to Ctrl+4 work on the main screen. The Ctrl shortcuts do nothing while you are typing in a text field.';
}
