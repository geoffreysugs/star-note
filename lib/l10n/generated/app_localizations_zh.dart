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

  @override
  String get homeNoLocation => '尚未選擇地點';

  @override
  String get homeChooseLocation => '地點';

  @override
  String get locationsTitle => '地點';

  @override
  String get locationsAdd => '新增';

  @override
  String get locationsEmpty => '還沒有存任何地點。新增一個常去的觀測地，填上緯經度與海拔即可。';

  @override
  String get locationsInUse => '使用中';

  @override
  String get locationsEdit => '編輯';

  @override
  String get locationsSaveFailed => '地點沒有存成功，請再試一次。';

  @override
  String locationsSetAside(String path) {
    return '原本的地點檔讀不出來，已改名保留為 $path，清單從空白開始。';
  }

  @override
  String get locationsReadFailed =>
      '這次沒能打開已存的地點（檔案可能正被其他程式使用），原檔沒有更動。現在做的修改不會保存，重新開啟 App 再試一次。';

  @override
  String get locationsSessionOnly =>
      '這台裝置沒有提供 App 存資料的資料夾，現在新增的地點在關閉 App 後就會消失。';

  @override
  String locationsZoneReplaced(String names) {
    return '$names 存的時區不在這個版本的時區資料裡，暫時改用依經度推算的時區，請點「編輯」確認。';
  }

  @override
  String locationsZoneReplacedFromCoordinates(String entries) {
    return '原本存的時區不在這個版本的時區資料裡，已依座標更新（$entries），請點「編輯」確認。';
  }

  @override
  String locationsZoneUpdatedEntry(String name, String zone) {
    return '$name → $zone';
  }

  @override
  String get listSeparator => '、';

  @override
  String get siteNewTitle => '新增地點';

  @override
  String get siteEditTitle => '編輯地點';

  @override
  String get siteName => '名稱';

  @override
  String get siteNameHint => '例如：自家頂樓、合歡山武嶺';

  @override
  String get siteLatitude => '緯度';

  @override
  String get siteLongitude => '經度';

  @override
  String get siteCoordinateHelp => '可填小數（24.137）或度分秒（24°08′13″N）。南緯、西經為負。';

  @override
  String get siteElevation => '海拔（公尺）';

  @override
  String get siteTimeZone => '時區';

  @override
  String get siteTimeZoneAuto => '依座標判斷。';

  @override
  String get siteTimeZoneLoading => '正在讀取時區資料…';

  @override
  String get siteTimeZonePending => '填好座標後顯示。';

  @override
  String get siteTimeZoneManual => '手動指定時區';

  @override
  String get siteTimeZoneField => 'IANA 時區，如 Asia/Taipei';

  @override
  String get siteSave => '儲存';

  @override
  String get siteDelete => '刪除這個地點';

  @override
  String siteDeleteConfirm(String name) {
    return '刪除「$name」？';
  }

  @override
  String get siteDeleteBody => '刪除後無法復原。';

  @override
  String get siteDeleteAction => '刪除';

  @override
  String get dialogCancel => '取消';

  @override
  String get siteErrorName => '請填名稱。';

  @override
  String siteErrorNameLong(int max) {
    return '名稱最多 $max 個字。';
  }

  @override
  String get siteErrorLatitude => '看不懂這個緯度，範圍是 −90° 到 90°。';

  @override
  String get siteErrorLongitude => '看不懂這個經度，範圍是 −180° 到 180°。';

  @override
  String get siteErrorElevation => '海拔要在 −500 到 9000 公尺之間。';

  @override
  String get siteErrorTimeZone => '沒有這個時區。';

  @override
  String get placeSearchOpen => '用地名搜尋';

  @override
  String get placeSearchTitle => '搜尋地點';

  @override
  String get placeSearchField => '地名';

  @override
  String get placeSearchHint => '例：合歡山、Mauna Kea';

  @override
  String get placeSearchAction => '搜尋';

  @override
  String get placeSearchPrivacy =>
      '搜尋時會把你輸入的文字與介面語言送到 OpenStreetMap 的 Nominatim 服務，對方伺服器也會看到你的網路位址（IP）。打字時不會送出。';

  @override
  String get placeSearching => '搜尋中…';

  @override
  String get placeNoResults => '找不到。試試短一點的名稱，或加上縣市、國家。';

  @override
  String get placeErrorNetwork => '連不上搜尋服務。檢查網路後再試一次。';

  @override
  String get placeErrorRefused => '搜尋服務忙碌或拒絕了這次查詢，請過一分鐘再試。';

  @override
  String get placeErrorResponse => '搜尋服務回傳的內容無法解讀。';

  @override
  String get placeAttribution =>
      '地名資料 © OpenStreetMap 貢獻者，ODbL 授權；搜尋服務 Nominatim。';

  @override
  String get placeFilled => '已從 OpenStreetMap 填入座標。請核對，並自行填寫海拔。';

  @override
  String get mapPickOpen => '在地圖上點選';

  @override
  String get mapPickTitle => '在地圖上點選';

  @override
  String get mapPickPrivacy => '地圖圖磚取自 OpenStreetMap，對方伺服器會看到你的網路位址（IP）與檢視區域。';

  @override
  String get mapPickPrompt => '點擊地圖選擇觀測地點。';

  @override
  String get mapPickConfirm => '使用這個座標';

  @override
  String get mapTileAttribution => '地圖圖磚 © OpenStreetMap 貢獻者，ODbL 授權。';

  @override
  String get mapTileError => '部分地圖圖磚無法載入。你仍可直接點擊選擇座標，或返回手動輸入。';

  @override
  String get mapPicked => '已從地圖填入座標。請核對，並自行填寫海拔。';

  @override
  String get mapZoomIn => '放大';

  @override
  String get mapZoomOut => '縮小';

  @override
  String get mapRecenter => '移回已選位置';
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

  @override
  String get homeNoLocation => '尚未選擇地點';

  @override
  String get homeChooseLocation => '地點';

  @override
  String get locationsTitle => '地點';

  @override
  String get locationsAdd => '新增';

  @override
  String get locationsEmpty => '還沒有存任何地點。新增一個常去的觀測地，填上緯經度與海拔即可。';

  @override
  String get locationsInUse => '使用中';

  @override
  String get locationsEdit => '編輯';

  @override
  String get locationsSaveFailed => '地點沒有存成功，請再試一次。';

  @override
  String locationsSetAside(String path) {
    return '原本的地點檔讀不出來，已改名保留為 $path，清單從空白開始。';
  }

  @override
  String get locationsReadFailed =>
      '這次沒能打開已存的地點（檔案可能正被其他程式使用），原檔沒有更動。現在做的修改不會保存，重新開啟 App 再試一次。';

  @override
  String get locationsSessionOnly =>
      '這台裝置沒有提供 App 存資料的資料夾，現在新增的地點在關閉 App 後就會消失。';

  @override
  String locationsZoneReplaced(String names) {
    return '$names 存的時區不在這個版本的時區資料裡，暫時改用依經度推算的時區，請點「編輯」確認。';
  }

  @override
  String locationsZoneReplacedFromCoordinates(String entries) {
    return '原本存的時區不在這個版本的時區資料裡，已依座標更新（$entries），請點「編輯」確認。';
  }

  @override
  String locationsZoneUpdatedEntry(String name, String zone) {
    return '$name → $zone';
  }

  @override
  String get listSeparator => '、';

  @override
  String get siteNewTitle => '新增地點';

  @override
  String get siteEditTitle => '編輯地點';

  @override
  String get siteName => '名稱';

  @override
  String get siteNameHint => '例如：自家頂樓、合歡山武嶺';

  @override
  String get siteLatitude => '緯度';

  @override
  String get siteLongitude => '經度';

  @override
  String get siteCoordinateHelp => '可填小數（24.137）或度分秒（24°08′13″N）。南緯、西經為負。';

  @override
  String get siteElevation => '海拔（公尺）';

  @override
  String get siteTimeZone => '時區';

  @override
  String get siteTimeZoneAuto => '依座標判斷。';

  @override
  String get siteTimeZoneLoading => '正在讀取時區資料…';

  @override
  String get siteTimeZonePending => '填好座標後顯示。';

  @override
  String get siteTimeZoneManual => '手動指定時區';

  @override
  String get siteTimeZoneField => 'IANA 時區，如 Asia/Taipei';

  @override
  String get siteSave => '儲存';

  @override
  String get siteDelete => '刪除這個地點';

  @override
  String siteDeleteConfirm(String name) {
    return '刪除「$name」？';
  }

  @override
  String get siteDeleteBody => '刪除後無法復原。';

  @override
  String get siteDeleteAction => '刪除';

  @override
  String get dialogCancel => '取消';

  @override
  String get siteErrorName => '請填名稱。';

  @override
  String siteErrorNameLong(int max) {
    return '名稱最多 $max 個字。';
  }

  @override
  String get siteErrorLatitude => '看不懂這個緯度，範圍是 −90° 到 90°。';

  @override
  String get siteErrorLongitude => '看不懂這個經度，範圍是 −180° 到 180°。';

  @override
  String get siteErrorElevation => '海拔要在 −500 到 9000 公尺之間。';

  @override
  String get siteErrorTimeZone => '沒有這個時區。';

  @override
  String get placeSearchOpen => '用地名搜尋';

  @override
  String get placeSearchTitle => '搜尋地點';

  @override
  String get placeSearchField => '地名';

  @override
  String get placeSearchHint => '例：合歡山、Mauna Kea';

  @override
  String get placeSearchAction => '搜尋';

  @override
  String get placeSearchPrivacy =>
      '搜尋時會把你輸入的文字與介面語言送到 OpenStreetMap 的 Nominatim 服務，對方伺服器也會看到你的網路位址（IP）。打字時不會送出。';

  @override
  String get placeSearching => '搜尋中…';

  @override
  String get placeNoResults => '找不到。試試短一點的名稱，或加上縣市、國家。';

  @override
  String get placeErrorNetwork => '連不上搜尋服務。檢查網路後再試一次。';

  @override
  String get placeErrorRefused => '搜尋服務忙碌或拒絕了這次查詢，請過一分鐘再試。';

  @override
  String get placeErrorResponse => '搜尋服務回傳的內容無法解讀。';

  @override
  String get placeAttribution =>
      '地名資料 © OpenStreetMap 貢獻者，ODbL 授權；搜尋服務 Nominatim。';

  @override
  String get placeFilled => '已從 OpenStreetMap 填入座標。請核對，並自行填寫海拔。';

  @override
  String get mapPickOpen => '在地圖上點選';

  @override
  String get mapPickTitle => '在地圖上點選';

  @override
  String get mapPickPrivacy => '地圖圖磚取自 OpenStreetMap，對方伺服器會看到你的網路位址（IP）與檢視區域。';

  @override
  String get mapPickPrompt => '點擊地圖選擇觀測地點。';

  @override
  String get mapPickConfirm => '使用這個座標';

  @override
  String get mapTileAttribution => '地圖圖磚 © OpenStreetMap 貢獻者，ODbL 授權。';

  @override
  String get mapTileError => '部分地圖圖磚無法載入。你仍可直接點擊選擇座標，或返回手動輸入。';

  @override
  String get mapPicked => '已從地圖填入座標。請核對，並自行填寫海拔。';

  @override
  String get mapZoomIn => '放大';

  @override
  String get mapZoomOut => '縮小';

  @override
  String get mapRecenter => '移回已選位置';
}
