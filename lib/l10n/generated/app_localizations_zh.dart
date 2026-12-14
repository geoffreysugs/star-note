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
  String timelineSemanticsTitle(String start, String end) {
    return '夜間時間軸，$start 至 $end';
  }

  @override
  String timelineTrackVisible(String name, String windows) {
    return '$name：可見時段 $windows';
  }

  @override
  String timelineTrackScheduled(String name, String windows, String scheduled) {
    return '$name：可見 $windows，排定 $scheduled';
  }

  @override
  String timelineTrackNotVisible(String name) {
    return '$name：此時段內不可見';
  }

  @override
  String sparklineSemanticsPeak(String altitude) {
    return '高度曲線，最高 $altitude';
  }

  @override
  String sparklineSemanticsPeakAt(String altitude, String time) {
    return '高度曲線，$time 最高 $altitude';
  }

  @override
  String get sparklineSemanticsBelowHorizon => '整晚在地平線下';

  @override
  String locationsZoneReplacedFromCoordinates(String entries) {
    return '原本存的時區不在這個版本的時區資料裡，已依座標更新（$entries），請點「編輯」確認。';
  }

  @override
  String locationsZoneUpdatedEntry(String name, String zone) {
    return '$name → $zone';
  }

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

  @override
  String get homeNoEquipment => '尚未設定設備（預設裸眼）';

  @override
  String get homeChooseEquipment => '設備';

  @override
  String get homeOpenWizard => '設定精靈';

  @override
  String get equipmentTitle => '設備';

  @override
  String get equipmentAdd => '新增';

  @override
  String get equipmentWizardAction => '設定精靈';

  @override
  String get equipmentEmpty => '還沒有存任何設備檔。在新增設備或從常見器材挑選之前，評分會以裸眼計算。';

  @override
  String get equipmentInUse => '使用中';

  @override
  String get equipmentEdit => '編輯';

  @override
  String get equipmentSaveFailed => '設備沒有存成功，請再試一次。';

  @override
  String equipmentSetAside(String path) {
    return '原本的設備檔讀不出來，已改名保留為 $path，清單從空白開始。';
  }

  @override
  String get equipmentReadFailed =>
      '這次沒能打開已存的設備檔（檔案可能正被其他程式使用），原檔沒有更動。現在做的修改不會保存，重新開啟 App 再試一次。';

  @override
  String get equipmentSessionOnly =>
      '這台裝置沒有提供 App 存資料的資料夾，現在新增的設備在關閉 App 後就會消失。';

  @override
  String get equipmentNewTitle => '新增設備';

  @override
  String get equipmentEditTitle => '編輯設備';

  @override
  String get equipmentPresetsHeading => '常見器材';

  @override
  String get equipmentPresetFill => '從常見器材代入';

  @override
  String get equipmentPresetFilled => '已代入常見器材規格。若你的器材略有不同，可直接修改。';

  @override
  String get equipmentName => '名稱';

  @override
  String get equipmentNameHint => '例如：8 吋杜布森、10×50 雙筒';

  @override
  String get equipmentOpticsKind => '光學類型';

  @override
  String get opticsNakedEye => '裸眼';

  @override
  String get opticsBinoculars => '雙筒望遠鏡';

  @override
  String get opticsTelescope => '望遠鏡';

  @override
  String get equipmentAperture => '口徑（mm）';

  @override
  String get equipmentMagnification => '倍率（×）';

  @override
  String get equipmentFocalLength => '焦距（mm，選填）';

  @override
  String get equipmentEyepieces => '目鏡焦距（mm，逗號分隔，選填）';

  @override
  String get equipmentEyepiecesHint => '例如：25, 10, 6';

  @override
  String get equipmentCameraHeading => '相機（選填）';

  @override
  String get equipmentSensorWidth => '感光元件寬度（mm）';

  @override
  String get equipmentSensorHeight => '感光元件高度（mm）';

  @override
  String get equipmentPixelSize => '像素大小（µm）';

  @override
  String get equipmentMountHeading => '腳架與導星';

  @override
  String get equipmentEquatorialMount => '赤道儀追蹤';

  @override
  String get equipmentGuider => '自動導星';

  @override
  String get equipmentFiltersHeading => '濾鏡';

  @override
  String get equipmentSolarFiltersSubheading => '太陽濾鏡';

  @override
  String get equipmentSolarFilterWarning =>
      '僅在確實備妥合格、無破損、裝在物鏡前端（或專用太陽望遠鏡內建）的太陽濾鏡時才勾選。目鏡端的「太陽濾鏡」不安全，不算。沒有合格濾鏡時，切勿用望遠鏡、雙筒或尋星鏡看太陽。';

  @override
  String get equipmentNightFiltersSubheading => '夜空濾鏡';

  @override
  String get filterSolarWhiteLight => '白光太陽膜';

  @override
  String get filterSolarHAlpha => '太陽 H-alpha';

  @override
  String get filterSolarCaK => '太陽 Ca-K';

  @override
  String get filterLightPollution => '光害濾鏡（CLS / 寬頻）';

  @override
  String get filterUhc => 'UHC';

  @override
  String get filterOiii => 'OIII';

  @override
  String get filterDualBand => '雙窄頻（Hα + OIII）';

  @override
  String get filterHAlpha => 'H-alpha（深空）';

  @override
  String get filterSii => 'SII';

  @override
  String get equipmentSpectrographHeading => '光譜設備';

  @override
  String get spectrographNone => '無';

  @override
  String get spectrographGrating => '透射光柵（R ≈ 100）';

  @override
  String get spectrographHighRes => '狹縫光譜儀（R ≈ 1000+）';

  @override
  String get equipmentSummaryHeading => '光學摘要';

  @override
  String get equipmentGainLabel => '星等增益';

  @override
  String get equipmentFocalRatioLabel => '焦比';

  @override
  String get equipmentPowersLabel => '目鏡倍率';

  @override
  String get equipmentCameraFovLabel => '相機視野';

  @override
  String get equipmentSolarSafeTag => '太陽濾鏡';

  @override
  String get equipmentSave => '儲存';

  @override
  String get equipmentDelete => '刪除這組設備';

  @override
  String equipmentDeleteConfirm(String name) {
    return '刪除「$name」？';
  }

  @override
  String get equipmentDeleteBody => '刪除後無法復原。';

  @override
  String get equipmentDeleteAction => '刪除';

  @override
  String get equipmentErrorName => '請填名稱。';

  @override
  String equipmentErrorNameLong(int max) {
    return '名稱最多 $max 個字。';
  }

  @override
  String get equipmentErrorAperture => '口徑要在 7 到 2000 mm 之間。';

  @override
  String get equipmentErrorMagnification => '倍率要在 1 到 200 倍之間。';

  @override
  String get equipmentErrorFocalLength => '焦距要在 50 到 20000 mm 之間。';

  @override
  String get equipmentErrorEyepieces => '請填目鏡焦距（1–100 mm），多顆以逗號分隔。';

  @override
  String get equipmentErrorCameraIncomplete => '相機三個欄位請全部填寫，或全部留空。';

  @override
  String get equipmentErrorCameraSensor => '感光元件寬高要在 1 到 100 mm 之間。';

  @override
  String get equipmentErrorCameraPixel => '像素大小要在 0.5 到 50 µm 之間。';

  @override
  String get presetNakedEye => '裸眼';

  @override
  String get presetBino7x50 => '7×50 雙筒望遠鏡';

  @override
  String get presetBino10x50 => '10×50 雙筒望遠鏡';

  @override
  String get presetRefractor70 => '70mm f/10 折射鏡';

  @override
  String get presetRefractor80Ed => '80mm f/6 ED 折射鏡';

  @override
  String get presetRefractor102Ed => '102mm f/7 ED 折射鏡';

  @override
  String get presetNewtonian130 => '130mm f/5 牛頓反射鏡';

  @override
  String get presetDobsonian150 => '150mm f/8 杜布森（6 吋）';

  @override
  String get presetDobsonian200 => '200mm f/6 杜布森（8 吋）';

  @override
  String get presetSct203 => '203mm f/10 施密特-卡塞格林（8 吋）';

  @override
  String get presetDobsonian254 => '254mm f/4.7 杜布森（10 吋）';

  @override
  String get presetSmart50 => '50mm f/5 智慧望遠鏡';

  @override
  String get experienceHeading => '經驗程度';

  @override
  String get experienceBeginner => '新手模式';

  @override
  String get experienceBeginnerDesc => '用白話說明方位與高度、標示難度與關鍵時段。隨時可切換到進階模式。';

  @override
  String get experienceAdvanced => '進階模式';

  @override
  String get experienceAdvancedDesc => '顯示赤經赤緯、大氣質量、表面亮度、極限星等餘裕與完整評分參數。';

  @override
  String get wizardTitle => '設定精靈';

  @override
  String wizardStepCounter(int current, int total) {
    return '第 $current 步，共 $total 步';
  }

  @override
  String get wizardStepLocation => '地點';

  @override
  String get wizardStepLocationIntro => '先設定常去的觀測地點，讓升落時間、晨昏蒙影與光害估算對應你的天空。';

  @override
  String get wizardLocationCurrent => '目前使用的觀測地點';

  @override
  String get wizardLocationAdd => '新增地點';

  @override
  String get wizardLocationManage => '選擇或編輯地點';

  @override
  String get wizardStepEquipment => '設備';

  @override
  String get wizardStepEquipmentIntro => '從常見器材挑選一組開始，或自訂規格。清單會依口徑過濾掉實際看不到的目標。';

  @override
  String get wizardEquipmentCustom => '自訂設備';

  @override
  String get wizardStepExperience => '經驗程度';

  @override
  String get wizardStepExperienceIntro => '選擇觀測清單要呈現多少細節。兩種模式共用同一套計算，之後隨時能切換。';

  @override
  String get wizardBack => '上一步';

  @override
  String get wizardNext => '下一步';

  @override
  String get wizardFinish => '完成設定';

  @override
  String get tonightPrevNight => '前一晚';

  @override
  String get tonightNextNight => '下一晚';

  @override
  String get tonightJumpTonight => '今晚';

  @override
  String get tonightCalculating => '正在計算今晚天象…';

  @override
  String get tonightLoadFailed => '無法產生觀測清單，請確認地點設定後重試。';

  @override
  String get tonightRetry => '重試';

  @override
  String get tonightSetupPromptTitle => '先設定觀測地點即可開始';

  @override
  String get tonightSetupPromptBody =>
      '設定地點與器材後，觀星手帖就能計算晨昏蒙影、光害等級，並只列出你的設備看得到的目標。';

  @override
  String get tonightDefaultEquipment => '肉眼（預設）';

  @override
  String get tonightSummaryHeading => '今晚天況總結';

  @override
  String get tonightSuitabilityExcellent => '絕佳觀測夜';

  @override
  String get tonightSuitabilityGood => '條件良好';

  @override
  String get tonightSuitabilityFair => '尚可觀測';

  @override
  String get tonightSuitabilityPoor => '條件偏嚴苛';

  @override
  String get tonightSuitabilityDaylight => '極晝，無暗夜';

  @override
  String get tonightDarkWindow => '暗夜時段';

  @override
  String get tonightDarkWindowNone => '太陽不落';

  @override
  String get tonightMoonLabel => '月光';

  @override
  String tonightMoonWaxing(int pct) {
    return '$pct% 漸盈';
  }

  @override
  String tonightMoonWaning(int pct) {
    return '$pct% 漸虧';
  }

  @override
  String get tonightMoonBelowDark => '暗夜時段月亮在地平線下';

  @override
  String get tonightSkyLabel => '光害';

  @override
  String tonightSkyBortle(int bortle) {
    return '波特爾 $bortle 級';
  }

  @override
  String get tonightTopPicks => '今晚推薦';

  @override
  String get tonightTopPicksNone => '目前器材與天況下沒有達到可觀測門檻的目標。';

  @override
  String get tonightCategoryAll => '全部';

  @override
  String get tonightCategoryPlanet => '行星與月球';

  @override
  String get tonightCategoryGalaxy => '星系';

  @override
  String get tonightCategoryNebula => '星雲';

  @override
  String get tonightCategoryCluster => '星團';

  @override
  String get tonightCategoryStar => '亮星';

  @override
  String get tonightFilterVisibleOnly => '只看可見';

  @override
  String get tonightFilterShowAll => '含偏暗目標';

  @override
  String get tonightSortLabel => '排序';

  @override
  String get tonightSortSchedule => '建議順序';

  @override
  String get tonightSortScore => '可觀測度';

  @override
  String get tonightSortAltitude => '最高高度';

  @override
  String get tonightSortMagnitude => '亮度';

  @override
  String get tonightSortBestTime => '最佳時段';

  @override
  String tonightTargetCount(int count) {
    return '$count 個目標';
  }

  @override
  String get tonightEmptyFilter => '沒有符合條件的目標，可切換分類或顯示偏暗目標。';

  @override
  String tonightScheduledSlot(String window) {
    return '排程 $window';
  }

  @override
  String tonightBestAt(String time) {
    return '最佳 $time';
  }

  @override
  String tonightVisibleWindow(String window) {
    return '可見 $window';
  }

  @override
  String get tonightVisibleWindowSeparator => '、';

  @override
  String tonightVisibleWindowMore(String windows, int count) {
    return '$windows（+$count）';
  }

  @override
  String tonightBeginnerDirection(String direction, int fists) {
    return '往$direction，約 $fists 個拳頭高';
  }

  @override
  String tonightBeginnerHorizon(String direction) {
    return '在$direction低空，貼近地平線';
  }

  @override
  String tonightBeginnerOverhead(String direction) {
    return '接近天頂（$direction）';
  }

  @override
  String get tonightDifficultyEasy => '容易';

  @override
  String get tonightDifficultyModerate => '適中';

  @override
  String get tonightDifficultyHard => '進階';

  @override
  String get tonightDifficultyFaint => '過暗';

  @override
  String get tonightLimitingAltitude => '高度偏低';

  @override
  String get tonightLimitingTwilight => '暮光干擾';

  @override
  String get tonightLimitingMoonlight => '月光干擾';

  @override
  String get tonightLimitingSky => '光害限制';

  @override
  String get tonightLimitingAperture => '口徑不足';

  @override
  String get compassN => '北方';

  @override
  String get compassNE => '東北方';

  @override
  String get compassE => '東方';

  @override
  String get compassSE => '東南方';

  @override
  String get compassS => '南方';

  @override
  String get compassSW => '西南方';

  @override
  String get compassW => '西方';

  @override
  String get compassNW => '西北方';

  @override
  String get tonightAdvScore => '評分';

  @override
  String get tonightAdvMag => '星等';

  @override
  String get tonightAdvSb => '面亮度';

  @override
  String get tonightAdvAltAz => '高度 / 方位';

  @override
  String get tonightAdvAirmass => '大氣質量';

  @override
  String get tonightAdvMargin => '能見餘裕';

  @override
  String get tonightAdvSky => '天空亮度';

  @override
  String get tonightAdvRaDec => '赤經 / 赤緯';

  @override
  String get targetTypeGalaxy => '星系';

  @override
  String get targetTypeGalaxyPair => '星系對';

  @override
  String get targetTypeGalaxyGroup => '星系群';

  @override
  String get targetTypeOpenCluster => '疏散星團';

  @override
  String get targetTypeGlobularCluster => '球狀星團';

  @override
  String get targetTypePlanetaryNebula => '行星狀星雲';

  @override
  String get targetTypeEmissionNebula => '發射星雲';

  @override
  String get targetTypeReflectionNebula => '反射星雲';

  @override
  String get targetTypeSupernovaRemnant => '超新星殘骸';

  @override
  String get targetTypeDarkNebula => '暗星雲';

  @override
  String get targetTypeClusterNebula => '星團與星雲';

  @override
  String get targetTypeNebula => '星雲';

  @override
  String get targetTypeAsterism => '星群';

  @override
  String get targetTypeStar => '亮星';

  @override
  String get targetTypePlanet => '行星';

  @override
  String get targetTypeMoon => '月球';

  @override
  String get targetDetailNoteHeading => '觀測筆記';

  @override
  String get targetDetailTimelineHeading => '今晚可見時段與高度曲線';

  @override
  String get targetDetailRise => '升起';

  @override
  String get targetDetailTransit => '中天';

  @override
  String get targetDetailTransitOutside => '今晚不在夜間中天';

  @override
  String get targetDetailSet => '落下';

  @override
  String get targetDetailAlwaysUp => '整夜在地平線上';

  @override
  String get targetDetailVisibleWindows => '可見時段';

  @override
  String get targetDetailVisibleNone => '今晚未達可見門檻';

  @override
  String get targetDetailScheduled => '排定時段';

  @override
  String targetDetailScheduledDetail(String window, int minutes) {
    return '$window · 約 $minutes 分鐘';
  }

  @override
  String get targetDetailConditionsHeading => '觀測條件';

  @override
  String get targetDetailCatalogueHeading => '星表與天況數據';

  @override
  String get targetDetailDirection => '方位與仰角';

  @override
  String get targetDetailPeakAlt => '最高仰角';

  @override
  String get targetDetailDarkPeakAlt => '天黑後最高';

  @override
  String get targetDetailMagnitude => '視星等';

  @override
  String get targetDetailSurfaceBrightness => '平均面亮度';

  @override
  String get targetDetailAngularSize => '視大小';

  @override
  String get targetDetailSpectralType => '光譜型';

  @override
  String get targetDetailConstellation => '星座';

  @override
  String get targetDetailEquipment => '目前器材';

  @override
  String get targetDetailSiteSky => '地點與天空';

  @override
  String get targetDetailMoon => '今晚月況';

  @override
  String get targetDetailLimiting => '主要限制';

  @override
  String get targetDetailLimitingNone => '無明顯限制';

  @override
  String get targetDetailHourlyHeading => '逐時高度與評分';

  @override
  String get targetDetailColTime => '時間';

  @override
  String get targetDetailColAlt => '高度';

  @override
  String get targetDetailColAz => '方位';

  @override
  String get targetDetailColAirmass => '大氣質量';

  @override
  String get targetDetailColScore => '評分';

  @override
  String targetDetailPeakFists(String deg, int fists) {
    return '$deg（約 $fists 個拳頭高）';
  }

  @override
  String targetDetailSizeMoonCompare(String size, String ratio) {
    return '$size（約滿月直徑的 $ratio 倍）';
  }

  @override
  String targetNoteScheduled(String window, String peakAlt, String peakTime) {
    return '排定於 $window 觀測；約 $peakTime 達最高仰角 $peakAlt，此時穿過大氣最薄。';
  }

  @override
  String targetNoteScheduledDark(
    String window,
    String peakAlt,
    String peakTime,
  ) {
    return '排定於 $window 觀測；天黑後仰角最高的時刻是 $peakTime（$peakAlt）。';
  }

  @override
  String targetNoteBestTime(String bestTime, String peakAlt, String peakTime) {
    return '最佳時機在 $bestTime 前後，約 $peakTime 升至最高 $peakAlt。';
  }

  @override
  String targetNoteBestTimeDark(
    String bestTime,
    String peakAlt,
    String peakTime,
  ) {
    return '最佳時機在 $bestTime 前後；天黑後仰角最高的時刻是 $peakTime（$peakAlt）。';
  }

  @override
  String targetNoteFaint(String peakAlt, String peakTime) {
    return '約 $peakTime 達最高仰角 $peakAlt，但在目前器材與天況下仍偏暗。';
  }

  @override
  String targetNoteFaintDark(String peakAlt, String peakTime) {
    return '天黑後最高 $peakAlt（$peakTime），但在目前器材與天況下仍偏暗。';
  }

  @override
  String get targetExpectPlanet => '亮度充足，可嘗試中高倍率；待鏡筒散熱平衡後細節會更穩定。';

  @override
  String get targetExpectMoon => '明暗交界線附近的環形山陰影最立體，低倍可看完整月面。';

  @override
  String get targetExpectStar => '俐落的點光源，可留意星色差異，也很適合作為對焦與尋星參考。';

  @override
  String get targetExpectDsoEasy => '在目前器材下輪廓清楚，直視即可辨認核心與主要形狀。';

  @override
  String get targetExpectDsoModerate => '呈柔和微光，建議暗適應 15–20 分鐘並搭配餘光法觀察外圍。';

  @override
  String get targetExpectDsoHard => '接近目前器材極限，建議等到最高仰角、避開雜散光並用餘光法辨認。';

  @override
  String get targetExpectBelowLimit => '目前器材與光害條件下不易看見，需要更暗的夜空或更大口徑。';

  @override
  String get targetLimitExplainAltitude => '仰角偏低，星光穿過較厚大氣層而變暗、晃動較明顯。';

  @override
  String get targetLimitExplainTwilight => '目標較高時仍受晨昏暮光影響，背景天光偏亮。';

  @override
  String get targetLimitExplainMoonlight => '月光散射拉高了天空背景亮度，壓縮了暗弱細節的對比。';

  @override
  String get targetLimitExplainSky => '當地光害較強，會淹沒微弱的外圍輪廓。';

  @override
  String get targetLimitExplainAperture => '目標太暗，超出目前器材口徑能輕鬆看到的極限。';

  @override
  String targetCardSummary(String type, String peakAlt, String peakTime) {
    return '$type · $peakTime 達最高 $peakAlt';
  }

  @override
  String targetCardSummaryDark(String type, String peakAlt, String peakTime) {
    return '$type · 天黑後最高 $peakAlt（$peakTime）';
  }

  @override
  String targetCardSummarySize(
    String type,
    String size,
    String peakAlt,
    String peakTime,
  ) {
    return '$type · $size · $peakTime 達最高 $peakAlt';
  }

  @override
  String targetCardSummarySizeDark(
    String type,
    String size,
    String peakAlt,
    String peakTime,
  ) {
    return '$type · $size · 天黑後最高 $peakAlt（$peakTime）';
  }

  @override
  String get targetCardOpenTooltip => '檢視目標詳情';

  @override
  String get displayTitle => '顯示';

  @override
  String get displayRedLightToggleOn => '切換為紅光模式';

  @override
  String get displayRedLightToggleOff => '離開紅光模式';

  @override
  String get displayAppearanceHeading => '外觀';

  @override
  String get displayAppearanceNight => '夜間';

  @override
  String get displayAppearanceNightDesc => '暖白文字與近黑墨底，減少夜間眩光。';

  @override
  String get displayAppearanceDay => '白天（紙本）';

  @override
  String get displayAppearanceDayDesc => '紙色背景，適合日間在桌前規劃。';

  @override
  String get displayAppearanceRed => '紅光模式';

  @override
  String get displayAppearanceRedDesc => '純紅黑畫面，零綠藍光輸出，保護眼睛暗適應。';

  @override
  String get displayRedBrightnessHeading => '紅光亮度';

  @override
  String displayRedBrightnessValue(int percent) {
    return '$percent%';
  }

  @override
  String get displayRedBrightnessDarkSite => '暗空';

  @override
  String get displayRedBrightnessMedium => '適中';

  @override
  String get displayRedBrightnessFull => '最亮';

  @override
  String get displayRedLightNote =>
      '全畫面只保留紅光通道，地圖與圖片也會轉為單色紅光。若在目鏡旁仍覺得偏亮，可調低此滑桿或降低裝置螢幕亮度。';

  @override
  String get displayTextSizeHeading => '文字大小';

  @override
  String get displayTextSizeStandard => '標準';

  @override
  String get displayTextSizeStandardDesc => '預設星表密度（100%），並跟隨系統字級設定。';

  @override
  String get displayTextSizeLarge => '大字體';

  @override
  String get displayTextSizeLargeDesc => '觀測大字體模式（125%），暗處與稍遠距離更易閱讀。';

  @override
  String get displayTextSizeExtraLarge => '特大字體';

  @override
  String get displayTextSizeExtraLargeDesc => '目鏡旁高辨識度（145%）。';

  @override
  String get displayPreviewHeading => '預覽';

  @override
  String get displayPreviewName => '獵戶座大星雲';

  @override
  String get displayPreviewFigures => '22:40 · 61° · 4.0 等';

  @override
  String get displayPreviewNote => '22:40 前後升至最高 61°，核心可辨認四合星。';

  @override
  String get displayReadFailed => '無法讀取已存的顯示設定，這次的調整不會存檔，以免覆蓋原本的檔案。';

  @override
  String get displaySaveFailed => '顯示設定沒有存成功，請再試一次。';

  @override
  String get displaySessionOnly => '這台裝置沒有提供儲存資料夾，關閉 App 後顯示設定會回復預設。';

  @override
  String get gpsUseCurrent => '使用目前位置';

  @override
  String get gpsLocating => '正在定位…';

  @override
  String get gpsRationaleTitle => '定位權限說明';

  @override
  String get gpsRationaleBody =>
      '用來取得你目前的經緯度與海拔，讓星體仰角與晨昏時間符合你的所在地。座標只會保存在這台裝置上，不會上傳，也不會在背景讀取。';

  @override
  String get gpsRationaleContinue => '繼續';

  @override
  String get gpsPermissionDenied => '沒有取得定位權限。你可以再試一次，或改用手動輸入、地名搜尋，或在地圖上點選。';

  @override
  String get gpsPermissionPermanentlyDenied =>
      '定位權限已在系統設定中停用。你可以前往應用程式設定重新開啟，或改用手動輸入、地名搜尋，或在地圖上點選。';

  @override
  String get gpsOpenAppSettings => '開啟應用程式設定';

  @override
  String get gpsServiceDisabled => '這台裝置的定位服務目前關閉中。請到定位設定開啟後再試，或改用其他方式填入座標。';

  @override
  String get gpsOpenLocationSettings => '開啟定位設定';

  @override
  String get gpsTimeout => '在時間內沒有收到定位訊號。請到開闊處再試一次，或改用地名搜尋與地圖點選。';

  @override
  String get gpsUnavailable => '目前無法在這台裝置取得定位。請改用手動輸入、地名搜尋，或在地圖上點選。';

  @override
  String get gpsFilled => '已從 GPS 填入座標與海拔。請核對並為這個地點命名。';

  @override
  String get gpsFilledNoElevation => '已從 GPS 填入座標。這次沒有回傳海拔，若知道可自行補填。';

  @override
  String get gpsFilledApproximate => '已填入約略座標與海拔。若需要更準確的位置，可在地圖上微調。';

  @override
  String get gpsFilledApproximateNoElevation => '已填入約略座標。這次沒有回傳海拔，也可在地圖上微調位置。';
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
  String timelineSemanticsTitle(String start, String end) {
    return '夜間時間軸，$start 至 $end';
  }

  @override
  String timelineTrackVisible(String name, String windows) {
    return '$name：可見時段 $windows';
  }

  @override
  String timelineTrackScheduled(String name, String windows, String scheduled) {
    return '$name：可見 $windows，排定 $scheduled';
  }

  @override
  String timelineTrackNotVisible(String name) {
    return '$name：此時段內不可見';
  }

  @override
  String sparklineSemanticsPeak(String altitude) {
    return '高度曲線，最高 $altitude';
  }

  @override
  String sparklineSemanticsPeakAt(String altitude, String time) {
    return '高度曲線，$time 最高 $altitude';
  }

  @override
  String get sparklineSemanticsBelowHorizon => '整晚在地平線下';

  @override
  String locationsZoneReplacedFromCoordinates(String entries) {
    return '原本存的時區不在這個版本的時區資料裡，已依座標更新（$entries），請點「編輯」確認。';
  }

  @override
  String locationsZoneUpdatedEntry(String name, String zone) {
    return '$name → $zone';
  }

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

  @override
  String get homeNoEquipment => '尚未設定設備（預設裸眼）';

  @override
  String get homeChooseEquipment => '設備';

  @override
  String get homeOpenWizard => '設定精靈';

  @override
  String get equipmentTitle => '設備';

  @override
  String get equipmentAdd => '新增';

  @override
  String get equipmentWizardAction => '設定精靈';

  @override
  String get equipmentEmpty => '還沒有存任何設備檔。在新增設備或從常見器材挑選之前，評分會以裸眼計算。';

  @override
  String get equipmentInUse => '使用中';

  @override
  String get equipmentEdit => '編輯';

  @override
  String get equipmentSaveFailed => '設備沒有存成功，請再試一次。';

  @override
  String equipmentSetAside(String path) {
    return '原本的設備檔讀不出來，已改名保留為 $path，清單從空白開始。';
  }

  @override
  String get equipmentReadFailed =>
      '這次沒能打開已存的設備檔（檔案可能正被其他程式使用），原檔沒有更動。現在做的修改不會保存，重新開啟 App 再試一次。';

  @override
  String get equipmentSessionOnly =>
      '這台裝置沒有提供 App 存資料的資料夾，現在新增的設備在關閉 App 後就會消失。';

  @override
  String get equipmentNewTitle => '新增設備';

  @override
  String get equipmentEditTitle => '編輯設備';

  @override
  String get equipmentPresetsHeading => '常見器材';

  @override
  String get equipmentPresetFill => '從常見器材代入';

  @override
  String get equipmentPresetFilled => '已代入常見器材規格。若你的器材略有不同，可直接修改。';

  @override
  String get equipmentName => '名稱';

  @override
  String get equipmentNameHint => '例如：8 吋杜布森、10×50 雙筒';

  @override
  String get equipmentOpticsKind => '光學類型';

  @override
  String get opticsNakedEye => '裸眼';

  @override
  String get opticsBinoculars => '雙筒望遠鏡';

  @override
  String get opticsTelescope => '望遠鏡';

  @override
  String get equipmentAperture => '口徑（mm）';

  @override
  String get equipmentMagnification => '倍率（×）';

  @override
  String get equipmentFocalLength => '焦距（mm，選填）';

  @override
  String get equipmentEyepieces => '目鏡焦距（mm，逗號分隔，選填）';

  @override
  String get equipmentEyepiecesHint => '例如：25, 10, 6';

  @override
  String get equipmentCameraHeading => '相機（選填）';

  @override
  String get equipmentSensorWidth => '感光元件寬度（mm）';

  @override
  String get equipmentSensorHeight => '感光元件高度（mm）';

  @override
  String get equipmentPixelSize => '像素大小（µm）';

  @override
  String get equipmentMountHeading => '腳架與導星';

  @override
  String get equipmentEquatorialMount => '赤道儀追蹤';

  @override
  String get equipmentGuider => '自動導星';

  @override
  String get equipmentFiltersHeading => '濾鏡';

  @override
  String get equipmentSolarFiltersSubheading => '太陽濾鏡';

  @override
  String get equipmentSolarFilterWarning =>
      '僅在確實備妥合格、無破損、裝在物鏡前端（或專用太陽望遠鏡內建）的太陽濾鏡時才勾選。目鏡端的「太陽濾鏡」不安全，不算。沒有合格濾鏡時，切勿用望遠鏡、雙筒或尋星鏡看太陽。';

  @override
  String get equipmentNightFiltersSubheading => '夜空濾鏡';

  @override
  String get filterSolarWhiteLight => '白光太陽膜';

  @override
  String get filterSolarHAlpha => '太陽 H-alpha';

  @override
  String get filterSolarCaK => '太陽 Ca-K';

  @override
  String get filterLightPollution => '光害濾鏡（CLS / 寬頻）';

  @override
  String get filterUhc => 'UHC';

  @override
  String get filterOiii => 'OIII';

  @override
  String get filterDualBand => '雙窄頻（Hα + OIII）';

  @override
  String get filterHAlpha => 'H-alpha（深空）';

  @override
  String get filterSii => 'SII';

  @override
  String get equipmentSpectrographHeading => '光譜設備';

  @override
  String get spectrographNone => '無';

  @override
  String get spectrographGrating => '透射光柵（R ≈ 100）';

  @override
  String get spectrographHighRes => '狹縫光譜儀（R ≈ 1000+）';

  @override
  String get equipmentSummaryHeading => '光學摘要';

  @override
  String get equipmentGainLabel => '星等增益';

  @override
  String get equipmentFocalRatioLabel => '焦比';

  @override
  String get equipmentPowersLabel => '目鏡倍率';

  @override
  String get equipmentCameraFovLabel => '相機視野';

  @override
  String get equipmentSolarSafeTag => '太陽濾鏡';

  @override
  String get equipmentSave => '儲存';

  @override
  String get equipmentDelete => '刪除這組設備';

  @override
  String equipmentDeleteConfirm(String name) {
    return '刪除「$name」？';
  }

  @override
  String get equipmentDeleteBody => '刪除後無法復原。';

  @override
  String get equipmentDeleteAction => '刪除';

  @override
  String get equipmentErrorName => '請填名稱。';

  @override
  String equipmentErrorNameLong(int max) {
    return '名稱最多 $max 個字。';
  }

  @override
  String get equipmentErrorAperture => '口徑要在 7 到 2000 mm 之間。';

  @override
  String get equipmentErrorMagnification => '倍率要在 1 到 200 倍之間。';

  @override
  String get equipmentErrorFocalLength => '焦距要在 50 到 20000 mm 之間。';

  @override
  String get equipmentErrorEyepieces => '請填目鏡焦距（1–100 mm），多顆以逗號分隔。';

  @override
  String get equipmentErrorCameraIncomplete => '相機三個欄位請全部填寫，或全部留空。';

  @override
  String get equipmentErrorCameraSensor => '感光元件寬高要在 1 到 100 mm 之間。';

  @override
  String get equipmentErrorCameraPixel => '像素大小要在 0.5 到 50 µm 之間。';

  @override
  String get presetNakedEye => '裸眼';

  @override
  String get presetBino7x50 => '7×50 雙筒望遠鏡';

  @override
  String get presetBino10x50 => '10×50 雙筒望遠鏡';

  @override
  String get presetRefractor70 => '70mm f/10 折射鏡';

  @override
  String get presetRefractor80Ed => '80mm f/6 ED 折射鏡';

  @override
  String get presetRefractor102Ed => '102mm f/7 ED 折射鏡';

  @override
  String get presetNewtonian130 => '130mm f/5 牛頓反射鏡';

  @override
  String get presetDobsonian150 => '150mm f/8 杜布森（6 吋）';

  @override
  String get presetDobsonian200 => '200mm f/6 杜布森（8 吋）';

  @override
  String get presetSct203 => '203mm f/10 施密特-卡塞格林（8 吋）';

  @override
  String get presetDobsonian254 => '254mm f/4.7 杜布森（10 吋）';

  @override
  String get presetSmart50 => '50mm f/5 智慧望遠鏡';

  @override
  String get experienceHeading => '經驗程度';

  @override
  String get experienceBeginner => '新手模式';

  @override
  String get experienceBeginnerDesc => '用白話說明方位與高度、標示難度與關鍵時段。隨時可切換到進階模式。';

  @override
  String get experienceAdvanced => '進階模式';

  @override
  String get experienceAdvancedDesc => '顯示赤經赤緯、大氣質量、表面亮度、極限星等餘裕與完整評分參數。';

  @override
  String get wizardTitle => '設定精靈';

  @override
  String wizardStepCounter(int current, int total) {
    return '第 $current 步，共 $total 步';
  }

  @override
  String get wizardStepLocation => '地點';

  @override
  String get wizardStepLocationIntro => '先設定常去的觀測地點，讓升落時間、晨昏蒙影與光害估算對應你的天空。';

  @override
  String get wizardLocationCurrent => '目前使用的觀測地點';

  @override
  String get wizardLocationAdd => '新增地點';

  @override
  String get wizardLocationManage => '選擇或編輯地點';

  @override
  String get wizardStepEquipment => '設備';

  @override
  String get wizardStepEquipmentIntro => '從常見器材挑選一組開始，或自訂規格。清單會依口徑過濾掉實際看不到的目標。';

  @override
  String get wizardEquipmentCustom => '自訂設備';

  @override
  String get wizardStepExperience => '經驗程度';

  @override
  String get wizardStepExperienceIntro => '選擇觀測清單要呈現多少細節。兩種模式共用同一套計算，之後隨時能切換。';

  @override
  String get wizardBack => '上一步';

  @override
  String get wizardNext => '下一步';

  @override
  String get wizardFinish => '完成設定';

  @override
  String get tonightPrevNight => '前一晚';

  @override
  String get tonightNextNight => '下一晚';

  @override
  String get tonightJumpTonight => '今晚';

  @override
  String get tonightCalculating => '正在計算今晚天象…';

  @override
  String get tonightLoadFailed => '無法產生觀測清單，請確認地點設定後重試。';

  @override
  String get tonightRetry => '重試';

  @override
  String get tonightSetupPromptTitle => '先設定觀測地點即可開始';

  @override
  String get tonightSetupPromptBody =>
      '設定地點與器材後，觀星手帖就能計算晨昏蒙影、光害等級，並只列出你的設備看得到的目標。';

  @override
  String get tonightDefaultEquipment => '肉眼（預設）';

  @override
  String get tonightSummaryHeading => '今晚天況總結';

  @override
  String get tonightSuitabilityExcellent => '絕佳觀測夜';

  @override
  String get tonightSuitabilityGood => '條件良好';

  @override
  String get tonightSuitabilityFair => '尚可觀測';

  @override
  String get tonightSuitabilityPoor => '條件偏嚴苛';

  @override
  String get tonightSuitabilityDaylight => '極晝，無暗夜';

  @override
  String get tonightDarkWindow => '暗夜時段';

  @override
  String get tonightDarkWindowNone => '太陽不落';

  @override
  String get tonightMoonLabel => '月光';

  @override
  String tonightMoonWaxing(int pct) {
    return '$pct% 漸盈';
  }

  @override
  String tonightMoonWaning(int pct) {
    return '$pct% 漸虧';
  }

  @override
  String get tonightMoonBelowDark => '暗夜時段月亮在地平線下';

  @override
  String get tonightSkyLabel => '光害';

  @override
  String tonightSkyBortle(int bortle) {
    return '波特爾 $bortle 級';
  }

  @override
  String get tonightTopPicks => '今晚推薦';

  @override
  String get tonightTopPicksNone => '目前器材與天況下沒有達到可觀測門檻的目標。';

  @override
  String get tonightCategoryAll => '全部';

  @override
  String get tonightCategoryPlanet => '行星與月球';

  @override
  String get tonightCategoryGalaxy => '星系';

  @override
  String get tonightCategoryNebula => '星雲';

  @override
  String get tonightCategoryCluster => '星團';

  @override
  String get tonightCategoryStar => '亮星';

  @override
  String get tonightFilterVisibleOnly => '只看可見';

  @override
  String get tonightFilterShowAll => '含偏暗目標';

  @override
  String get tonightSortLabel => '排序';

  @override
  String get tonightSortSchedule => '建議順序';

  @override
  String get tonightSortScore => '可觀測度';

  @override
  String get tonightSortAltitude => '最高高度';

  @override
  String get tonightSortMagnitude => '亮度';

  @override
  String get tonightSortBestTime => '最佳時段';

  @override
  String tonightTargetCount(int count) {
    return '$count 個目標';
  }

  @override
  String get tonightEmptyFilter => '沒有符合條件的目標，可切換分類或顯示偏暗目標。';

  @override
  String tonightScheduledSlot(String window) {
    return '排程 $window';
  }

  @override
  String tonightBestAt(String time) {
    return '最佳 $time';
  }

  @override
  String tonightVisibleWindow(String window) {
    return '可見 $window';
  }

  @override
  String get tonightVisibleWindowSeparator => '、';

  @override
  String tonightVisibleWindowMore(String windows, int count) {
    return '$windows（+$count）';
  }

  @override
  String tonightBeginnerDirection(String direction, int fists) {
    return '往$direction，約 $fists 個拳頭高';
  }

  @override
  String tonightBeginnerHorizon(String direction) {
    return '在$direction低空，貼近地平線';
  }

  @override
  String tonightBeginnerOverhead(String direction) {
    return '接近天頂（$direction）';
  }

  @override
  String get tonightDifficultyEasy => '容易';

  @override
  String get tonightDifficultyModerate => '適中';

  @override
  String get tonightDifficultyHard => '進階';

  @override
  String get tonightDifficultyFaint => '過暗';

  @override
  String get tonightLimitingAltitude => '高度偏低';

  @override
  String get tonightLimitingTwilight => '暮光干擾';

  @override
  String get tonightLimitingMoonlight => '月光干擾';

  @override
  String get tonightLimitingSky => '光害限制';

  @override
  String get tonightLimitingAperture => '口徑不足';

  @override
  String get compassN => '北方';

  @override
  String get compassNE => '東北方';

  @override
  String get compassE => '東方';

  @override
  String get compassSE => '東南方';

  @override
  String get compassS => '南方';

  @override
  String get compassSW => '西南方';

  @override
  String get compassW => '西方';

  @override
  String get compassNW => '西北方';

  @override
  String get tonightAdvScore => '評分';

  @override
  String get tonightAdvMag => '星等';

  @override
  String get tonightAdvSb => '面亮度';

  @override
  String get tonightAdvAltAz => '高度 / 方位';

  @override
  String get tonightAdvAirmass => '大氣質量';

  @override
  String get tonightAdvMargin => '能見餘裕';

  @override
  String get tonightAdvSky => '天空亮度';

  @override
  String get tonightAdvRaDec => '赤經 / 赤緯';

  @override
  String get targetTypeGalaxy => '星系';

  @override
  String get targetTypeGalaxyPair => '星系對';

  @override
  String get targetTypeGalaxyGroup => '星系群';

  @override
  String get targetTypeOpenCluster => '疏散星團';

  @override
  String get targetTypeGlobularCluster => '球狀星團';

  @override
  String get targetTypePlanetaryNebula => '行星狀星雲';

  @override
  String get targetTypeEmissionNebula => '發射星雲';

  @override
  String get targetTypeReflectionNebula => '反射星雲';

  @override
  String get targetTypeSupernovaRemnant => '超新星殘骸';

  @override
  String get targetTypeDarkNebula => '暗星雲';

  @override
  String get targetTypeClusterNebula => '星團與星雲';

  @override
  String get targetTypeNebula => '星雲';

  @override
  String get targetTypeAsterism => '星群';

  @override
  String get targetTypeStar => '亮星';

  @override
  String get targetTypePlanet => '行星';

  @override
  String get targetTypeMoon => '月球';

  @override
  String get targetDetailNoteHeading => '觀測筆記';

  @override
  String get targetDetailTimelineHeading => '今晚可見時段與高度曲線';

  @override
  String get targetDetailRise => '升起';

  @override
  String get targetDetailTransit => '中天';

  @override
  String get targetDetailTransitOutside => '今晚不在夜間中天';

  @override
  String get targetDetailSet => '落下';

  @override
  String get targetDetailAlwaysUp => '整夜在地平線上';

  @override
  String get targetDetailVisibleWindows => '可見時段';

  @override
  String get targetDetailVisibleNone => '今晚未達可見門檻';

  @override
  String get targetDetailScheduled => '排定時段';

  @override
  String targetDetailScheduledDetail(String window, int minutes) {
    return '$window · 約 $minutes 分鐘';
  }

  @override
  String get targetDetailConditionsHeading => '觀測條件';

  @override
  String get targetDetailCatalogueHeading => '星表與天況數據';

  @override
  String get targetDetailDirection => '方位與仰角';

  @override
  String get targetDetailPeakAlt => '最高仰角';

  @override
  String get targetDetailDarkPeakAlt => '天黑後最高';

  @override
  String get targetDetailMagnitude => '視星等';

  @override
  String get targetDetailSurfaceBrightness => '平均面亮度';

  @override
  String get targetDetailAngularSize => '視大小';

  @override
  String get targetDetailSpectralType => '光譜型';

  @override
  String get targetDetailConstellation => '星座';

  @override
  String get targetDetailEquipment => '目前器材';

  @override
  String get targetDetailSiteSky => '地點與天空';

  @override
  String get targetDetailMoon => '今晚月況';

  @override
  String get targetDetailLimiting => '主要限制';

  @override
  String get targetDetailLimitingNone => '無明顯限制';

  @override
  String get targetDetailHourlyHeading => '逐時高度與評分';

  @override
  String get targetDetailColTime => '時間';

  @override
  String get targetDetailColAlt => '高度';

  @override
  String get targetDetailColAz => '方位';

  @override
  String get targetDetailColAirmass => '大氣質量';

  @override
  String get targetDetailColScore => '評分';

  @override
  String targetDetailPeakFists(String deg, int fists) {
    return '$deg（約 $fists 個拳頭高）';
  }

  @override
  String targetDetailSizeMoonCompare(String size, String ratio) {
    return '$size（約滿月直徑的 $ratio 倍）';
  }

  @override
  String targetNoteScheduled(String window, String peakAlt, String peakTime) {
    return '排定於 $window 觀測；約 $peakTime 達最高仰角 $peakAlt，此時穿過大氣最薄。';
  }

  @override
  String targetNoteScheduledDark(
    String window,
    String peakAlt,
    String peakTime,
  ) {
    return '排定於 $window 觀測；天黑後仰角最高的時刻是 $peakTime（$peakAlt）。';
  }

  @override
  String targetNoteBestTime(String bestTime, String peakAlt, String peakTime) {
    return '最佳時機在 $bestTime 前後，約 $peakTime 升至最高 $peakAlt。';
  }

  @override
  String targetNoteBestTimeDark(
    String bestTime,
    String peakAlt,
    String peakTime,
  ) {
    return '最佳時機在 $bestTime 前後；天黑後仰角最高的時刻是 $peakTime（$peakAlt）。';
  }

  @override
  String targetNoteFaint(String peakAlt, String peakTime) {
    return '約 $peakTime 達最高仰角 $peakAlt，但在目前器材與天況下仍偏暗。';
  }

  @override
  String targetNoteFaintDark(String peakAlt, String peakTime) {
    return '天黑後最高 $peakAlt（$peakTime），但在目前器材與天況下仍偏暗。';
  }

  @override
  String get targetExpectPlanet => '亮度充足，可嘗試中高倍率；待鏡筒散熱平衡後細節會更穩定。';

  @override
  String get targetExpectMoon => '明暗交界線附近的環形山陰影最立體，低倍可看完整月面。';

  @override
  String get targetExpectStar => '俐落的點光源，可留意星色差異，也很適合作為對焦與尋星參考。';

  @override
  String get targetExpectDsoEasy => '在目前器材下輪廓清楚，直視即可辨認核心與主要形狀。';

  @override
  String get targetExpectDsoModerate => '呈柔和微光，建議暗適應 15–20 分鐘並搭配餘光法觀察外圍。';

  @override
  String get targetExpectDsoHard => '接近目前器材極限，建議等到最高仰角、避開雜散光並用餘光法辨認。';

  @override
  String get targetExpectBelowLimit => '目前器材與光害條件下不易看見，需要更暗的夜空或更大口徑。';

  @override
  String get targetLimitExplainAltitude => '仰角偏低，星光穿過較厚大氣層而變暗、晃動較明顯。';

  @override
  String get targetLimitExplainTwilight => '目標較高時仍受晨昏暮光影響，背景天光偏亮。';

  @override
  String get targetLimitExplainMoonlight => '月光散射拉高了天空背景亮度，壓縮了暗弱細節的對比。';

  @override
  String get targetLimitExplainSky => '當地光害較強，會淹沒微弱的外圍輪廓。';

  @override
  String get targetLimitExplainAperture => '目標太暗，超出目前器材口徑能輕鬆看到的極限。';

  @override
  String targetCardSummary(String type, String peakAlt, String peakTime) {
    return '$type · $peakTime 達最高 $peakAlt';
  }

  @override
  String targetCardSummaryDark(String type, String peakAlt, String peakTime) {
    return '$type · 天黑後最高 $peakAlt（$peakTime）';
  }

  @override
  String targetCardSummarySize(
    String type,
    String size,
    String peakAlt,
    String peakTime,
  ) {
    return '$type · $size · $peakTime 達最高 $peakAlt';
  }

  @override
  String targetCardSummarySizeDark(
    String type,
    String size,
    String peakAlt,
    String peakTime,
  ) {
    return '$type · $size · 天黑後最高 $peakAlt（$peakTime）';
  }

  @override
  String get targetCardOpenTooltip => '檢視目標詳情';

  @override
  String get displayTitle => '顯示';

  @override
  String get displayRedLightToggleOn => '切換為紅光模式';

  @override
  String get displayRedLightToggleOff => '離開紅光模式';

  @override
  String get displayAppearanceHeading => '外觀';

  @override
  String get displayAppearanceNight => '夜間';

  @override
  String get displayAppearanceNightDesc => '暖白文字與近黑墨底，減少夜間眩光。';

  @override
  String get displayAppearanceDay => '白天（紙本）';

  @override
  String get displayAppearanceDayDesc => '紙色背景，適合日間在桌前規劃。';

  @override
  String get displayAppearanceRed => '紅光模式';

  @override
  String get displayAppearanceRedDesc => '純紅黑畫面，零綠藍光輸出，保護眼睛暗適應。';

  @override
  String get displayRedBrightnessHeading => '紅光亮度';

  @override
  String displayRedBrightnessValue(int percent) {
    return '$percent%';
  }

  @override
  String get displayRedBrightnessDarkSite => '暗空';

  @override
  String get displayRedBrightnessMedium => '適中';

  @override
  String get displayRedBrightnessFull => '最亮';

  @override
  String get displayRedLightNote =>
      '全畫面只保留紅光通道，地圖與圖片也會轉為單色紅光。若在目鏡旁仍覺得偏亮，可調低此滑桿或降低裝置螢幕亮度。';

  @override
  String get displayTextSizeHeading => '文字大小';

  @override
  String get displayTextSizeStandard => '標準';

  @override
  String get displayTextSizeStandardDesc => '預設星表密度（100%），並跟隨系統字級設定。';

  @override
  String get displayTextSizeLarge => '大字體';

  @override
  String get displayTextSizeLargeDesc => '觀測大字體模式（125%），暗處與稍遠距離更易閱讀。';

  @override
  String get displayTextSizeExtraLarge => '特大字體';

  @override
  String get displayTextSizeExtraLargeDesc => '目鏡旁高辨識度（145%）。';

  @override
  String get displayPreviewHeading => '預覽';

  @override
  String get displayPreviewName => '獵戶座大星雲';

  @override
  String get displayPreviewFigures => '22:40 · 61° · 4.0 等';

  @override
  String get displayPreviewNote => '22:40 前後升至最高 61°，核心可辨認四合星。';

  @override
  String get displayReadFailed => '無法讀取已存的顯示設定，這次的調整不會存檔，以免覆蓋原本的檔案。';

  @override
  String get displaySaveFailed => '顯示設定沒有存成功，請再試一次。';

  @override
  String get displaySessionOnly => '這台裝置沒有提供儲存資料夾，關閉 App 後顯示設定會回復預設。';

  @override
  String get gpsUseCurrent => '使用目前位置';

  @override
  String get gpsLocating => '正在定位…';

  @override
  String get gpsRationaleTitle => '定位權限說明';

  @override
  String get gpsRationaleBody =>
      '用來取得你目前的經緯度與海拔，讓星體仰角與晨昏時間符合你的所在地。座標只會保存在這台裝置上，不會上傳，也不會在背景讀取。';

  @override
  String get gpsRationaleContinue => '繼續';

  @override
  String get gpsPermissionDenied => '沒有取得定位權限。你可以再試一次，或改用手動輸入、地名搜尋，或在地圖上點選。';

  @override
  String get gpsPermissionPermanentlyDenied =>
      '定位權限已在系統設定中停用。你可以前往應用程式設定重新開啟，或改用手動輸入、地名搜尋，或在地圖上點選。';

  @override
  String get gpsOpenAppSettings => '開啟應用程式設定';

  @override
  String get gpsServiceDisabled => '這台裝置的定位服務目前關閉中。請到定位設定開啟後再試，或改用其他方式填入座標。';

  @override
  String get gpsOpenLocationSettings => '開啟定位設定';

  @override
  String get gpsTimeout => '在時間內沒有收到定位訊號。請到開闊處再試一次，或改用地名搜尋與地圖點選。';

  @override
  String get gpsUnavailable => '目前無法在這台裝置取得定位。請改用手動輸入、地名搜尋，或在地圖上點選。';

  @override
  String get gpsFilled => '已從 GPS 填入座標與海拔。請核對並為這個地點命名。';

  @override
  String get gpsFilledNoElevation => '已從 GPS 填入座標。這次沒有回傳海拔，若知道可自行補填。';

  @override
  String get gpsFilledApproximate => '已填入約略座標與海拔。若需要更準確的位置，可在地圖上微調。';

  @override
  String get gpsFilledApproximateNoElevation => '已填入約略座標。這次沒有回傳海拔，也可在地圖上微調位置。';
}
