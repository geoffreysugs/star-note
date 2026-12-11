// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => '觀星手帖';

  @override
  String get appSubtitle => '一本觀測筆記';

  @override
  String get languageSettingLabel => '語言';

  @override
  String get languageSystem => '跟隨系統';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTraditionalChinese => '繁體中文';

  @override
  String get ephemerisTitle => '星曆核對';

  @override
  String get ephemerisOpen => '星曆核對';

  @override
  String get ephemerisIntro =>
      '給審查者用的核對頁。輸入當地時間與地點，再拿數字和 Stellarium 或 JPL Horizons 對照。';

  @override
  String get ephemerisFieldDate => '日期（YYYY-MM-DD）';

  @override
  String get ephemerisFieldTime => '當地時間（HH:MM）';

  @override
  String get ephemerisFieldUtcOffset => 'UTC 時差（+8、−3:30）';

  @override
  String get ephemerisFieldLatitude => '緯度（°，北為正）';

  @override
  String get ephemerisFieldLongitude => '經度（°，東為正）';

  @override
  String get ephemerisFieldElevation => '海拔（公尺）';

  @override
  String get ephemerisFieldInvalid => '數值無法辨識';

  @override
  String get ephemerisCompute => '計算';

  @override
  String get ephemerisPresets => '測試地點';

  @override
  String get placeTaipei => '台北';

  @override
  String get placeSydney => '雪梨';

  @override
  String get placeTromso => '特羅姆瑟';

  @override
  String get ephemerisBodiesHeading => '太陽、月亮與行星';

  @override
  String get ephemerisBodiesNote =>
      '赤經赤緯為觀測地的當日視位置；高度已含大氣折射。升起、中天、落下是輸入時間之後的下一次。';

  @override
  String get colBody => '天體';

  @override
  String get colRa => '赤經';

  @override
  String get colDec => '赤緯';

  @override
  String get colAzimuth => '方位';

  @override
  String get colAltitude => '高度';

  @override
  String get colDistance => '距離 AU';

  @override
  String get colMagnitude => '星等';

  @override
  String get colIlluminated => '受光';

  @override
  String get colRise => '升起';

  @override
  String get colTransit => '中天';

  @override
  String get colSet => '落下';

  @override
  String get bodySun => '太陽';

  @override
  String get bodyMoon => '月亮';

  @override
  String get bodyMercury => '水星';

  @override
  String get bodyVenus => '金星';

  @override
  String get bodyMars => '火星';

  @override
  String get bodyJupiter => '木星';

  @override
  String get bodySaturn => '土星';

  @override
  String get bodyUranus => '天王星';

  @override
  String get bodyNeptune => '海王星';

  @override
  String get bodyPluto => '冥王星';

  @override
  String get ephemerisNightHeading => '這一夜';

  @override
  String get nightSunset => '日落';

  @override
  String get nightCivilDusk => '民用昏影終（−6°）';

  @override
  String get nightNauticalDusk => '航海昏影終（−12°）';

  @override
  String get nightAstronomicalDusk => '天文昏影終（−18°）';

  @override
  String get nightSolarMidnight => '太陽下中天';

  @override
  String get nightAstronomicalDawn => '天文晨光始（−18°）';

  @override
  String get nightNauticalDawn => '航海晨光始（−12°）';

  @override
  String get nightCivilDawn => '民用晨光始（−6°）';

  @override
  String get nightSunrise => '日出';

  @override
  String get nightSunLowest => '下中天時太陽高度';

  @override
  String get nightDarkness => '最暗程度';

  @override
  String get darknessAstronomical => '有完整天文夜';

  @override
  String get darknessNautical => '整夜航海曙暮光';

  @override
  String get darknessCivil => '整夜民用曙暮光';

  @override
  String get darknessBright => '整夜明亮（白夜）';

  @override
  String get darknessPolarDay => '太陽不落（極晝）';

  @override
  String get ephemerisMoonHeading => '月亮';

  @override
  String get moonPhaseAngle => '月相角（0 新月、180 滿月）';

  @override
  String get moonIlluminated => '受光比例';

  @override
  String get moonNextQuarter => '下一個主要月相';

  @override
  String get moonQuarterNew => '新月';

  @override
  String get moonQuarterFirst => '上弦';

  @override
  String get moonQuarterFull => '滿月';

  @override
  String get moonQuarterLast => '下弦';
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class AppLocalizationsZhTw extends AppLocalizationsZh {
  AppLocalizationsZhTw() : super('zh_TW');

  @override
  String get appTitle => '觀星手帖';

  @override
  String get appSubtitle => '一本觀測筆記';

  @override
  String get languageSettingLabel => '語言';

  @override
  String get languageSystem => '跟隨系統';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTraditionalChinese => '繁體中文';

  @override
  String get ephemerisTitle => '星曆核對';

  @override
  String get ephemerisOpen => '星曆核對';

  @override
  String get ephemerisIntro =>
      '給審查者用的核對頁。輸入當地時間與地點，再拿數字和 Stellarium 或 JPL Horizons 對照。';

  @override
  String get ephemerisFieldDate => '日期（YYYY-MM-DD）';

  @override
  String get ephemerisFieldTime => '當地時間（HH:MM）';

  @override
  String get ephemerisFieldUtcOffset => 'UTC 時差（+8、−3:30）';

  @override
  String get ephemerisFieldLatitude => '緯度（°，北為正）';

  @override
  String get ephemerisFieldLongitude => '經度（°，東為正）';

  @override
  String get ephemerisFieldElevation => '海拔（公尺）';

  @override
  String get ephemerisFieldInvalid => '數值無法辨識';

  @override
  String get ephemerisCompute => '計算';

  @override
  String get ephemerisPresets => '測試地點';

  @override
  String get placeTaipei => '台北';

  @override
  String get placeSydney => '雪梨';

  @override
  String get placeTromso => '特羅姆瑟';

  @override
  String get ephemerisBodiesHeading => '太陽、月亮與行星';

  @override
  String get ephemerisBodiesNote =>
      '赤經赤緯為觀測地的當日視位置；高度已含大氣折射。升起、中天、落下是輸入時間之後的下一次。';

  @override
  String get colBody => '天體';

  @override
  String get colRa => '赤經';

  @override
  String get colDec => '赤緯';

  @override
  String get colAzimuth => '方位';

  @override
  String get colAltitude => '高度';

  @override
  String get colDistance => '距離 AU';

  @override
  String get colMagnitude => '星等';

  @override
  String get colIlluminated => '受光';

  @override
  String get colRise => '升起';

  @override
  String get colTransit => '中天';

  @override
  String get colSet => '落下';

  @override
  String get bodySun => '太陽';

  @override
  String get bodyMoon => '月亮';

  @override
  String get bodyMercury => '水星';

  @override
  String get bodyVenus => '金星';

  @override
  String get bodyMars => '火星';

  @override
  String get bodyJupiter => '木星';

  @override
  String get bodySaturn => '土星';

  @override
  String get bodyUranus => '天王星';

  @override
  String get bodyNeptune => '海王星';

  @override
  String get bodyPluto => '冥王星';

  @override
  String get ephemerisNightHeading => '這一夜';

  @override
  String get nightSunset => '日落';

  @override
  String get nightCivilDusk => '民用昏影終（−6°）';

  @override
  String get nightNauticalDusk => '航海昏影終（−12°）';

  @override
  String get nightAstronomicalDusk => '天文昏影終（−18°）';

  @override
  String get nightSolarMidnight => '太陽下中天';

  @override
  String get nightAstronomicalDawn => '天文晨光始（−18°）';

  @override
  String get nightNauticalDawn => '航海晨光始（−12°）';

  @override
  String get nightCivilDawn => '民用晨光始（−6°）';

  @override
  String get nightSunrise => '日出';

  @override
  String get nightSunLowest => '下中天時太陽高度';

  @override
  String get nightDarkness => '最暗程度';

  @override
  String get darknessAstronomical => '有完整天文夜';

  @override
  String get darknessNautical => '整夜航海曙暮光';

  @override
  String get darknessCivil => '整夜民用曙暮光';

  @override
  String get darknessBright => '整夜明亮（白夜）';

  @override
  String get darknessPolarDay => '太陽不落（極晝）';

  @override
  String get ephemerisMoonHeading => '月亮';

  @override
  String get moonPhaseAngle => '月相角（0 新月、180 滿月）';

  @override
  String get moonIlluminated => '受光比例';

  @override
  String get moonNextQuarter => '下一個主要月相';

  @override
  String get moonQuarterNew => '新月';

  @override
  String get moonQuarterFirst => '上弦';

  @override
  String get moonQuarterFull => '滿月';

  @override
  String get moonQuarterLast => '下弦';
}
