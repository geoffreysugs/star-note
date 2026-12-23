// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Star Note';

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
      '設定地點與器材後，Star Note 就能計算晨昏蒙影、光害等級，並只列出你的設備看得到的目標。';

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
  String tonightTopPickSemantics(
    String designation,
    String name,
    String time,
    String score,
  ) {
    return '$designation $name，最佳時間 $time，評分 $score';
  }

  @override
  String get tonightCategoryAll => '全部';

  @override
  String get tonightCategoryPlanet => '行星與月球';

  @override
  String get tonightCategoryMinorBody => '彗星與小行星';

  @override
  String get tonightNearSunWarning => '靠近太陽：只在太陽位於地平線下時對準，清晨要在日出前停止，不可掃到太陽';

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
  String get tonightFilterHideLogged => '隱藏看過的';

  @override
  String tonightHiddenCount(int count) {
    return '已隱藏 $count 個看過的';
  }

  @override
  String tonightAllLoggedHidden(int count) {
    return '這份清單裡的目標都記在觀測日誌了（隱藏 $count 個）。';
  }

  @override
  String get tonightShowLogged => '顯示看過的目標';

  @override
  String get tonightTopPicksAllLogged => '隱藏看過的目標後，沒有其他推薦。';

  @override
  String get scoreWeightsButton => '評分權重';

  @override
  String get scoreWeightsCustomButton => '評分權重：已調整';

  @override
  String get scoreWeightsTitle => '評分權重';

  @override
  String get scoreWeightsIntro =>
      '1 是原本的算法，0 表示不考慮這一項，2 表示加倍重視。算起來看不到的目標，分數不會比原本高。新手模式一律用原本的分數。';

  @override
  String get scoreWeightsCustomNotice => '目前分數套用了你調整的權重。';

  @override
  String get scoreWeightAltitude => '高度與大氣厚度';

  @override
  String get scoreWeightAltitudeHelp => '目標位置偏低時扣多少分。';

  @override
  String get scoreWeightSky => '天空亮度';

  @override
  String get scoreWeightSkyHelp => '光害、月光與晨昏天光。';

  @override
  String get scoreWeightEquipment => '設備能力';

  @override
  String get scoreWeightEquipmentHelp => '在暗空下，你的設備看這個目標有多輕鬆。';

  @override
  String get scoreWeightWeather => '天氣';

  @override
  String get scoreWeightWeatherHelp => '雲量、透明度與視寧度。全天陰雲仍是 0 分。';

  @override
  String get scoreWeightDifficulty => '偏好好找的目標';

  @override
  String get scoreWeightDifficultyHelp => '降低勉強才看得到的目標分數；0 為關閉。';

  @override
  String get scoreWeightsReset => '恢復預設';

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
  String get tonightDifficultyFaint => '不易看見';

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
    return '約 $peakTime 達最高仰角 $peakAlt，但以目前的器材與天況不易看見。';
  }

  @override
  String targetNoteFaintDark(String peakAlt, String peakTime) {
    return '天黑後最高 $peakAlt（$peakTime），但以目前的器材與天況不易看見。';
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
  String get displayLanguageHeading => '語言';

  @override
  String get displayLanguageSystem => '跟隨裝置';

  @override
  String get displayLanguageSystemDesc => '裝置設為中文時顯示中文，其他語言顯示英文。';

  @override
  String get displayLanguageOwnName => '繁體中文';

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

  @override
  String get solarNavLabel => '太陽';

  @override
  String get solarPageTitle => '太陽觀測';

  @override
  String get solarSafetyNoticeHeading => '太陽觀測安全須知';

  @override
  String get solarSafetyNoticeLead =>
      '望遠鏡、雙筒、尋星鏡或相機鏡頭只要沒有合格的前端太陽濾鏡就對準太陽，一瞬間就可能造成永久性視力損傷。視網膜沒有痛覺，受傷當下不會感到疼痛。';

  @override
  String get solarSafetyRule1 =>
      '對準太陽前，必須在鏡筒最前端（物鏡端）裝上合格太陽濾鏡。目視觀測僅限 ND 5.0 白光太陽膜或玻璃濾鏡，或完整的太陽專用 Hα 系統。';

  @override
  String get solarSafetyRule2 =>
      '絕對不要使用旋在目鏡上的「SUN」太陽濾鏡、太陽眼鏡、燻黑玻璃、底片、光碟或來源不明的自製濾鏡。聚焦後的陽光可在數秒內震裂目鏡端濾鏡。';

  @override
  String get solarSafetyRule3 =>
      '每次使用前先在室內或背對太陽檢查濾鏡是否有針孔、刮痕、裂紋或固定不牢。發現任何破損請立即淘汰換新。';

  @override
  String get solarSafetyRule4 =>
      '拆下或蓋上尋星鏡、導星鏡與所有未加濾鏡的開口；對準太陽時改看鏡筒地面影子，不要沿鏡筒直視。';

  @override
  String get solarSafetyRule5 =>
      '望遠鏡對著太陽時不可無人看管，旁有孩童或圍觀者時更需全程看顧。夜間深空 Hα 濾鏡不是太陽濾鏡；Ca-K（393.4 nm）僅供相機拍攝，不可用於目視。';

  @override
  String get solarSafetyCheckboxLabel => '我已完整閱讀並理解上述太陽觀測安全規範。';

  @override
  String get solarSafetyConfirmButton => '確認並進入太陽觀測';

  @override
  String get solarSafetyOpenGuide => '閱讀完整太陽安全指南';

  @override
  String get solarSafetyGuideTitle => '太陽觀測安全指南';

  @override
  String get solarSafetyGuideLoadError => '無法載入離線太陽安全指南。';

  @override
  String get solarSafetySaveError => '這台裝置無法寫入確認紀錄，本次確認僅在這次開啟期間有效。';

  @override
  String get solarDaytimeHeading => '白天太陽高度與時段';

  @override
  String get solarDaylightNormal => '仰角條件良好';

  @override
  String get solarDaylightLowSun => '全日低仰角';

  @override
  String get solarDaylightPolarDay => '極晝';

  @override
  String get solarDaylightPolarNight => '極夜';

  @override
  String get solarMetricSunrise => '日出';

  @override
  String get solarMetricNoon => '中天';

  @override
  String get solarMetricSunset => '日落';

  @override
  String get solarMetricOptimal => '20° 以上較佳時段';

  @override
  String solarMetricPeakAlt(String alt) {
    return '最高 $alt';
  }

  @override
  String get solarMetricNoneToday => '今日無';

  @override
  String solarOptimalSummary(String duration) {
    return '太陽位於 20° 以上共 $duration，大氣色散較低、白晝視寧度較穩。';
  }

  @override
  String solarLowSunSummary(String alt) {
    return '今日最高仰角僅 $alt，未達 20° 門檻，大氣擾動會較明顯。';
  }

  @override
  String get solarPolarNightSummary => '太陽在整個當地日期內都位於地平線以下。';

  @override
  String get solarChartThresholdLabel => '20° 較佳線';

  @override
  String get solarFilterGateHeading => '太陽濾鏡與觀測項目';

  @override
  String get solarBlockedNoEquipmentTitle => '尚未設定設備檔';

  @override
  String get solarBlockedNoFilterTitle => '目前設備未設定合格太陽濾鏡';

  @override
  String get solarBlockedBody =>
      '在設備檔明確勾選合格太陽濾鏡（白光 ND 5.0、太陽 Hα 或太陽 Ca-K）之前，系統不會顯示望遠鏡太陽觀測建議。沒有濾鏡時，請改用針孔投影等間接方式，或瀏覽下方太空望遠鏡即時影像。';

  @override
  String get solarNightHAlphaWarning =>
      '你目前的設備勾選了夜間深空 Hα 濾鏡。這不是太陽濾鏡，會通過危險的熱能與強光，絕不可拿來對準太陽。';

  @override
  String get solarOpenEquipment => '前往設定設備';

  @override
  String get solarActiveFiltersLabel => '已設定的合格太陽濾鏡';

  @override
  String get solarImagingOnlyBadge => '僅供相機拍攝';

  @override
  String get solarImagingOnlyNote =>
      'Ca-K（393.4 nm）接近紫外波段，人眼幾乎無法感光，看起來很暗不代表安全。僅限接相機拍攝，請勿目視。';

  @override
  String get solarFeatureSunspots => '太陽黑子';

  @override
  String get solarFeatureSunspotsNote => '光球層活躍區中的暗本影與纖維狀半影結構。';

  @override
  String get solarFeatureFaculae => '光斑';

  @override
  String get solarFeatureFaculaeNote => '靠近太陽邊緣變暗區最容易辨識的明亮磁場斑塊。';

  @override
  String get solarFeatureGranulation => '米粒組織';

  @override
  String get solarFeatureGranulationNote => '遍布日面的細密對流胞，需清晨較穩定的視寧度與中倍率。';

  @override
  String get solarFeatureLimbDarkening => '邊緣變暗';

  @override
  String get solarFeatureLimbDarkeningNote => '光球層由日面中央向邊緣逐漸變暗的亮度分布。';

  @override
  String get solarFeatureProminences => '日珥';

  @override
  String get solarFeatureProminencesNote => '656.3 nm Hα 波段下突出日面邊緣的電漿環與柱狀結構。';

  @override
  String get solarFeatureFilaments => '暗條';

  @override
  String get solarFeatureFilamentsNote => '投影在色球層日面上的暗色帶狀日珥。';

  @override
  String get solarFeaturePlages => '譜斑';

  @override
  String get solarFeaturePlagesNote => '圍繞活躍黑子群的明亮色球層區域。';

  @override
  String get solarFeatureSpicules => '針狀體';

  @override
  String get solarFeatureSpiculesNote => '日面邊緣細密的垂直噴流，視寧度佳時以較高倍率可見。';

  @override
  String get solarFeatureFlares => '太陽耀斑';

  @override
  String get solarFeatureFlaresNote => '磁場結構複雜的活躍區內突然出現的局部增亮。';

  @override
  String get solarFeatureChromosphericNetwork => '色球層網絡';

  @override
  String get solarFeatureChromosphericNetworkNote =>
      '393.4 nm 低層色球網狀磁場結構，建議以黑白相機拍攝。';

  @override
  String get solarFeatureCalciumPlages => '鈣線譜斑';

  @override
  String get solarFeatureCalciumPlagesNote => '活躍區周圍高對比的明亮區域，僅供相機拍攝。';

  @override
  String get solarFeatureActiveRegionBrightening => '活躍區增亮';

  @override
  String get solarFeatureActiveRegionBrighteningNote =>
      '新興磁通量區域的緻密 Ca-K 增亮，僅供相機拍攝。';

  @override
  String get solarActivityHeading => '即時太陽活動';

  @override
  String get solarRefreshAction => '更新';

  @override
  String solarSourceLive(String time) {
    return '即時 · $time';
  }

  @override
  String solarSourceCached(String time) {
    return '快取 · $time';
  }

  @override
  String solarSourceStaleCache(String time) {
    return '離線 · 快取於 $time';
  }

  @override
  String get solarSourceUnavailable => '離線 · 尚無快取';

  @override
  String get solarActivityPartialNotice =>
      'NOAA SWPC 其中一項資料源暫時無法連線，目前顯示另一項可用資料。';

  @override
  String get solarActivityOfflineBody =>
      '目前無法連線至 NOAA SWPC，且本機尚無快取紀錄。連線後可更新黑子數、活躍區與 GOES X-ray 耀斑狀態。';

  @override
  String get solarMetricSunspotNumber => '相對黑子數';

  @override
  String get solarMetricTotalSpots => '黑子總數';

  @override
  String get solarMetricActiveRegions => '活躍區數';

  @override
  String get solarMetricLatestFlare => '最新 GOES 耀斑';

  @override
  String get solarNoRecentFlare => '近期無紀錄';

  @override
  String get solarRegionsTableHeading => 'NOAA 編號活躍區';

  @override
  String get solarRegionsEmpty => '目前日面沒有編號的活躍區。';

  @override
  String get solarColRegion => '編號';

  @override
  String get solarColLocation => '日面座標';

  @override
  String get solarColArea => '面積';

  @override
  String get solarColSpots => '黑子';

  @override
  String get solarColMagClass => '磁場型';

  @override
  String get solarColFlareProb => 'C / M / X';

  @override
  String get solarImageryHeading => 'SDO 與 GONG 參考影像';

  @override
  String get solarImageryChannelWhiteLight => '白光日面';

  @override
  String get solarImageryChannelHAlpha => 'GONG Hα';

  @override
  String get solarImageryChannelAia304 => 'AIA 304 Å';

  @override
  String get solarImageryChannelAia1600 => 'AIA 1600 Å';

  @override
  String get solarImageryChannelAia171 => 'AIA 171 Å';

  @override
  String get solarImageryChannelMagnetogram => '磁圖';

  @override
  String get solarImageryOfflineBody => '離線狀態且尚無快取影像。連線後點「更新」即可下載並快取。';

  @override
  String solarImageryAttribution(String observatory) {
    return '來源：$observatory';
  }

  @override
  String get solarEventsHeading => '近期太陽特殊事件';

  @override
  String get solarEventsLocalEclipses => '此地點可見日食';

  @override
  String get solarEventsGlobalEclipses => '全球日食';

  @override
  String get solarEventsTransits => '水星與金星凌日';

  @override
  String get solarEventsNoLocal => '未來 10 年內此地點沒有可見的日食。';

  @override
  String get solarEventsSafetyNote =>
      '日偏食、日環食與行星凌日全程都必須使用合格太陽濾鏡。日全食只有在全食階段（第二接觸到第三接觸之間）可以拿掉濾鏡，偏食階段一樣要加濾鏡；全食一結束、太陽露出第一道光之前就要裝回去。';

  @override
  String get solarEclipsePartial => '日偏食';

  @override
  String get solarEclipseAnnular => '日環食';

  @override
  String get solarEclipseTotal => '日全食';

  @override
  String solarEclipseObscuration(String percent, String alt) {
    return '遮蔽 $percent% · 食甚仰角 $alt';
  }

  @override
  String solarTransitTitle(String planet) {
    return '$planet凌日';
  }

  @override
  String solarTransitDetail(String time, String duration, String sep) {
    return '食甚 $time · 歷時 $duration · 最近角距 $sep';
  }

  @override
  String get solarNoSitePrompt => '請先選擇或新增觀測地點，才能計算白天太陽仰角與當地日食。';

  @override
  String get solarDateToday => '今天';

  @override
  String get solarDatePrev => '前一天';

  @override
  String get solarDateNext => '後一天';

  @override
  String solarDurationHm(int hours, int minutes) {
    return '$hours 小時 $minutes 分';
  }

  @override
  String solarDurationH(int hours) {
    return '$hours 小時';
  }

  @override
  String solarDurationM(int minutes) {
    return '$minutes 分';
  }

  @override
  String get spectrumNavLabel => '光譜';

  @override
  String get spectrumPageTitle => '光譜觀測';

  @override
  String get spectrumCalculating => '正在計算今晚的光譜清單…';

  @override
  String get spectrumCalculatingNight => '正在計算這一晚的光譜清單…';

  @override
  String get spectrumLoadFailed => '無法產生光譜清單，請檢查地點設定後再試。';

  @override
  String get spectrumNoSitePrompt => '請先選擇或新增觀測地點，才能規劃今晚的光譜目標與 A0V 校正標準星。';

  @override
  String get spectrumPolarDayNotice => '這一天太陽整天都在地平線上（永晝），沒有可以做恆星光譜的黑夜。';

  @override
  String get spectrumDefaultGratingTitle => '目前以入門透射光柵（R ≈ 100）預估';

  @override
  String get spectrumDefaultGratingBody =>
      '你目前的設備檔尚未設定光譜設備，系統暫以 Star Analyser 級透射光柵估算極限星等與星雲角徑門檻；前往設備設定指定光譜儀可取得準確清單。';

  @override
  String get spectrumDefaultGratingAndApertureBody =>
      '目前的設備檔尚未設定望遠鏡口徑與光譜儀，暫以 80 mm 口徑搭配入門透射光柵（R ≈ 100）預估。前往設備設定填入器材即可更新清單。';

  @override
  String get spectrumOpenEquipment => '前往設備設定';

  @override
  String get spectrumSummaryHeading => '光譜觀測極限';

  @override
  String get spectrumSummaryBeginnerNote =>
      '色散會把星光攤開到大量像素上，因此光譜極限星等會比目視或直接拍照亮上好幾個星等。';

  @override
  String get spectrumMetricSetup => '估算配置';

  @override
  String spectrumSetupValue(int aperture, String r) {
    return '$aperture mm · R ≈ $r';
  }

  @override
  String get spectrumMetricContinuumLimit => '連續譜極限';

  @override
  String get spectrumMetricEmissionLimit => '發射線極限';

  @override
  String get spectrumMetricTourCoverage => 'OBAFGKM';

  @override
  String spectrumTourCoverageValue(int count) {
    return '$count / 7';
  }

  @override
  String spectrumFilteredOutNote(int count) {
    return '已略過 $count 個未達 15°、超出極限或大於無狹縫光柵角徑上限的目錄目標。';
  }

  @override
  String get spectrumFilterAll => '全部';

  @override
  String get spectrumFilterTour => 'OBAFGKM';

  @override
  String get spectrumFilterSpecial => '特殊恆星';

  @override
  String get spectrumCategoryPlanet => '行星';

  @override
  String get spectrumCategoryMoonlight => '月光';

  @override
  String get spectrumFilterPlanets => '行星與月光';

  @override
  String get spectrumSectionPlanetsTitle => '行星與月光';

  @override
  String get spectrumSectionPlanetsSubtitle =>
      '這些都是反射的太陽光。這裡不列太陽本身：沒有合格的太陽濾鏡，絕對不要把光柵或光譜儀對著太陽。';

  @override
  String get spectrumNoteGasGiant =>
      '雲頂反射的太陽光。和類似太陽的光譜比較，找 619、727 nm 附近的甲烷吸收帶。727 nm 在本圖紅端邊緣，更強的 890 nm 在圖外。';

  @override
  String get spectrumNoteIceGiant =>
      '反射的太陽光被很深的甲烷帶吃掉一大段，紅光部分最明顯，所以這顆行星看起來偏藍綠。亮度低，曝光要拉長。';

  @override
  String get spectrumNoteMoonlight =>
      '月光是反射的太陽光，可以看到太陽的吸收線：Ca II、G 帶、Mg b、Na D。晚上就能安全地拍到太陽光譜。';

  @override
  String spectrumSkippedLow(String name) {
    return '$name：今晚天黑時高度不夠。';
  }

  @override
  String spectrumSkippedFaint(String name) {
    return '$name：對這套設備太暗。';
  }

  @override
  String spectrumSkippedLarge(String name) {
    return '$name：角直徑太大，無狹縫光柵拍不出光譜，需要狹縫光譜儀。';
  }

  @override
  String get spectrumFilterEmission => '發射線星雲';

  @override
  String get spectrumSectionTourTitle => 'OBAFGKM 光譜型巡禮';

  @override
  String get spectrumSectionTourSubtitle => '從高溫 O 型到低溫 M 型，各挑一顆今晚仰角佳且明亮的代表星。';

  @override
  String spectrumMissingClasses(String classes) {
    return '今晚沒有可觀測的代表星（仰角不到 15° 或超出設備極限）：$classes';
  }

  @override
  String get spectrumSectionSpecialTitle => '特殊光譜恆星';

  @override
  String get spectrumSectionSpecialSubtitle =>
      'Be 發射星、碳星 Swan 帶、Wolf-Rayet 寬發射線與 M 型星 TiO 帶。';

  @override
  String get spectrumSectionEmissionTitle => '發射線天體';

  @override
  String get spectrumSectionEmissionSubtitle => '能量集中在 [O III] 與氫巴耳末發射線的氣體星雲。';

  @override
  String get spectrumSectionEmpty => '這個分組今晚沒有符合仰角與設備極限的目標。';

  @override
  String get spectrumEmissionSlitlessNote =>
      '角徑大於 2′ 的延伸星雲在無狹縫光柵中會重疊成單色像；改用狹縫光譜儀（R ≈ 1000+）才會納入大型 H II 區。';

  @override
  String get spectrumCategoryTour => 'OBAFGKM 巡禮';

  @override
  String get spectrumCategoryBeStar => 'Be 星';

  @override
  String get spectrumCategoryCarbonStar => '碳星';

  @override
  String get spectrumCategoryWolfRayet => 'Wolf-Rayet 星';

  @override
  String get spectrumCategoryMType => 'M 型星';

  @override
  String get spectrumCategoryPlanetaryNebula => '行星狀星雲';

  @override
  String get spectrumCategoryHiiRegion => 'H II 區';

  @override
  String spectrumBestWindowLabel(String time, String alt) {
    return '最佳 $time · $alt';
  }

  @override
  String spectrumStandardShort(String name, String deltaAlt, String sep) {
    return 'A0V 標準星：$name · Δ仰角 $deltaAlt · 角距 $sep';
  }

  @override
  String spectrumStandardBeginnerShort(String name, String deltaAlt) {
    return 'A0V 校正星：$name（仰角相近，差 $deltaAlt）';
  }

  @override
  String get spectrumStandardNone => '此時段沒有高於 15° 的 A0V 標準星';

  @override
  String get spectrumDetailChartHeading => '參考光譜線圖（380–720 nm）';

  @override
  String get spectrumChartLegendAbsorption => '吸收線';

  @override
  String get spectrumChartLegendEmission => '發射線';

  @override
  String get spectrumChartLegendBand => '分子帶';

  @override
  String get spectrumChartLegendPCygni => 'P Cygni';

  @override
  String spectrumChartSemantics(int count) {
    return '380 至 720 奈米參考光譜線圖，標示 $count 條關鍵譜線。';
  }

  @override
  String get spectrumDetailStandardHeading => 'A0V 校正標準星';

  @override
  String get spectrumDetailStandardBeginnerTip =>
      '在拍攝目標前後，於相近仰角拍攝這顆 A0V 標準星，用來求取儀器響應曲線並扣除大氣消光。';

  @override
  String get spectrumDetailLinesHeading => '關鍵譜線一覽';

  @override
  String get spectrumColWavelength => '波長 (nm)';

  @override
  String get spectrumColFeature => '譜線';

  @override
  String get spectrumColType => '類型';

  @override
  String get spectrumColResolution => '解析力';

  @override
  String get spectrumResGrating => 'R ≈ 100';

  @override
  String get spectrumResHigh => 'R ≈ 1000+';

  @override
  String get spectrumDetailWindowHeading => '觀測時段';

  @override
  String get spectrumDetailBestTime => '最佳時刻';

  @override
  String get spectrumDetailPeakAlt => '黑夜最高仰角';

  @override
  String get spectrumDetailAirmass => '大氣質量';

  @override
  String get spectrumDetailLimit => '設備光譜極限';

  @override
  String get spectrumDetailMargin => '星等餘裕';

  @override
  String get spectrumDetailObservableSpans => '可觀測時段';

  @override
  String get spectrumDetailAltDiff => '仰角差';

  @override
  String get spectrumDetailAirmassDiff => '大氣質量差';

  @override
  String get spectrumDetailSeparation => '天球角距';

  @override
  String get spectrumNoteClassO =>
      '極高溫藍星，連續譜往紫端急升；可留意中性與電離氦線（He I、He II）搭配較弱的巴耳末線。';

  @override
  String get spectrumNoteClassB => '高溫藍白星，同時呈現氫巴耳末吸收線與 447、588 nm 的 He I 吸收線。';

  @override
  String get spectrumNoteClassA => '氫巴耳末吸收線（Hα 到 Hδ）最為深銳，非常適合用來幫光柵對焦與做波長校正。';

  @override
  String get spectrumNoteClassF =>
      '巴耳末線開始變淺，紫端的電離鈣線（Ca II H、K）與 CH G-band 逐漸浮現。';

  @override
  String get spectrumNoteClassG =>
      '類太陽型光譜，Ca II H、K、430 nm G-band、Mg b 三重線與 Na D 雙線都相當清楚。';

  @override
  String get spectrumNoteClassK =>
      '偏低溫橘星，中性金屬線（Ca I 423 nm、Mg b、Na D）顯著，連續譜偏向紅端。';

  @override
  String get spectrumNoteClassM => '低溫紅巨星或超巨星，寬闊的 TiO 分子吸收帶讓光譜呈現明顯的鋸齒階梯狀。';

  @override
  String get spectrumNoteBeStar =>
      '高速自轉並帶有氣體盤的 B 型星，重點觀察 656.3 nm 的 Hα 高出連續譜呈發射線。';

  @override
  String get spectrumNotePCygni =>
      '具強烈星風的亮藍變星，Hα 與 Hβ 呈現經典的 P Cygni 輪廓：藍移吸收緊鄰紅移發射。';

  @override
  String get spectrumNoteCarbonStar =>
      '低溫富碳巨星，474、517 與 564 nm 的 C₂ Swan 分子帶在偏紅連續譜上切出深凹槽。';

  @override
  String get spectrumNoteWolfRayet => '演化晚期大質量恆星，高速星風在氦、碳（WC）或氮（WN）波段形成極寬的發射帶。';

  @override
  String get spectrumNotePlanetaryNebula =>
      '緻密電離氣殼，幾乎所有能量集中在 [O III] 500.7/495.9 nm 與巴耳末發射線上，連續譜極弱。';

  @override
  String get spectrumNoteHiiRegion =>
      '延伸恆星形成區，以 Hα、[O III] 與 Hβ 發射線為主，需搭配狹縫光譜儀才能取得乾淨的一維光譜。';

  @override
  String get updateSectionHeading => '關於與版本檢查';

  @override
  String get updateCurrentVersionLabel => '目前版本';

  @override
  String get updateStatusUnconfigured => '尚未設定版本檢查網址，所以不會檢查更新。';

  @override
  String get updateStatusIdle => '尚未檢查更新。';

  @override
  String get updateStatusChecking => '正在檢查更新…';

  @override
  String get updateStatusUpToDate => '目前已是最新版本。';

  @override
  String updateStatusAvailable(String version) {
    return '已有新版本 $version 可供下載。';
  }

  @override
  String get updateStatusOffline => '目前無法連線至更新伺服器，離線仍可正常觀測，稍後再試即可。';

  @override
  String updateLastChecked(String timestamp) {
    return '上次檢查：$timestamp';
  }

  @override
  String get updateCheckNow => '檢查更新';

  @override
  String get updateViewDetails => '查看更新說明';

  @override
  String get updateAutoCheckTitle => '啟動時自動檢查更新';

  @override
  String get updateAutoCheckDesc =>
      '已設定網址時，每 24 小時最多連線查詢一次最新版本；伺服器會看到你的 IP 位址與 App 版本，不會送出位置或其他個人資料。';

  @override
  String get updateUrlLabel => '版本檢查網址';

  @override
  String get updateUrlNotSet => '未設定';

  @override
  String get updateUrlEdit => '設定';

  @override
  String get updateUrlDialogTitle => '設定版本檢查網址';

  @override
  String get updateUrlDialogHint => 'https://example.org/star-note/latest.json';

  @override
  String get updateUrlDialogHelper =>
      '接受 HTTPS 格式的 Star Note 版本清單 JSON 或 GitHub latest release API 網址；留空則停用檢查。本程式不會自動下載或執行安裝檔。';

  @override
  String get updateUrlInvalid => '請輸入有效的 https:// 網址（不可含空白或帳密資訊），或留空以清除。';

  @override
  String get updateUrlClear => '清除';

  @override
  String updateBannerTitle(String current, String latest) {
    return '有新版本可用：v$current → v$latest';
  }

  @override
  String get updateBannerDismiss => '略過此版';

  @override
  String updateDialogTitle(String version) {
    return 'Star Note v$version';
  }

  @override
  String updateDialogVersionCompare(String current, String latest) {
    return '目前 v$current · 最新 v$latest';
  }

  @override
  String get updateDialogNotesHeading => '更新說明';

  @override
  String get updateDialogNoNotes => '此版本未附帶更新說明。';

  @override
  String get updateDialogSafetyNote => 'Star Note 僅提供外部下載頁面連結，不會自動下載或執行任何檔案。';

  @override
  String get updateOpenDownload => '開啟下載頁';

  @override
  String get updateCopyLink => '複製連結';

  @override
  String get updateLinkCopied => '已複製下載連結。';

  @override
  String get updateOpenLinkFailed => '無法自動開啟瀏覽器，請複製下方連結手動前往。';

  @override
  String get updateSettingsReadFailed => '無法讀取先前的版本檢查設定，已改名保留並回復預設值。';

  @override
  String get updateSettingsSaveFailed => '無法儲存版本檢查設定。';

  @override
  String get tonightLimitingResolution => '太近分不開';

  @override
  String get targetLimitExplainResolution =>
      '兩顆星靠得太近，這套器材分不開。提高倍率、加大口徑或等氣流穩定會有幫助。';

  @override
  String get tonightLimitingWeather => '天氣受限';

  @override
  String get targetLimitExplainWeather => '預報顯示雲量、水氣霾害或氣流不穩，會降低此目標的可見程度。';

  @override
  String get weatherSummaryLabel => '天氣條件';

  @override
  String get weatherVerdictGo => '值得出門';

  @override
  String get weatherVerdictMarginal => '勉強可看';

  @override
  String get weatherVerdictStayHome => '建議在家';

  @override
  String get weatherLevelExcellent => '極佳';

  @override
  String get weatherLevelGood => '良好';

  @override
  String get weatherLevelAverage => '普通';

  @override
  String get weatherLevelPoor => '偏弱';

  @override
  String get weatherLevelBad => '不佳';

  @override
  String get weatherCloudLabel => '雲量';

  @override
  String weatherCloudDetail(int total, int low, int mid, int high) {
    return '$total%（低/中/高 $low/$mid/$high%）';
  }

  @override
  String get weatherTransparencyLabel => '透明度';

  @override
  String get weatherSeeingLabel => '視寧度';

  @override
  String get weatherHumidityLabel => '濕度';

  @override
  String get weatherDewPointLabel => '露點';

  @override
  String weatherDewPointRisk(String dewPointC) {
    return '$dewPointC°C（易起霧）';
  }

  @override
  String get weatherWindLabel => '風速';

  @override
  String weatherWindSpeed(int kmh) {
    return '$kmh km/h';
  }

  @override
  String get weatherRefresh => '更新';

  @override
  String get weatherLoading => '正在取得 Open-Meteo 天氣預報…';

  @override
  String get weatherUpdating => '更新中…';

  @override
  String get weatherOutOfRange => '所選日期超出 7 天預報範圍。';

  @override
  String get weatherUnavailable => '無法取得天氣預報（離線模式，評分未計入天氣）。';

  @override
  String weatherStatusUpdated(String time) {
    return '更新於 $time';
  }

  @override
  String weatherStatusCached(String time) {
    return '快取 $time';
  }

  @override
  String weatherStatusStale(String time) {
    return '離線 · 快取 $time';
  }

  @override
  String get weatherStatusOffline => '離線';

  @override
  String get weatherSettingsHeading => '天氣預報';

  @override
  String get weatherSettingsToggleTitle => '自動取得天氣預報';

  @override
  String get weatherPrivacyNote =>
      '開啟後，App 會把觀測地點四捨五入到約 1 公里的座標送到 Open-Meteo（api.open-meteo.com）取得預報，對方也會看到你的 IP 位址。不會送出地點名稱或其他資料。';

  @override
  String get weatherDisabled => '天氣預報已關閉。';

  @override
  String get weatherAttribution => '資料：Open-Meteo.com';

  @override
  String get weatherAttributionLicense => '資料來源：Open-Meteo.com（CC BY 4.0）。';

  @override
  String get weatherPrivacyLink => '隱私';

  @override
  String get exportButton => '匯出';

  @override
  String get exportDialogTitle => '匯出觀測清單';

  @override
  String get exportFormatHeading => '檔案格式';

  @override
  String get exportFormatCsvTitle => 'CSV 試算表 (.csv)';

  @override
  String get exportFormatCsvDesc => 'UTF-8 含 BOM，以 Excel 或試算表開啟不亂碼。';

  @override
  String get exportFormatPdfTitle => '可列印清單 (.pdf)';

  @override
  String get exportFormatPdfDesc => 'A4 紙本天文台帳本排版，含整晚行程表、座標與現場打勾欄。';

  @override
  String get exportFormatStellariumTitle => 'Stellarium 觀測清單 (.sol)';

  @override
  String get exportFormatStellariumDesc =>
      '適用於 Stellarium 0.21.2 以上版本的單一觀測清單 JSON。';

  @override
  String get exportFormatSkySafariTitle => 'SkySafari 觀測清單 (.skylist)';

  @override
  String get exportFormatSkySafariDesc => 'SkySafari 3.0 純文字清單，含星表編號與觀測備註。';

  @override
  String get exportFormatNinaJsonTitle => 'N.I.N.A. 序列 (.json)';

  @override
  String get exportFormatNinaJsonDesc =>
      '在 N.I.N.A. 進階序列器用「載入序列」開啟，含 J2000 座標。';

  @override
  String get exportScopeHeading => '匯出範圍';

  @override
  String exportScopeScheduled(int count) {
    return '僅整晚行程表（$count 個目標）';
  }

  @override
  String exportScopeCurrent(int count) {
    return '目前篩選清單（$count 個目標）';
  }

  @override
  String exportScopeAllVisible(int count) {
    return '全部可見目標（$count 個目標）';
  }

  @override
  String get exportFolderLabel => '儲存資料夾';

  @override
  String get exportFileNameLabel => '檔案名稱';

  @override
  String get exportAction => '匯出檔案';

  @override
  String get exportChooseLocationAction => '選擇儲存位置…';

  @override
  String get exportCancelled => '已取消匯出。';

  @override
  String get exportWorking => '正在產生檔案…';

  @override
  String get exportClose => '關閉';

  @override
  String get exportCopyPath => '複製路徑';

  @override
  String get exportPathCopied => '已複製檔案路徑。';

  @override
  String exportSavedSummary(int count, String size) {
    return '已匯出 $count 個目標（$size）至：';
  }

  @override
  String get exportErrorEmptyFolder => '請輸入儲存資料夾路徑。';

  @override
  String get exportErrorInvalidFileName => '請輸入有效的檔案名稱。';

  @override
  String exportErrorWriteFailed(String reason) {
    return '無法寫入檔案：$reason';
  }

  @override
  String get exportErrorFileInUse => '檔案正由其他程式開啟中，請先關閉該檔案後再試。';

  @override
  String get exportErrorAccessDenied => '沒有這個資料夾的寫入權限，請改選其他資料夾。';

  @override
  String get exportErrorPickerUnavailable => '這台裝置沒有可用的檔案儲存程式。';

  @override
  String get exportErrorWriteFailedGeneric => '無法寫入檔案，請換個位置再試一次。';

  @override
  String get exportSheetTitle => '觀測清單與行程表';

  @override
  String get exportScheduleHeading => '整晚行程表';

  @override
  String get exportListHeading => '觀測清單';

  @override
  String get exportMetaSite => '地點';

  @override
  String get exportMetaDate => '日期';

  @override
  String get exportMetaSky => '夜空與條件';

  @override
  String get exportMetaMoon => '月相';

  @override
  String get exportMetaEquipment => '設備';

  @override
  String get exportMetaScope => '匯出範圍';

  @override
  String exportMoonRise(String time) {
    return '月出 $time';
  }

  @override
  String exportMoonSet(String time) {
    return '月落 $time';
  }

  @override
  String exportMoonMaxAlt(int deg) {
    return '最高仰角 $deg°';
  }

  @override
  String get exportTwilightSunset => '日落';

  @override
  String get exportTwilightCivilDusk => '民用暮';

  @override
  String get exportTwilightNauticalDusk => '航海暮';

  @override
  String get exportTwilightAstroDusk => '天文暮';

  @override
  String get exportTwilightAstroDawn => '天文曙';

  @override
  String get exportTwilightNauticalDawn => '航海曙';

  @override
  String get exportTwilightCivilDawn => '民用曙';

  @override
  String get exportTwilightSunrise => '日出';

  @override
  String get exportColOrder => '順序';

  @override
  String get exportColDesignation => '編號';

  @override
  String get exportColSecondaryDesignation => '副編號';

  @override
  String get exportColName => '名稱';

  @override
  String get exportColType => '類型';

  @override
  String get exportColConstellation => '星座';

  @override
  String get exportColMagnitude => '星等';

  @override
  String get exportColSurfaceBrightness => '表面亮度';

  @override
  String get exportColAngularSize => '視大小';

  @override
  String get exportColRaJ2000 => '赤經 (J2000)';

  @override
  String get exportColDecJ2000 => '赤緯 (J2000)';

  @override
  String get exportColRaDeg => '赤經 (°)';

  @override
  String get exportColDecDeg => '赤緯 (°)';

  @override
  String get exportColScheduledWindow => '排程時段';

  @override
  String get exportColBestTime => '最佳時間';

  @override
  String get exportColAltitudeDeg => '仰角 (°)';

  @override
  String get exportColAzimuthDeg => '方位角 (°)';

  @override
  String get exportColDirection => '方位';

  @override
  String get exportColPeakAltitudeDeg => '最高仰角 (°)';

  @override
  String get exportColPeakTime => '最高時間';

  @override
  String get exportColAirmass => '大氣質量';

  @override
  String get exportColScore => '評分';

  @override
  String get exportColVisibleWindows => '可見時段';

  @override
  String get exportColLimitingFactor => '主要限制';

  @override
  String get exportColNotes => '觀測備註';

  @override
  String get exportPdfColTime => '時段';

  @override
  String get exportPdfColTarget => '目標';

  @override
  String get exportPdfColAltAz => '仰角 / 方位';

  @override
  String get exportPdfColLog => '紀錄';

  @override
  String get exportPdfColWindow => '最佳 / 可見時段';

  @override
  String get exportPdfColAltAir => '仰角 / 氣團';

  @override
  String get exportPdfEmptyList => '目前範圍沒有可匯出的目標。';

  @override
  String exportPdfPageOf(int page, int total) {
    return '第 $page / $total 頁';
  }

  @override
  String get tutorialsNavLabel => '教學';

  @override
  String get glossaryTitle => '名詞小辭典';

  @override
  String get glossaryEntrySummary => '查看觀測常用名詞的解釋。';

  @override
  String get glossarySearchHint => '搜尋名詞（中文或英文）';

  @override
  String get glossaryEmpty => '沒有符合的名詞。';

  @override
  String get glossaryRelated => '相關名詞';

  @override
  String get glossaryClose => '關閉';

  @override
  String get glossaryLoadFailed => '無法載入名詞小辭典。';

  @override
  String get tutorialsPageTitle => '教學中心';

  @override
  String get tutorialsSearchHint => '搜尋教學、軟體或主題';

  @override
  String get tutorialsFilterAllCategories => '全部分類';

  @override
  String get tutorialsFilterAllSoftware => '全部軟體';

  @override
  String get tutorialsFilterAllLevels => '全部程度';

  @override
  String get tutorialsLevelBeginner => '新手';

  @override
  String get tutorialsLevelAdvanced => '進階';

  @override
  String get tutorialsClearFilters => '清除篩選';

  @override
  String tutorialsCount(int count) {
    return '$count 篇教學';
  }

  @override
  String get tutorialsEmptyMatch => '沒有符合目前搜尋或篩選條件的教學。';

  @override
  String get tutorialsLoadFailed => '無法載入離線教學目錄。';

  @override
  String get tutorialsDocLoadFailed => '無法載入這篇離線教學內容。';

  @override
  String get tutorialsQuickAccessHeading => '現場快速入口';

  @override
  String get tutorialsCatalogueHeading => '全部教學';

  @override
  String tutorialsEstimatedMinutes(int minutes) {
    return '$minutes 分鐘';
  }

  @override
  String tutorialsUpdatedDate(String date) {
    return '核對日期 $date';
  }

  @override
  String get tutorialsSoftwareHeading => '核對軟體版本';

  @override
  String get tutorialsPrerequisitesHeading => '建議先讀';

  @override
  String get tutorialsOfficialLinksHeading => '官方連結';

  @override
  String get tutorialsOfficialLinksNote => '外部連結會以系統瀏覽器開啟；本程式不含第三方軟體安裝檔。';

  @override
  String get tutorialsCopyLink => '複製網址';

  @override
  String get tutorialsLinkCopied => '已複製連結。';

  @override
  String get tutorialsOpenLinkFailed => '無法自動開啟瀏覽器，請複製連結手動前往。';

  @override
  String get tutorialsSolarWarningTitle => '涉及太陽安全';

  @override
  String get tutorialsSolarWarningBody => '將任何望遠鏡、鏡頭或相機對準太陽前，請先完整閱讀太陽觀測安全指南。';

  @override
  String get tutorialsOpenSolarSafety => '閱讀安全指南';

  @override
  String get tutorialsSolarTag => '太陽安全';

  @override
  String get tutorialsScreenshotPending => '截圖待補';

  @override
  String get tutorialsViewStructured => '步驟與檢索視圖';

  @override
  String get tutorialsViewFullText => '完整全文';

  @override
  String get tutorialsWorkflowStepsHeading => '整晚步驟流程';

  @override
  String tutorialsWorkflowStepLabel(int index) {
    return '步驟 $index';
  }

  @override
  String get tutorialsWorkflowChecklistHeading => '今晚檢查清單';

  @override
  String tutorialsWorkflowChecklistProgress(int done, int total) {
    return '已勾選 $done / $total';
  }

  @override
  String get tutorialsWorkflowRelatedGuides => '對應教學';

  @override
  String get tutorialsTroubleshootSearchHint => '依症狀、原因或解法搜尋';

  @override
  String get tutorialsTroubleshootAllStages => '全部階段';

  @override
  String get tutorialsTroubleshootCause => '原因';

  @override
  String get tutorialsTroubleshootFix => '解法';

  @override
  String get tutorialsTroubleshootSeeAlso => '詳見';

  @override
  String get tutorialsTroubleshootNoMatch => '找不到符合的症狀，請換個關鍵字或切回「全部階段」。';

  @override
  String get tutorialsCategorySafety => '安全';

  @override
  String get tutorialsCategoryCapture => '擷取';

  @override
  String get tutorialsCategoryGuiding => '導星';

  @override
  String get tutorialsCategoryAutomation => '排程自動化';

  @override
  String get tutorialsCategoryPlateSolving => '星場解析';

  @override
  String get tutorialsCategoryPlanetaryProcessing => '行星與月面後製';

  @override
  String get tutorialsCategoryDeepSkyProcessing => '深空處理';

  @override
  String get tutorialsCategorySpectroscopy => '光譜';

  @override
  String get tutorialsCategoryWorkflow => '工作流程';

  @override
  String get tutorialsCategoryTroubleshooting => '疑難排解';

  @override
  String get targetDetailHowToImageHeading => '怎麼拍這個';

  @override
  String get targetDetailHowToImageM42 =>
      '依照完整 M42 整晚流程：極軸校正、導星、長短雙曝光序列與 Siril 疊圖。';

  @override
  String get targetDetailHowToImageDeepSky =>
      '深空長曝光流程：極軸校正、PHD2 導星、N.I.N.A. 構圖與排程，再用 Siril 疊圖處理。曝光與構圖依目標亮度與大小調整。';

  @override
  String get targetDetailHowToImageSolar =>
      '先在望遠鏡最前端裝好合格的全口徑太陽濾鏡、蓋上尋星鏡，再用 SharpCap 錄影、疊圖，最後用 ImPPG 銳化。';

  @override
  String get targetDetailHowToImagePlanetary =>
      '幸運成像流程：用 SharpCap 錄製高影格率 SER 影片，再交由 AutoStakkert 疊圖與銳化。';

  @override
  String get targetDetailHowToImageStar =>
      '可用 SharpCap 拍攝恆星或光譜影像，並在 BASS Project 中完成波長校正與譜線辨識。';

  @override
  String get targetDetailOpenWorkflow => '查看對應流程';

  @override
  String targetDetailOpenTutorialNamed(String title) {
    return '查看：$title';
  }

  @override
  String get targetDetailOpenTutorials => '教學中心';

  @override
  String get tonightNavLabel => '夜空';

  @override
  String get navToolsHeading => '設定與工具';

  @override
  String get journalTitle => '觀測日誌';

  @override
  String get journalViewList => '列表';

  @override
  String get journalViewCalendar => '日曆';

  @override
  String get journalSearchHint => '搜尋目標、地點、設備或筆記';

  @override
  String journalSummary(int entries, int targets) {
    return '$entries 筆紀錄 · $targets 個目標';
  }

  @override
  String get journalEmptyTitle => '還沒有觀測紀錄';

  @override
  String get journalEmptyBody =>
      '在夜空清單裡，按目標旁的「記錄」。時間、地點、設備、月相與天空亮度會自動記下，筆記和照片之後再補。';

  @override
  String get journalNoMatches => '沒有符合搜尋的紀錄。';

  @override
  String get journalLoadFailed => '讀不到觀測日誌。資料沒有被更動，請重新開啟 App 再試。';

  @override
  String get journalSessionOnly => '沒有可用的 App 資料夾，紀錄只會保留到關閉 App 為止。';

  @override
  String journalNightCount(int count) {
    return '$count 筆';
  }

  @override
  String get journalNoNotes => '沒有筆記';

  @override
  String journalPhotoCount(int count) {
    return '$count 張照片';
  }

  @override
  String get journalCalendarPrev => '上個月';

  @override
  String get journalCalendarNext => '下個月';

  @override
  String get journalCalendarNoEntries => '這晚沒有紀錄。';

  @override
  String journalCalendarDaySemantics(String date, int count) {
    return '$date，$count 筆紀錄';
  }

  @override
  String get journalLogAction => '記錄';

  @override
  String get journalLoggedAction => '已記錄';

  @override
  String get journalLogTooltip => '記入觀測日誌';

  @override
  String get journalLoggedTooltip => '這晚已記錄，開啟紀錄';

  @override
  String journalLoggedSnack(String target, String time) {
    return '已記錄 $target（$time）';
  }

  @override
  String get journalSnackEdit => '編輯';

  @override
  String get journalLogFailed => '無法寫入觀測日誌。';

  @override
  String get journalEditorTitle => '觀測紀錄';

  @override
  String get journalFieldTime => '觀測時間';

  @override
  String get journalChangeTime => '修改時間';

  @override
  String get journalFieldSite => '地點';

  @override
  String get journalFieldEquipment => '設備';

  @override
  String get journalEquipmentNakedEye => '肉眼';

  @override
  String journalEquipmentAperture(String aperture) {
    return '口徑 $aperture mm';
  }

  @override
  String get journalFieldMoon => '月亮';

  @override
  String get journalMoonBelow => '在地平線下';

  @override
  String get journalFieldSky => '天空亮度';

  @override
  String journalSkyValue(String value) {
    return '$value mag/arcsec²';
  }

  @override
  String get journalFieldWeather => '天氣';

  @override
  String journalWeatherCloud(int pct) {
    return '雲量 $pct%';
  }

  @override
  String journalWeatherHumidity(int pct) {
    return '濕度 $pct%';
  }

  @override
  String get journalWeatherNone => '當時沒有天氣預報';

  @override
  String get journalSnapshotHeading => '當時條件';

  @override
  String get journalSeeingLabel => '視寧度';

  @override
  String get journalTransparencyLabel => '透明度';

  @override
  String get journalSeeingHint => '星點穩不穩？1 是一直抖動，5 是非常穩定。';

  @override
  String get journalTransparencyHint => '天空通不通透？1 是霧濛濛，5 是非常清澈。';

  @override
  String get journalRating1 => '很差';

  @override
  String get journalRating2 => '偏差';

  @override
  String get journalRating3 => '普通';

  @override
  String get journalRating4 => '好';

  @override
  String get journalRating5 => '極好';

  @override
  String get journalRatingNone => '未評分';

  @override
  String get journalRatingClear => '清除';

  @override
  String journalRatingSemantics(String label, int rating) {
    return '$label $rating 分（滿分 5）';
  }

  @override
  String get journalSkyFieldLabel => '天空亮度（mag/arcsec²）';

  @override
  String get journalSkyFieldHelp => '有 SQM 就填實測值；預設是模型估算，天還亮時留空。';

  @override
  String get journalSkyFieldError => '請輸入 10 到 25 之間的數值，或留空。';

  @override
  String get journalNotesLabel => '筆記';

  @override
  String get journalNotesHint => '看到了什麼？目鏡、細節、值得記下的事。';

  @override
  String get journalPhotosHeading => '照片';

  @override
  String get journalPhotosLocalNote => '照片只存在這台裝置，不會上傳。';

  @override
  String get journalAddPhoto => '附加照片';

  @override
  String get journalRemovePhoto => '移除照片';

  @override
  String get journalPhotoMissing => '找不到照片檔';

  @override
  String get journalPhotoUnavailable => '這台裝置無法附加照片。';

  @override
  String get journalPhotoUnsupported => '請選 JPG、PNG、WebP、GIF 或 BMP 圖片。';

  @override
  String get journalPhotoTooLarge => '圖片超過 40 MB。';

  @override
  String get journalPhotoReadFailed => '讀不到這張圖片。';

  @override
  String get journalPhotoWriteFailed => '無法把圖片複製進 App 資料夾。';

  @override
  String get journalPickerTitle => '選擇要附在日誌的照片';

  @override
  String get journalSave => '儲存';

  @override
  String get journalDelete => '刪除紀錄';

  @override
  String get journalDeleteConfirmTitle => '刪除這筆紀錄？';

  @override
  String get journalDeleteConfirmBody => '紀錄和 App 資料夾中的照片都會刪除。';

  @override
  String get journalDeleteConfirm => '刪除';

  @override
  String get journalCancel => '取消';

  @override
  String get journalSaveFailed => '儲存失敗。修改內容還在，請再試一次。';

  @override
  String get journalEntryMissing => '這筆紀錄已不存在。';

  @override
  String get journalDiscardTitle => '放棄修改？';

  @override
  String get journalDiscardBody => '這次填的筆記、評分、新照片和草圖都不會保留。';

  @override
  String get journalDiscard => '放棄';

  @override
  String get journalKeepEditing => '繼續編輯';

  @override
  String get journalAchievementsTitle => '成就與統計';

  @override
  String get journalAchievementsButton => '成就與統計';

  @override
  String get journalAchievementsHeading => '目錄收集';

  @override
  String get journalAchievementsMessier => '梅西耶';

  @override
  String get journalAchievementsCaldwell => '考德威爾';

  @override
  String get journalAchievementsHerschel400 => '赫歇爾 400';

  @override
  String get journalAchievementsSpectral => '光譜型';

  @override
  String journalAchievementsProgress(int observed, int total) {
    return '$observed / $total';
  }

  @override
  String journalAchievementsCompletedOn(String date) {
    return '已於 $date 完成';
  }

  @override
  String journalAchievementsMissingCount(int count) {
    return '尚缺 $count 項';
  }

  @override
  String get journalAchievementsShowMissing => '查看未完成清單';

  @override
  String get journalAchievementsHideMissing => '收合未完成清單';

  @override
  String get journalAchievementsCompleteAll => '這份清單的所有目標都已記錄。';

  @override
  String get journalStreakHeading => '連續觀測';

  @override
  String get journalStreakSolarTitle => '太陽連續觀測';

  @override
  String get journalStreakCurrent => '目前連續';

  @override
  String get journalStreakLongest => '最長連續';

  @override
  String get journalStreakTotalDays => '太陽觀測天數';

  @override
  String get journalStreakNightLongest => '最長連續觀測夜';

  @override
  String journalStreakDays(int days) {
    return '$days 天';
  }

  @override
  String journalStreakRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get journalStreakMilestones => '里程碑';

  @override
  String journalStreakMilestoneItem(int days) {
    return '$days 天';
  }

  @override
  String journalStreakNextMilestone(int days) {
    return '下一個里程碑：連續 $days 天';
  }

  @override
  String get journalStreakAllMilestones => '已達成所有太陽連續觀測里程碑。';

  @override
  String get journalStatsHeading => '日誌統計';

  @override
  String get journalStatsEmpty => '目前還沒有觀測紀錄。從夜空、太陽或光譜清單記錄目標後，進度與統計會自動出現在這裡。';

  @override
  String get journalStatsEntries => '紀錄數';

  @override
  String get journalStatsTargets => '不重複目標';

  @override
  String get journalStatsNights => '觀測夜數';

  @override
  String get journalStatsSites => '地點數';

  @override
  String get journalStatsPhotos => '含照片紀錄';

  @override
  String get journalStatsSpan => '紀錄範圍';

  @override
  String get journalStatsConditionsHeading => '觀測條件紀錄';

  @override
  String get journalStatsAvgSeeing => '平均視寧度';

  @override
  String get journalStatsAvgTransparency => '平均透明度';

  @override
  String get journalStatsDarkestSky => '最暗天空';

  @override
  String get journalStatsByKindHeading => '依模組';

  @override
  String get journalStatsKindNight => '夜空';

  @override
  String get journalStatsKindSolar => '太陽';

  @override
  String get journalStatsKindSpectrum => '光譜';

  @override
  String get journalStatsByCategoryHeading => '依目標分類';

  @override
  String get journalStatsCategoryOther => '其他';

  @override
  String get journalStatsMostObservedHeading => '最常觀測';

  @override
  String journalStatsTargetCount(int nights, int entries) {
    return '$nights 夜 · $entries 筆';
  }

  @override
  String get journalStatsMonthlyHeading => '每月活動';

  @override
  String journalStatsMonthSummary(int entries, int nights) {
    return '$entries 筆 · $nights 夜';
  }

  @override
  String get privacyTitle => '隱私與分享';

  @override
  String get privacySettingsEntryDesc => '同步與分享的座標模糊化、白話隱私說明與已匯入清單。';

  @override
  String get privacyLocationHeading => '觀測地點隱私';

  @override
  String get privacySyncFuzzTitle => '同步時模糊化觀測地點座標';

  @override
  String get privacySyncFuzzDesc => '本機資料庫維持精確座標；開啟後，上傳到雲端同步的地點與日誌座標會依下方精度取整。';

  @override
  String get privacySyncPrecisionLabel => '同步座標精度';

  @override
  String get privacySyncPrecisionReuploadHint =>
      '改成較粗的精度後，下次同步會把已上傳的地點與日誌重新以新精度上傳。';

  @override
  String get privacyShareDefaultLabel => '分享清單預設地點隱私';

  @override
  String get privacyPrecisionExact => '精確座標';

  @override
  String get privacyPrecisionApprox1km => '約 1 km（0.01°）';

  @override
  String get privacyPrecisionApprox10km => '約 10 km（0.1°）';

  @override
  String get privacyPrecisionApprox50km => '約 50 km（0.5°）';

  @override
  String get privacyShareOmit => '不含地點（預設私密）';

  @override
  String privacyFuzzPreviewLabel(String from, String to) {
    return '範例：$from → $to';
  }

  @override
  String get privacyNoticeHeading => 'Star Note 如何處理你的資料';

  @override
  String get privacyNoticeLocalTitle => '本機優先儲存';

  @override
  String get privacyNoticeLocalBody => '常用地點、設備檔、觀測日誌與偏好設定都儲存在本機的 SQLite 資料庫中。';

  @override
  String get privacyNoticeSitesTitle => '觀測地點預設私密';

  @override
  String get privacyNoticeSitesBody =>
      '分享清單預設不包含地點名稱與座標；雲端同步預設會模糊化地點與日誌座標，並可自行調整精度。';

  @override
  String get privacyNoticePhotosTitle => '日誌照片只留在本機';

  @override
  String get privacyNoticePhotosBody =>
      '附加的照片與草圖會複製到 App 私有資料夾，雲端同步預設不會上傳原始照片。';

  @override
  String get privacyNoticeNetworkTitle => '可選的外部網路查詢';

  @override
  String get privacyNoticeNetworkBody =>
      'Star Note 不含分析追蹤、廣告或第三方統計 SDK。只有在使用對應功能時才會連線：Open-Meteo 天氣預報（可於設定關閉，座標會取整至 0.01°）、手動地名搜尋（Nominatim）、開啟地圖點選時的 OpenStreetMap 圖磚、太陽頁的 NOAA／SDO／GONG 資料、開啟衛星過境頁時的 CelesTrak 軌道資料、開啟彗星與小行星頁時的 Minor Planet Center 軌道資料、可選的版本檢查、登入帳號時的 Google Firebase 驗證（identitytoolkit.googleapis.com、securetoken.googleapis.com；送出你的電子郵件與密碼，或在 Google 登入時由瀏覽器連到 accounts.google.com）、登入後的雲端同步（firestore.googleapis.com；登入期間會在 App 啟動、回到前景與資料變更約 30 秒後自動上傳地點、設備與觀測日誌，地點與日誌座標依隱私設定模糊化，原始照片不上傳），以及你自行輸入金鑰後才會使用的 Claude AI 導覽（api.anthropic.com，送出你的提問與今晚觀測摘要，座標取整至 0.01°，不含地點名稱；請它整理日誌筆記時只送筆記全文、目標名稱與觀測條件，不含地點、座標、照片和草圖）。開啟系統通知後，提醒也會在 App 執行中（Android 含背景）自行檢查：依相同的天氣設定下載預報；若曾用過衛星過境頁，也會更新 CelesTrak 軌道資料。';

  @override
  String get privacyNoticeKeysTitle => '帳號與金鑰';

  @override
  String get privacyNoticeKeysBody =>
      '登入為選用功能，不登入也能離線使用全部核心功能。若你登入帳號或啟用 AI 觀測導覽，登入權杖與你的 Anthropic API 金鑰只存在系統安全儲存區（Windows 認證管理員、Android Keystore），不會同步、上傳或寫進設定檔與紀錄檔。';

  @override
  String get privacyImportedHeading => '已匯入的分享清單';

  @override
  String get privacyImportedEmpty => '尚未匯入任何分享清單。點「匯入清單」可讀取同好分享的 JSON 或 CSV 檔。';

  @override
  String privacyImportedCount(int count) {
    return '$count 個目標';
  }

  @override
  String get privacyDeleteImportedTooltip => '移除已匯入清單';

  @override
  String get shareListButton => '分享清單';

  @override
  String get shareListDialogTitle => '分享觀測清單';

  @override
  String get shareListFormatHeading => '檔案格式';

  @override
  String get shareListFormatBoth => 'JSON + CSV';

  @override
  String get shareListFormatBothDesc => '同時產生 Star Note JSON（方便匯入）與可讀 CSV 表格。';

  @override
  String get shareListFormatJson => 'Star Note JSON（.json）';

  @override
  String get shareListFormatJsonDesc => '含備註與地點隱私標記的結構化檔案，可直接匯入。';

  @override
  String get shareListFormatCsv => '可讀 CSV（.csv）';

  @override
  String get shareListFormatCsvDesc =>
      '試算表可直接開啟的 UTF-8 表格，也可匯回 Star Note。不含地點與備註。';

  @override
  String get shareListLocationHeading => '地點隱私';

  @override
  String get shareListLocationOmittedPreview => '不會包含地點名稱與座標。';

  @override
  String shareListLocationFuzzedPreview(String coords) {
    return '僅含模糊座標（$coords），不包含地點名稱。';
  }

  @override
  String shareListLocationExactPreview(String name, String coords) {
    return '包含精確座標（$name：$coords）。';
  }

  @override
  String get shareListNoteLabel => '給同好的備註（選填）';

  @override
  String get shareListNoteHint => '簡短觀測說明或集合時間';

  @override
  String get shareListSaveAction => '產生分享檔';

  @override
  String get shareListSavedTitle => '已產生分享檔';

  @override
  String shareListSavedSummary(int count, int targets) {
    return '已儲存 $count 個檔案（$targets 個目標）';
  }

  @override
  String get shareListOpenPrivacy => '隱私設定';

  @override
  String get importListButton => '匯入清單';

  @override
  String get importListDialogTitle => '匯入分享清單';

  @override
  String get importListModeFile => '從檔案路徑';

  @override
  String get importListModeFilePicker => '從檔案';

  @override
  String get importListChooseFileButton => '選擇檔案（.json／.csv）';

  @override
  String get importListNoFileSelected => '尚未選擇檔案（上限 4 MB）';

  @override
  String importListSelectedFile(String name) {
    return '已選取：$name';
  }

  @override
  String get importListErrorNoFileSelected => '請先選擇 .json 或 .csv 檔案。';

  @override
  String get importListErrorTooLarge => '檔案超過 4 MB 上限，無法匯入。';

  @override
  String get importListModePaste => '貼上 JSON 或 CSV';

  @override
  String get importListPathLabel => '檔案路徑（.json 或 .csv）';

  @override
  String get importListPathHint => '輸入 Star Note 分享的 JSON 或 CSV 檔案路徑';

  @override
  String get importListPasteLabel => 'JSON 或 CSV 內容';

  @override
  String get importListPasteHint => '貼上分享的 .json 或 .csv 檔案內容';

  @override
  String get importListConfirmAction => '匯入';

  @override
  String get importListErrorEmpty => '請先輸入檔案路徑或貼上 JSON／CSV 內容。';

  @override
  String get importListErrorNotFound => '找不到檔案或無法讀取。';

  @override
  String get importListErrorFormat =>
      '無法解析這份清單，請確認為有效的 Star Note JSON 或 CSV 檔。';

  @override
  String get sharedListDetailTitle => '分享清單';

  @override
  String get sharedListLocationOmitted => '未含地點（私密）';

  @override
  String sharedListLocationApprox(int km, String coords) {
    return '約略地點（約 $km km）：$coords';
  }

  @override
  String sharedListLocationExact(String coords) {
    return '地點：$coords';
  }

  @override
  String get sharedListEmptyItems => '這份分享清單沒有目標。';

  @override
  String get importListFilterLists => 'Star Note 清單';

  @override
  String get importListFilterAll => '所有檔案';

  @override
  String get journalPhotoFilterImages => '圖片';

  @override
  String get remindersTitle => '提醒中心';

  @override
  String get remindersMenuAction => '提醒中心';

  @override
  String get remindersSectionActive => '目前提醒';

  @override
  String get remindersSectionUpcoming => '即將到來';

  @override
  String get remindersSectionDismissed => '已略過';

  @override
  String get remindersSectionRules => '提醒規則';

  @override
  String get remindersEmpty => '目前沒有符合條件的提醒。條件轉好或有天象接近時，會列在這裡。';

  @override
  String get remindersSessionOnlyBanner => '無法寫入本機設定，本次提醒設定與略過紀錄僅在關閉 App 前保留。';

  @override
  String get remindersSaveFailedBanner => '無法儲存提醒設定，請稍後再試。';

  @override
  String get remindersNoSiteNote => '尚未選擇觀測地點，提醒需要地點才能計算。';

  @override
  String get remindersLocalOnlyNote => '提醒規則、略過紀錄與已送出通知紀錄只保存在這台裝置，不會上傳同步。';

  @override
  String get remindersDismissAction => '略過';

  @override
  String get remindersRestoreAction => '恢復';

  @override
  String get remindersClearNewMoonTitle => '晴朗新月夜';

  @override
  String remindersClearNewMoonSummary(String cloud, String moon, String hours) {
    return '雲量 $cloud% · 月面照度 $moon% · 約 $hours 小時可看';
  }

  @override
  String get remindersWeatherImprovingTitle => '天氣預報轉好';

  @override
  String remindersWeatherImprovingSummary(String prev, String curr) {
    return '預估雲量由 $prev% 降至 $curr%';
  }

  @override
  String remindersEventSolarEclipse(String kind) {
    return '日食（$kind）';
  }

  @override
  String get remindersEventTransitMercury => '水星凌日';

  @override
  String get remindersEventTransitVenus => '金星凌日';

  @override
  String get remindersEventOther => '天文事件';

  @override
  String remindersEventMeteorPeak(String name) {
    return '$name極大';
  }

  @override
  String remindersEventStationPass(String name) {
    return '$name 過境';
  }

  @override
  String remindersEventPassSummary(String time, String elevation) {
    return '開始時間：$time · 最高仰角 $elevation°';
  }

  @override
  String remindersEventStartsAt(String time) {
    return '開始時間：$time';
  }

  @override
  String remindersScheduledAt(String time) {
    return '提醒時間：$time';
  }

  @override
  String get remindersEclipseKindTotal => '全食';

  @override
  String get remindersEclipseKindAnnular => '環食';

  @override
  String get remindersEclipseKindPartial => '偏食';

  @override
  String get remindersEclipseKindHybrid => '全環食';

  @override
  String get remindersRuleClearNewMoon => '今晚或明晚晴朗且接近新月';

  @override
  String remindersRuleClearNewMoonHint(String cloud, String moon) {
    return '雲量 ≤ $cloud%、月照度 ≤ $moon%';
  }

  @override
  String get remindersRuleEventStarting => '天象開始前提醒';

  @override
  String remindersRuleEventStartingHint(String hours, String days) {
    return '提前 $hours 小時提示（未來 $days 天內）；太空站過境提前 10 分鐘';
  }

  @override
  String get remindersRuleWeatherImproving => '天氣明顯轉好';

  @override
  String remindersRuleWeatherImprovingHint(String drop, String max) {
    return '雲量減少 ≥ $drop% 且低於 $max%';
  }

  @override
  String get remindersSolarSafetyLine =>
      '直接看太陽會傷眼：只用物鏡前端的合格太陽濾鏡或日食眼鏡，先讀太陽觀測安全須知。';

  @override
  String get remindersOpenSolarAction => '太陽觀測頁';

  @override
  String get remindersSectionSystemNotifications => '系統通知';

  @override
  String get remindersSystemSwitchTitle => '發送系統通知';

  @override
  String get remindersSystemPermissionGranted => '已允許通知，每筆到期提醒只會送出一次。';

  @override
  String get remindersSystemPermissionDenied => '尚未允許通知，開啟權限後才會收到系統提示。';

  @override
  String get remindersSystemPermissionPermanentlyDenied =>
      '系統設定已封鎖通知，請至系統設定開啟後再試。';

  @override
  String get remindersSystemUnsupported => '此平台尚未接上系統通知，提醒仍會留在這裡顯示。';

  @override
  String get remindersRequestPermissionAction => '允許通知';

  @override
  String get remindersSendTestAction => '發送測試通知';

  @override
  String get remindersTestNotificationTitle => 'Star Note 提醒測試';

  @override
  String get remindersTestNotificationBody => '這台裝置的系統通知已可正常運作。';

  @override
  String get remindersTestNotificationSent => '已送出測試通知。';

  @override
  String get remindersTestNotificationFailed => '無法送出測試通知，請確認通知權限。';

  @override
  String get aiSettingsTitle => 'AI 觀測助手（Claude API）';

  @override
  String get aiSettingsEntryDesc => '自帶 Claude API 金鑰以啟用今晚導覽與問答。';

  @override
  String get aiSettingsStatusHeading => '金鑰狀態';

  @override
  String get aiSettingsStatusSaved => '已存於本機安全儲存';

  @override
  String get aiSettingsStatusNotSet => '尚未設定';

  @override
  String get aiSettingsStatusUnsupported => '此平台不支援系統安全儲存，本 App 不會以明文保存金鑰。';

  @override
  String get aiSettingsKeyHeading => 'Anthropic API 金鑰';

  @override
  String get aiSettingsKeyLabel => 'Claude API 金鑰';

  @override
  String get aiSettingsKeyHint => 'sk-ant-...';

  @override
  String get aiSettingsKeyReplaceHint => '輸入新金鑰即可取代目前已儲存的金鑰。';

  @override
  String get aiSettingsKeyShow => '顯示';

  @override
  String get aiSettingsKeyHide => '隱藏';

  @override
  String get aiSettingsSaveAction => '儲存金鑰';

  @override
  String get aiSettingsTestAction => '測試連線';

  @override
  String get aiSettingsTestingAction => '測試中…';

  @override
  String get aiSettingsDeleteAction => '刪除金鑰';

  @override
  String get aiSettingsDeleteDialogTitle => '刪除 Claude API 金鑰';

  @override
  String get aiSettingsDeleteDialogBody => '這會從本機安全儲存移除金鑰；重新輸入前，AI 功能會保持關閉。';

  @override
  String get aiSettingsDeleteConfirm => '刪除';

  @override
  String get aiSettingsFeedbackSaved => '金鑰已存至本機安全儲存。';

  @override
  String get aiSettingsFeedbackDeleted => '已刪除儲存的金鑰。';

  @override
  String aiSettingsFeedbackTestOk(String model) {
    return '連線成功（$model）。';
  }

  @override
  String get aiSettingsFeedbackMissingKey => '請先輸入 API 金鑰。';

  @override
  String get aiSettingsFeedbackInvalidKey => 'API 金鑰格式不正確或遭 Anthropic 拒絕。';

  @override
  String get aiSettingsFeedbackQuotaExceeded => 'Anthropic 帳號額度或餘額不足，請檢查帳單設定。';

  @override
  String get aiSettingsFeedbackRateLimited => '已達請求頻率上限，請稍後再試。';

  @override
  String aiSettingsFeedbackRateLimitedRetry(String seconds) {
    return '已達請求頻率上限，請於 $seconds 秒後再試。';
  }

  @override
  String get aiSettingsFeedbackOverloaded => 'Anthropic 服務暫時忙碌，請稍後再試。';

  @override
  String get aiSettingsFeedbackOffline => '無法連線至 api.anthropic.com，請檢查網路狀態。';

  @override
  String get aiSettingsFeedbackTimeout => '連線逾時，請在網路穩定時再試。';

  @override
  String get aiSettingsFeedbackModelUnavailable =>
      '目前使用的 Claude 模型已無法使用，請更新 Star Note。';

  @override
  String get aiSettingsFeedbackServerError => 'Anthropic 伺服器回傳錯誤，請稍後再試。';

  @override
  String get aiSettingsFeedbackStorageError => '無法存取本機安全儲存。';

  @override
  String get aiSettingsNotesHeading => '金鑰與資料處理說明';

  @override
  String get aiSettingsNoteStorage =>
      '金鑰只存在本機系統安全儲存（Windows 認證管理員或 Android Keystore），不會同步也不會上傳至 Star Note。';

  @override
  String get aiSettingsNoteBilling =>
      '請求直接經由 HTTPS 傳送至 api.anthropic.com，費用由你自己的 Anthropic 帳號計費；內容僅包含你的提問與今晚觀測摘要（取至 0.01° 的約略座標、日期、設備與目標清單）。整理日誌筆記時只送筆記全文、目標名稱與觀測條件。';

  @override
  String get aiSettingsNoteGrounding =>
      '天體位置、時間與評分一律由本機計算引擎產生；AI 僅負責解讀數據，且不會繞過太陽濾鏡安全檢查。';

  @override
  String get aiGuideTitle => '今晚導覽與問答';

  @override
  String get aiGuideTargetTitle => '目標觀測問答';

  @override
  String get aiGuideTonightButton => '今晚導覽';

  @override
  String get aiGuideTargetButton => '詢問此目標觀測建議';

  @override
  String get aiGuideClearAction => '清除對話';

  @override
  String get aiGuideDisabledTitle => '尚未啟用 AI 觀測導覽';

  @override
  String get aiGuideDisabledBody =>
      '此功能為選用，不輸入金鑰也不影響星曆與清單計算。若要啟用今晚導覽與問答，請到「顯示設定 → AI 觀測助手（Claude API）」輸入你自己的 Anthropic API 金鑰（僅存於本機安全儲存）。';

  @override
  String get aiGuideOpenSettings => '前往金鑰設定';

  @override
  String get aiGuideIntroHeading => '今晚觀測導覽';

  @override
  String aiGuideTargetHeading(String target) {
    return '目標導覽：$target';
  }

  @override
  String get aiGuideIntroBody =>
      '回答一律以今晚本機引擎算出的時間、高度、月相與天況為依據，並會自動核對回答中的數字是否與星表相符。';

  @override
  String get aiGuideGenerateAction => '產生今晚導覽';

  @override
  String get aiGuideGenerateTargetAction => '產生此目標導覽';

  @override
  String get aiGuideSuggestionsHeading => '常見問題';

  @override
  String get aiGuideSuggestOrder => '今晚應該照什麼順序看比較順？';

  @override
  String get aiGuideSuggestConditions => '月光和天氣對今晚影響大嗎？';

  @override
  String get aiGuideSuggestBeginnerStart => '我是新手，今晚從哪個目標開始最容易找到？';

  @override
  String aiGuideSuggestTargetTiming(String target) {
    return '$target 今晚幾點看最合適？';
  }

  @override
  String aiGuideSuggestTargetImaging(String target) {
    return '想拍 $target 要參考哪幾篇教學？';
  }

  @override
  String get aiGuideRoleUser => '你的提問';

  @override
  String get aiGuideRoleAssistant => '觀測導覽';

  @override
  String get aiGuideStreaming => '撰寫中…';

  @override
  String get aiGuideThinking => '正在整理今晚數據…';

  @override
  String get aiGuideCitedTutorialsHeading => '相關教學';

  @override
  String get aiGuideDiscrepancyTitle => '部分數字與本機計算引擎不符，請以星表數據為準：';

  @override
  String aiGuideDiscrepancyItem(String claimed, String nearest) {
    return '回答寫 $claimed（引擎最近值 $nearest）';
  }

  @override
  String aiGuideDiscrepancyItemNoNearest(String claimed) {
    return '回答寫 $claimed（不在目前引擎資料內）';
  }

  @override
  String aiGuideVerifiedFigures(int count) {
    return '已核對 $count 項數字，與引擎資料一致';
  }

  @override
  String get aiGuideIncompleteNote => '回答未完成，內容可能缺漏。';

  @override
  String get aiGuideInputHint => '輸入關於今晚清單、器材或觀測順序的問題…';

  @override
  String get aiGuideSendAction => '送出';

  @override
  String get aiGuideStopAction => '停止';

  @override
  String get recommendationsTitle => '個人化推薦';

  @override
  String get recommendationsAction => '推薦';

  @override
  String get recommendationsSubtitle => '依觀測日誌、分類偏好與今晚天況排序。';

  @override
  String get recommendationsSubtitleNoJournal =>
      '目前尚無觀測日誌，先列出今晚條件最佳的目標；開始記錄後會自動調整排序。';

  @override
  String get recommendationsExcludeObserved => '排除已看過的目標';

  @override
  String get recommendationsPreferredCategories => '偏好分類';

  @override
  String get recommendationsWriteReasonsAi => '用 AI 寫推薦理由';

  @override
  String get recommendationsGeneratingAi => '撰寫理由中…';

  @override
  String get recommendationsAiFailed => '無法取得 AI 理由，先保留規則式說明。';

  @override
  String get recommendationsAiLabel => 'AI 筆記';

  @override
  String get recommendationsEmpty => '沒有符合目前條件的目標，試著取消「排除已看過的目標」或切換分類。';

  @override
  String get recommendationsNoneVisible => '今晚沒有條件夠好的目標，可以換一晚或調整器材後再看。';

  @override
  String recommendationsObservedCount(int count) {
    return '已記錄 $count 次';
  }

  @override
  String get recommendationsReasonUnobserved => '尚未觀測';

  @override
  String get recommendationsReasonMessier => '推進梅西耶進度';

  @override
  String get recommendationsReasonCaldwell => '推進考德威爾進度';

  @override
  String get recommendationsReasonFavoriteCategory => '符合偏好分類';

  @override
  String get recommendationsReasonHighScore => '今晚評分高';

  @override
  String get recommendationsReasonOptimalAltitude => '仰角理想';

  @override
  String get recommendationsReasonRevisit => '適合重看';

  @override
  String get nlpQueryHint => '試著輸入「這週末在合歡山拍星雲」「明天白天看太陽」';

  @override
  String get nlpQueryLabel => '自然語言輸入';

  @override
  String get nlpQuerySubmit => '查詢';

  @override
  String get nlpQueryClear => '清除輸入';

  @override
  String get nlpQueryResolving => '解析條件與地點中…';

  @override
  String nlpQueryApplied(String summary) {
    return '已套用：$summary';
  }

  @override
  String get nlpQueryAiTag => '由 AI 解析';

  @override
  String get nlpQueryOsmAttribution => '© OpenStreetMap';

  @override
  String get nlpQueryUnrecognized =>
      '無法解析這句話。可以指定時間、地點或目標，例如「下週六在合歡山拍星雲」「明天白天」。';

  @override
  String nlpQueryPlaceNotFound(String place) {
    return '找不到「$place」，已先套用其餘條件。';
  }

  @override
  String nlpQueryPlaceSearchFailed(String place) {
    return '地名查詢暫時失敗（$place），請檢查網路或手動選地點。';
  }

  @override
  String get nlpQueryAiFailed => 'AI 解析暫時無法使用，請改用簡短的時間、地點或目標類型。';

  @override
  String get nlpQueryDismiss => '關閉提示';

  @override
  String get nlpQueryPrivacyNote =>
      '輸入未儲存的地名送出查詢時，會把該地名與介面語言送到 OpenStreetMap 的 Nominatim 服務（對方也會看到你的 IP）；打字時不會送出。';

  @override
  String nlpQueryConfirmSite(String place) {
    return '加入並切換到「$place」（© OpenStreetMap）';
  }

  @override
  String nlpQuerySiteFound(String place) {
    return '已在 OpenStreetMap 找到「$place」，確認後才會加入並切換。';
  }

  @override
  String get tonightLimitingHorizon => '地平線遮蔽';

  @override
  String get targetLimitExplainHorizon => '這段時間落在這個地點設定的地平線遮蔽輪廓後方，需等目標升高避開遮蔽物。';

  @override
  String get siteHorizonTitle => '地平線遮蔽';

  @override
  String get siteHorizonClear => '無遮蔽（0°）';

  @override
  String siteHorizonSummary(int maxDeg, int meanDeg) {
    return '最高 $maxDeg° · 平均 $meanDeg°';
  }

  @override
  String get siteHorizonEdit => '編輯地平線輪廓';

  @override
  String siteHorizonTag(int maxDeg) {
    return '遮蔽 ≤$maxDeg°';
  }

  @override
  String get horizonEditorTitle => '地平線遮蔽編輯';

  @override
  String get horizonEditorHint => '在圖上拖曳畫出建築、樹木或山脊的高度。落在輪廓線下方的時段會自動從評分與排程中排除。';

  @override
  String get horizonEditorApply => '套用';

  @override
  String get horizonEditorUndo => '復原';

  @override
  String get horizonEditorClear => '清除 (0°)';

  @override
  String horizonEditorPresetFlat(int deg) {
    return '全周 $deg°';
  }

  @override
  String horizonEditorReadout(int azDeg, String dir, int altDeg) {
    return '方位 $azDeg°（$dir）· 遮蔽高度 $altDeg°';
  }

  @override
  String horizonEditorSummary(int maxDeg, int meanDeg, int percent) {
    return '最高 $maxDeg° · 平均 $meanDeg° · 遮蔽範圍 $percent%';
  }

  @override
  String get horizonEditorSectorsTitle => '八方位快速微調（各 45°）';

  @override
  String get horizonEditorChartSemantics =>
      '互動式地平線輪廓圖，方位角 0 到 360 度、遮蔽高度 0 到 90 度';

  @override
  String horizonEditorDecreaseSector(String dir) {
    return '$dir方遮蔽降低 5 度';
  }

  @override
  String horizonEditorIncreaseSector(String dir) {
    return '$dir方遮蔽提高 5 度';
  }

  @override
  String get skyPointerButton => '指天尋星';

  @override
  String get skyPointerTitle => '指天尋星';

  @override
  String get skyPointerHint => '將手機背面朝向夜空，依箭頭旋轉至目標方向。';

  @override
  String get skyPointerTargetLabel => '目標';

  @override
  String get skyPointerAimLabel => '目前指向';

  @override
  String get skyPointerSeparationLabel => '角距';

  @override
  String get skyPointerOnTarget => '已對準目標';

  @override
  String get skyPointerBehindNote => '目標在手機背面另一側，請轉身。';

  @override
  String skyPointerTurnLeft(String deg) {
    return '向左轉 $deg°';
  }

  @override
  String skyPointerTurnRight(String deg) {
    return '向右轉 $deg°';
  }

  @override
  String skyPointerRaise(String deg) {
    return '抬高 $deg°';
  }

  @override
  String skyPointerLower(String deg) {
    return '放低 $deg°';
  }

  @override
  String get skyPointerAligned => '方向一致';

  @override
  String get skyPointerBelowHorizon => '目標目前位於地平線以下，暫時無法直接指天觀測。';

  @override
  String get skyPointerOutsideWindow => '目前時間不在本晚計算時段內，改用計畫建議時刻位置。';

  @override
  String get skyPointerAccuracyLabel => '感測器精度';

  @override
  String get skyPointerAccuracyHigh => '高';

  @override
  String get skyPointerAccuracyMedium => '中';

  @override
  String get skyPointerAccuracyLow => '低';

  @override
  String get skyPointerAccuracyUnreliable => '不可靠';

  @override
  String get skyPointerAccuracyUnknown => '未知';

  @override
  String get skyPointerCalibrationHint => '請將手機在空中緩慢畫出 8 字形，以校正電子羅盤。';

  @override
  String get skyPointerMagneticNote => '已依所在地磁偏角換算成真北；附近有金屬或磁鐵仍可能偏差。';

  @override
  String get skyPointerDeclinationLabel => '磁偏角';

  @override
  String skyPointerDeclinationApplied(String deg) {
    return '$deg（已校正）';
  }

  @override
  String get skyPointerSourceRotationVector => '陀螺儀＋指南針融合';

  @override
  String get skyPointerSourceGeomagnetic => '加速度＋磁力計';

  @override
  String get skyPointerSourceAccelMag => '基礎磁力計';

  @override
  String get skyPointerSourceSimulated => '手動預覽';

  @override
  String get skyPointerWaitingSensor => '正在等待方向感測器資料…';

  @override
  String get skyPointerUnsupportedTitle => '此裝置無方向感測器';

  @override
  String get skyPointerUnsupportedBody =>
      '電腦或部分裝置缺乏陀螺儀與電子羅盤，無法即時指天。可改用下方手動拉桿預覽方位箭頭。';

  @override
  String get skyPointerPreviewHeading => '手動方向預覽';

  @override
  String get skyPointerPreviewAzimuth => '方位角';

  @override
  String get skyPointerPreviewAltitude => '仰角';

  @override
  String skyPointerReticleSemantics(String deg) {
    return '指天準星，目標角距 $deg 度';
  }

  @override
  String get horizonScanOpen => '手機掃描';

  @override
  String get horizonScanTitle => '掃描地平線';

  @override
  String get horizonScanHint => '直握手機，將背面沿著樹梢、建築或山脊邊緣慢慢轉一圈，自動記錄各方位遮蔽高度。';

  @override
  String get horizonScanStart => '開始掃描';

  @override
  String get horizonScanPause => '暫停掃描';

  @override
  String get horizonScanResume => '繼續掃描';

  @override
  String get horizonScanRecordPoint => '記錄此方向';

  @override
  String get horizonScanReset => '重設';

  @override
  String get horizonScanApply => '套用';

  @override
  String horizonScanCoverage(int covered, int total, int percent) {
    return '已掃描 $covered / $total 區段 · $percent%';
  }

  @override
  String get horizonScanComplete => '已完成 360° 掃描。確認輪廓無誤後即可套用。';

  @override
  String horizonScanPartialNote(int percent) {
    return '尚有 $percent% 方位未掃描；30° 以內的小缺口會以相鄰高度補齊，其餘未掃描方位視為無遮蔽。';
  }

  @override
  String horizonScanPartialMergeNote(int percent) {
    return '尚有 $percent% 方位未重掃，套用時將保留原有遮蔽輪廓。';
  }

  @override
  String get horizonScanStatusIdle => '準備就緒';

  @override
  String get horizonScanStatusRecording => '掃描中，請緩慢轉身';

  @override
  String get horizonScanStatusPaused => '已暫停';

  @override
  String get horizonScanStatusUnreliable => '電子羅盤精度不足，已暫停寫入以免記錄偏差；請先畫 8 字校正。';

  @override
  String get horizonScanUnsupportedTitle => '即時掃描需要手機方向感測器';

  @override
  String get horizonScanUnsupportedBody =>
      '此裝置沒有陀螺儀與電子羅盤，無法直接舉機掃描。可使用下方手動拉桿記錄測試點，或回到編輯器直接繪製輪廓。';

  @override
  String horizonScanDialSemantics(int percent) {
    return '360 度地平線掃描羅盤，已完成 $percent%';
  }

  @override
  String get horizonScanPanoramaSemantics => '即時地平線掃描輪廓圖，方位角 0 到 360 度';

  @override
  String get horizonScanCurrentAim => '目前指向';

  @override
  String get horizonScanRecordedPeak => '已記錄最高';

  @override
  String get horizonScanNoDeclination => '尚未設定地點座標，方位以磁北記錄，可能偏差十幾度；建議先填經緯度再掃描。';

  @override
  String get eventsNavLabel => '天象';

  @override
  String get eventsPageTitle => '近期天象';

  @override
  String get eventsNoSiteTitle => '尚未設定觀測地點';

  @override
  String get eventsNoSiteBody => '先選擇或新增地點，才能計算當地的升落仰角、月掩星時刻與月食可見性。';

  @override
  String get eventsOpenLocations => '前往地點設定';

  @override
  String get eventsHorizon30 => '30 天';

  @override
  String get eventsHorizon90 => '90 天';

  @override
  String get eventsHorizon180 => '180 天';

  @override
  String get eventsFilterAll => '全部';

  @override
  String get eventsFilterMeteor => '流星雨';

  @override
  String get eventsFilterConjunction => '合相／合月';

  @override
  String get eventsFilterOpposition => '衝日';

  @override
  String get eventsFilterElongation => '大距';

  @override
  String get eventsFilterOccultation => '月掩星';

  @override
  String get eventsFilterEclipse => '月食';

  @override
  String get eventsLoading => '正在計算近期天象…';

  @override
  String get eventsLoadFailed => '計算天象時發生問題，請再試一次。';

  @override
  String get eventsRetry => '重試';

  @override
  String get eventsEmptyTitle => '這段期間沒有符合條件的天象';

  @override
  String get eventsEmptyBody => '可以放寬查詢範圍或切換其他分類。';

  @override
  String get eventsLocalTimeLabel => '當地時間';

  @override
  String get eventsUtcTimeLabel => 'UTC';

  @override
  String get eventsDetailRate => '預估可見率';

  @override
  String eventsDetailRateValue(String rate, int zhr) {
    return '約 $rate 顆/時（ZHR $zhr）';
  }

  @override
  String eventsDetailRateVariable(String rate, int zhr) {
    return '約 $rate 顆/時（ZHR ~$zhr，年際波動大）';
  }

  @override
  String get eventsDetailRadiantPeak => '輻射點最高仰角';

  @override
  String get eventsDetailMoonImpact => '月光干擾';

  @override
  String get eventsDetailParentBody => '母體';

  @override
  String get eventsDetailSeparation => '最小角距';

  @override
  String get eventsDetailNightSeparation => '當晚最暗時角距';

  @override
  String get eventsDetailSunElongation => '距日角';

  @override
  String get eventsDetailAltitudes => '最接近時仰角';

  @override
  String get eventsDetailObservable => '夜間可觀測';

  @override
  String get eventsDetailDistance => '距離';

  @override
  String get eventsDetailMagnitude => '星等';

  @override
  String get eventsDetailDiameter => '視直徑';

  @override
  String get eventsDetailElongationAngle => '大距角';

  @override
  String get eventsDetailIllumination => '受光比例';

  @override
  String get eventsDetailTwilightAlt => '晨昏仰角';

  @override
  String get eventsDetailPolarNoTwilight => '極晝／極夜無晨昏';

  @override
  String get eventsDetailOccultationTimes => '掩入／復出';

  @override
  String get eventsDetailDuration => '持續時間';

  @override
  String get eventsDetailGrazing => '掠掩';

  @override
  String get eventsDetailImmersionLimb => '掩入位置';

  @override
  String get eventsLimbDark => '暗緣';

  @override
  String get eventsLimbBright => '亮緣';

  @override
  String eventsDurationMinutes(int minutes) {
    return '$minutes 分鐘';
  }

  @override
  String eventsTitleOpposition(String body) {
    return '$body衝日';
  }

  @override
  String eventsTitleOccultation(String star) {
    return '月掩$star';
  }

  @override
  String get eventsDetailEclipseKind => '月食類型';

  @override
  String get eventsDetailEclipseVisibility => '當地可見性';

  @override
  String get eventsDetailVisible => '可見';

  @override
  String get eventsDetailNotVisible => '當地不可見';

  @override
  String get eventsDetailPeakAlt => '食甚仰角';

  @override
  String get eventsDetailYes => '是';

  @override
  String get eventsDetailNo => '否';

  @override
  String get eventsSunSafetyWarning =>
      '這個天象離太陽很近。黃昏時要等太陽完全落到地平線下，清晨要在日出之前，才用雙筒、尋星鏡或望遠鏡搜尋；太陽還在地平線上時，不要把任何光學器材對準這一帶天空。';

  @override
  String get eventsOpenSolarSafety => '閱讀太陽安全指南';

  @override
  String get eventsMoonMinimal => '輕微';

  @override
  String get eventsMoonModerate => '中等';

  @override
  String get eventsMoonSevere => '嚴重';

  @override
  String get eventsElongationEast => '東大距（傍晚）';

  @override
  String get eventsElongationWest => '西大距（清晨）';

  @override
  String get eventsEclipsePenumbral => '半影月食';

  @override
  String get eventsEclipsePartial => '月偏食';

  @override
  String get eventsEclipseTotal => '月全食';

  @override
  String get eventsShowerQua => '象限儀座流星雨';

  @override
  String get eventsShowerLyr => '天琴座流星雨';

  @override
  String get eventsShowerEta => '寶瓶座 η 流星雨';

  @override
  String get eventsShowerSda => '寶瓶座 δ 南流星雨';

  @override
  String get eventsShowerPer => '英仙座流星雨';

  @override
  String get eventsShowerDra => '天龍座流星雨';

  @override
  String get eventsShowerOri => '獵戶座流星雨';

  @override
  String get eventsShowerSta => '金牛座南流星雨';

  @override
  String get eventsShowerNta => '金牛座北流星雨';

  @override
  String get eventsShowerLeo => '獅子座流星雨';

  @override
  String get eventsShowerGem => '雙子座流星雨';

  @override
  String get eventsShowerUrs => '小熊座流星雨';

  @override
  String get eventsTonightHeading => '今晚天象';

  @override
  String get eventsTonightEmpty => '今晚沒有特殊天象紀錄。';

  @override
  String get eventsTonightViewAll => '查看近期天象';

  @override
  String eventsTonightMore(int count) {
    return '另有 $count 項天象';
  }

  @override
  String get eventsMarathonTitle => '梅西耶馬拉松';

  @override
  String get eventsMarathonPrimeBadge => '最佳窗口';

  @override
  String get eventsMarathonShoulderBadge => '接近窗口';

  @override
  String get eventsMarathonOffBadge => '非當季';

  @override
  String get eventsMarathonPrimeBody =>
      '3 月中旬至 4 月初是北半球挑戰一晚看遍 110 個梅西耶天體的最佳時機，挑選新月前後出發。';

  @override
  String get eventsMarathonShoulderBody => '接近梅西耶馬拉松窗口，可先熟悉西南低空與黎明前人馬座一帶的目標順序。';

  @override
  String eventsMarathonOffBody(String start, int days) {
    return '下次最佳窗口為 $start（約 $days 天後），現在適合先練習熟悉較暗的目標。';
  }

  @override
  String get eventsMarathonSouthernNote =>
      '你在南半球，經典馬拉松的北天目標（如 M81、M82、M103）會偏低或在地平線下，可改以南天深空為主。';

  @override
  String eventsMarathonProgress(int observed, int total) {
    return '日誌已記錄 $observed / $total';
  }

  @override
  String get eventsMarathonOpenAchievements => '查看成就進度';

  @override
  String eventsMarathonMoonGood(int pct) {
    return '月光條件理想（照度 $pct%）';
  }

  @override
  String eventsMarathonMoonFair(int pct) {
    return '月光影響中等（照度 $pct%）';
  }

  @override
  String eventsMarathonMoonBright(int pct) {
    return '月光較亮（照度 $pct%），建議另擇新月前後';
  }

  @override
  String get satellitesPageTitle => '人造衛星過境';

  @override
  String get satellitesEntryTitle => '人造衛星過境';

  @override
  String get satellitesEntrySubtitle => '以 CelesTrak 軌道根數本機推算國際太空站、天宮與亮衛星過境。';

  @override
  String get satellitesEntryAction => '查看過境預報';

  @override
  String get satellitesRefreshTooltip => '更新軌道資料';

  @override
  String satellitesSourceAttribution(int count) {
    return '軌道來源：CelesTrak · $count 顆衛星';
  }

  @override
  String satellitesUpdatedAt(String time) {
    return '更新於 $time';
  }

  @override
  String get satellitesBadgeCached => '本機快取';

  @override
  String get satellitesBadgeOfflineCache => '離線快取';

  @override
  String get satellitesBadgeRateLimited => '2 小時內已更新';

  @override
  String satellitesStaleWarning(String days) {
    return '軌道資料已超過 $days 天，過境時刻可能偏差數分鐘，連網後建議更新。';
  }

  @override
  String get satellitesHorizon3 => '3 天';

  @override
  String get satellitesHorizon7 => '7 天';

  @override
  String get satellitesFilterAll => '全部亮星';

  @override
  String get satellitesFilterStations => '太空站';

  @override
  String get satellitesFilterBright => '明亮 ≤ 2 等';

  @override
  String get satellitesVisibleOnlyToggle => '僅顯示可見過境';

  @override
  String get satellitesStationBadge => '太空站';

  @override
  String get satellitesEclipsedBadge => '未受日照';

  @override
  String get satellitesLoadingTle => '正在下載 CelesTrak 軌道資料...';

  @override
  String get satellitesComputing => '正在計算衛星過境...';

  @override
  String get satellitesOfflineEmptyTitle => '尚未下載軌道資料';

  @override
  String get satellitesOfflineEmptyBody => '連網一次下載 CelesTrak 軌道根數後，即可離線推算過境時刻。';

  @override
  String get satellitesRetry => '重新嘗試';

  @override
  String get satellitesEmpty => '此範圍內沒有符合條件的衛星過境，可改看 7 天或關閉「僅顯示可見過境」。';

  @override
  String get satellitesDetailRise => '升起';

  @override
  String get satellitesDetailMax => '最高點';

  @override
  String get satellitesDetailSet => '落下';

  @override
  String get satellitesDetailSunlit => '日照時段';

  @override
  String get satellitesDetailDuration => '持續時間';

  @override
  String satellitesDetailRange(int km) {
    return '$km 公里';
  }

  @override
  String get satellitesDetailTleAge => '軌道資料齡';

  @override
  String satellitesDetailTleAgeDays(String days) {
    return '$days 天';
  }

  @override
  String get satellitesTrackLegend => '實線：可見 · 虛線：地影中或被地平線遮蔽';

  @override
  String get satellitesTrackNorth => '北';

  @override
  String get satellitesTrackSouth => '南';

  @override
  String get satellitesTrackEast => '東';

  @override
  String get satellitesTrackWest => '西';

  @override
  String satellitesPassDurationMinSec(int min, int sec) {
    return '$min 分 $sec 秒';
  }

  @override
  String get targetTypeComet => '彗星';

  @override
  String get targetTypeAsteroid => '小行星';

  @override
  String get minorBodiesPageTitle => '彗星與小行星';

  @override
  String get minorBodiesEntryTitle => '彗星與小行星';

  @override
  String get minorBodiesEntrySubtitle =>
      '依小行星中心（MPC）軌道根數本機推算位置與預估亮度，可加入今晚觀測清單。';

  @override
  String get minorBodiesEntryAction => '查看彗星與小行星';

  @override
  String get minorBodiesRefreshTooltip => '更新 MPC 軌道資料';

  @override
  String minorBodiesSourceAttribution(int comets, int asteroids) {
    return '軌道來源：Minor Planet Center · $comets 顆彗星、$asteroids 顆小行星';
  }

  @override
  String minorBodiesUpdatedAt(String time) {
    return '更新於 $time';
  }

  @override
  String get minorBodiesBadgeCached => '本機快取';

  @override
  String get minorBodiesBadgeOfflineCache => '離線快取';

  @override
  String get minorBodiesBadgeRateLimited => '2 小時內已更新';

  @override
  String minorBodiesStaleWarning(int days) {
    return '軌道資料已超過 $days 天，彗星位置與預估亮度可能偏差，連網後建議更新。';
  }

  @override
  String get minorBodiesFilterAll => '全部';

  @override
  String get minorBodiesFilterComets => '彗星';

  @override
  String get minorBodiesFilterAsteroids => '小行星';

  @override
  String minorBodiesFilterPinned(int count) {
    return '已加入清單 ($count)';
  }

  @override
  String minorBodiesMagLimit(int mag) {
    return '≤ $mag 等';
  }

  @override
  String get minorBodiesAboveHorizonToggle => '僅顯示今晚地平線以上';

  @override
  String get minorBodiesLoadingElements => '正在下載 MPC 軌道資料...';

  @override
  String get minorBodiesComputing => '正在推算今晚位置與亮度...';

  @override
  String get minorBodiesOfflineEmptyTitle => '尚未下載軌道資料';

  @override
  String get minorBodiesOfflineEmptyBody =>
      '連網一次下載小行星中心（MPC）的彗星與亮小行星軌道根數後，即可離線推算位置與亮度。';

  @override
  String get minorBodiesRetry => '重新嘗試';

  @override
  String get minorBodiesEmpty => '今晚沒有符合篩選條件的彗星或小行星，可放寬星等上限或關閉「僅顯示今晚地平線以上」。';

  @override
  String get minorBodiesAddToList => '加入清單';

  @override
  String get minorBodiesInList => '已在清單';

  @override
  String get minorBodiesBelowHorizonBadge => '地平線以下';

  @override
  String minorBodiesNearSunWarning(int deg) {
    return '距太陽僅 $deg°，切勿在無合格太陽濾鏡下以望遠鏡或雙筒在太陽附近搜尋。';
  }

  @override
  String minorBodiesPeakSummary(int alt, String dir, String time) {
    return '最高 $alt° $dir · $time';
  }

  @override
  String minorBodiesVisibleHours(String hours) {
    return '高於 10° 約 $hours 小時';
  }

  @override
  String get minorBodiesDetailRaDec => 'J2000 赤經／赤緯';

  @override
  String get minorBodiesDetailHelio => '日心距 (r)';

  @override
  String get minorBodiesDetailGeo => '地心距 (Δ)';

  @override
  String get minorBodiesDetailElongation => '距角';

  @override
  String get minorBodiesDetailPhase => '相位角';

  @override
  String get minorBodiesDetailEccentricity => '離心率 (e)';

  @override
  String minorBodiesDetailAu(String au) {
    return '$au AU';
  }

  @override
  String minorBodiesDetailDeg(String deg) {
    return '$deg°';
  }

  @override
  String get bestNightsTitle => '最佳夜晚';

  @override
  String get bestNightsOpenAction => '最佳夜晚日曆';

  @override
  String get bestNightsRange7 => '7 晚';

  @override
  String get bestNightsRange14 => '14 晚';

  @override
  String get bestNightsTopPick => '近期最佳夜晚';

  @override
  String get bestNightsWeightsNote =>
      '綜合評分結合天氣與月相暗夜；越遠的日子預報越不準，天氣比重從 65% 逐步降到 35%。尚未涵蓋預報的日期僅依月相評分。';

  @override
  String get bestNightsMoonOnlyNote => '目前沒有天氣預報，僅依月相與暗夜時段評分。';

  @override
  String get bestNightsMoonOnlyBadge => '僅月相';

  @override
  String get bestNightsRatingExcellent => '極佳';

  @override
  String get bestNightsRatingGood => '良好';

  @override
  String get bestNightsRatingFair => '普通';

  @override
  String get bestNightsRatingPoor => '偏弱';

  @override
  String get bestNightsRatingPolarDay => '永晝';

  @override
  String get bestNightsScoreLabel => '綜合評分';

  @override
  String get bestNightsMoonScoreLabel => '月相暗夜';

  @override
  String get bestNightsWeatherScoreLabel => '天氣條件';

  @override
  String get bestNightsMoonUpLabel => '暗夜月出比例';

  @override
  String get bestNightsMoonIllumLabel => '月面照度';

  @override
  String get bestNightsDarkWindowLabel => '暗夜時段';

  @override
  String bestNightsClearHoursValue(String hours) {
    return '晴朗約 $hours 小時';
  }

  @override
  String bestNightsCloudValue(int pct) {
    return '雲量 $pct%';
  }

  @override
  String get bestNightsOpenTonight => '查看這一晚的清單';

  @override
  String get bestNightsAllPolarDay => '此期間內目前地點沒有可用的暗夜時段。';

  @override
  String get bestNightsWeekdayMon => '一';

  @override
  String get bestNightsWeekdayTue => '二';

  @override
  String get bestNightsWeekdayWed => '三';

  @override
  String get bestNightsWeekdayThu => '四';

  @override
  String get bestNightsWeekdayFri => '五';

  @override
  String get bestNightsWeekdaySat => '六';

  @override
  String get bestNightsWeekdaySun => '日';

  @override
  String get bestNightsWeatherWeightLabel => '天氣比重';

  @override
  String bestNightsCellSemantics(String date, int score, String rating) {
    return '$date，綜合評分 $score，$rating';
  }

  @override
  String get fovSimOpenButton => '視野模擬';

  @override
  String get fovSimTitle => '視野模擬';

  @override
  String get fovSimModeCamera => '相機';

  @override
  String get fovSimModeEyepiece => '目鏡';

  @override
  String get fovSimNoOpticsHint =>
      '目前設備尚未填寫焦距或口徑，缺少的部分暫以焦距 400 mm、口徑 80 mm 代入。';

  @override
  String get fovSimNoCameraHint => '目前設備尚未設定相機感光元件，暫以全片幅（36×24 mm、5.9 µm）參考。';

  @override
  String get fovSimEyepieceLabel => '目鏡焦距';

  @override
  String get fovSimAfovLabel => '視場角 (AFOV)';

  @override
  String get fovSimRotationLabel => '旋轉角度';

  @override
  String get fovSimRotateReset => '0°';

  @override
  String get fovSimRotate90 => '+90°';

  @override
  String get fovSimDragHint => '在圖面上左右拖曳或拉動滑桿，可旋轉構圖框。';

  @override
  String get fovSimFovSizeLabel => '視野範圍';

  @override
  String get fovSimMagnificationLabel => '倍率';

  @override
  String get fovSimImageScaleLabel => '取樣率';

  @override
  String get fovSimSamplingLabel => '取樣評估';

  @override
  String get fovSimSamplingOptimal => '適中';

  @override
  String get fovSimSamplingOversampled => '過採樣';

  @override
  String get fovSimSamplingUndersampled => '欠採樣';

  @override
  String get fovSimFitsLabel => '目標構圖';

  @override
  String get fovSimFitsYes => '可完整容納';

  @override
  String get fovSimFitsTight => '超出視野框';

  @override
  String get fovSimStarCountLabel => '目錄星數';

  @override
  String get fovSimLoadError => '無法載入星表資料，僅顯示構圖框與參考刻度。';

  @override
  String fovSimCanvasSemantics(String target, String deg, int stars) {
    return '以 $target 為中心的視野模擬圖，旋轉 $deg 度，顯示 $stars 顆星點';
  }

  @override
  String get fovSimNorth => '北';

  @override
  String get fovSimEast => '東';

  @override
  String get starHopOpenButton => '尋星路線';

  @override
  String get starHopTitle => '尋星路線';

  @override
  String get starHopFinderLabel => '尋星鏡視野';

  @override
  String get starHopPresetEyepiece => '1.5° 低倍目鏡';

  @override
  String get starHopPresetFinder => '5° 尋星鏡';

  @override
  String get starHopPresetBinocular => '7° 雙筒';

  @override
  String get starHopShowCircles => '顯示視野圈';

  @override
  String get starHopAnchorLabel => '起點亮星';

  @override
  String get starHopStepsLabel => '跳星步數';

  @override
  String starHopStepsValue(int count, String total, String direct) {
    return '$count 步 · 共 $total°（直線 $direct°）';
  }

  @override
  String get starHopStepsHeading => '逐步跳星';

  @override
  String get starHopStepHint =>
      '點選任一步驟可在星圖上標示該段路線與視野圈。方向以天球座標為準：北是朝北極星的方向，東是星星升起的那一側。';

  @override
  String starHopLegDetail(
    String direction,
    String pa,
    String dist,
    String fields,
  ) {
    return '往天球$direction（位置角 $pa°）移動 $dist° · 約 $fields 個視野';
  }

  @override
  String starHopAnchorRelaxedNotice(String star, String mag) {
    return '目標附近沒有 3.5 等以上的亮星，已改以較暗的 $star（$mag 等）作為起點。';
  }

  @override
  String starHopAnchorRelaxedAltitudeNotice(String star, String mag) {
    return '附近較亮的星這個時間都太低，已改以較暗但夠高的 $star（$mag 等）作為起點。';
  }

  @override
  String starHopAnchorLowNotice(String star, String alt) {
    return '這個時間附近沒有夠高的亮星可當起點，$star 只有 $alt° 高，可能被地景擋住。';
  }

  @override
  String get starHopLoadError => '無法載入星表資料，請稍後再試。';

  @override
  String get starHopNoRoute => '這片天區缺少可用的目錄參考星，無法規劃跳星路線。';

  @override
  String get starHopLoading => '正在規劃尋星路線…';

  @override
  String starHopCanvasSemantics(
    String anchor,
    String target,
    int steps,
    String total,
  ) {
    return '從 $anchor 到 $target 的尋星路線圖，共 $steps 步，總計 $total 度';
  }

  @override
  String get starHopCardinalN => '北';

  @override
  String get starHopCardinalNE => '東北';

  @override
  String get starHopCardinalE => '東';

  @override
  String get starHopCardinalSE => '東南';

  @override
  String get starHopCardinalS => '南';

  @override
  String get starHopCardinalSW => '西南';

  @override
  String get starHopCardinalW => '西';

  @override
  String get starHopCardinalNW => '西北';

  @override
  String get milkyWayEntryTitle => '銀河指南';

  @override
  String get milkyWayEntrySubtitle => '銀河核心升落、中天、銀河拱橋最佳時段與年度季候';

  @override
  String get milkyWayPageTitle => '銀河指南';

  @override
  String get milkyWayLoading => '正在計算銀河核心與拱橋時段…';

  @override
  String get milkyWayPrevNight => '前一晚';

  @override
  String get milkyWayNextNight => '下一晚';

  @override
  String get milkyWayRatingExcellent => '極佳';

  @override
  String get milkyWayRatingGood => '良好';

  @override
  String get milkyWayRatingFair => '普通';

  @override
  String get milkyWayRatingPoor => '偏弱';

  @override
  String get milkyWayRatingNotVisible => '不可見';

  @override
  String get milkyWayPolarDayNotice => '這一天為極晝，太陽不會落下，無法觀測銀河。';

  @override
  String get milkyWayNeverRisesNotice => '這個緯度的銀河核心終年都在地平線以下。';

  @override
  String get milkyWayCoreHeading => '銀河核心（人馬座 A*）';

  @override
  String get milkyWayCoreRiseLabel => '核心升起';

  @override
  String get milkyWayCoreTransitLabel => '核心中天';

  @override
  String get milkyWayCoreSetLabel => '核心落下';

  @override
  String get milkyWayCoreWindowLabel => '暗夜可用時段';

  @override
  String get milkyWayCoreNoWindow => '暗夜時段內核心未高於可用仰角門檻';

  @override
  String milkyWayCoreDuration(int hours, int minutes) {
    return '$hours 小時 $minutes 分';
  }

  @override
  String get milkyWayMoonLabel => '午夜月相';

  @override
  String get milkyWayMoonDownAllWindow => '整段時段月亮都在地平線下';

  @override
  String milkyWayMoonUpDetail(int pct, int sep) {
    return '時段內 $pct% 無月光 · 最近距核心 $sep°';
  }

  @override
  String milkyWayBortleWarning(int bortle) {
    return '當地光害約為 Bortle $bortle，銀河核心對比會明顯下降，建議往較暗空處移動。';
  }

  @override
  String get milkyWayChartHeading => '核心高度曲線';

  @override
  String get milkyWayChartSemantics => '整晚銀河核心高度變化曲線';

  @override
  String get milkyWayChartLegendCore => '核心高度';

  @override
  String get milkyWayChartLegendThreshold => '10° 可用線';

  @override
  String get milkyWayArchHeading => '銀河拱橋全景';

  @override
  String get milkyWayArchBestWindow => '最佳時段';

  @override
  String get milkyWayArchPeakLabel => '最佳時刻';

  @override
  String get milkyWayArchBandAltLabel => '銀河帶最高仰角';

  @override
  String get milkyWayArchCoreAltLabel => '核心高度與方位';

  @override
  String get milkyWayArchDirectionRising => '東昇拱橋（偏東）';

  @override
  String get milkyWayArchDirectionSetting => '西落拱橋（偏西）';

  @override
  String get milkyWayArchScoreLabel => '適合度';

  @override
  String get milkyWayArchNone => '今晚沒有適合的銀河拱橋時段，可能太高直切天頂、太低、受月光影響或被地平線遮蔽。';

  @override
  String get milkyWaySeasonHeading => '12 個月季候總覽';

  @override
  String get milkyWaySeasonHint => '每個月以接近新月的那一晚試算，點選列可直接跳到該晚。';

  @override
  String milkyWayMonthCoreHours(String hours) {
    return '$hours 時';
  }

  @override
  String milkyWayAzFormat(String az, String dir) {
    return '$az°（$dir）';
  }

  @override
  String milkyWayAltFormat(String alt) {
    return '$alt°';
  }

  @override
  String get accountTitle => '帳號';

  @override
  String get accountSettingsEntryDesc => '選用的帳號登入設定。不登入也能離線使用全部核心功能。';

  @override
  String accountSettingsEntrySignedIn(String email) {
    return '已登入：$email';
  }

  @override
  String get accountSettingsEntryOffline => '離線模式（尚未設定 Firebase）';

  @override
  String get accountStatusHeading => '帳號狀態';

  @override
  String get accountStatusOfflineTitle => '離線模式';

  @override
  String get accountStatusOfflineBody =>
      '帳號與同步是選用功能，需要你自己的免費 Firebase 專案。不設定也沒關係，夜空清單、太陽觀測、光譜、觀測日誌與匯出功能都可以離線使用。';

  @override
  String get accountStatusInvalidConfigTitle => '無法讀取 Firebase 設定';

  @override
  String get accountStatusInvalidConfigBody =>
      'Firebase 設定內容有誤，帳號功能暫時停用；其他功能照常離線使用。';

  @override
  String get accountStatusSignedOut => '尚未登入。登入為選用功能，可繼續離線使用。';

  @override
  String get accountStatusSignedIn => '已登入';

  @override
  String get accountOfflineRefreshPending => '離線中，連上網路後會自動更新登入狀態。';

  @override
  String get accountSessionOnlyNotice => '本次啟動無法寫入本機設定，關閉程式後登入狀態將不會保留。';

  @override
  String get accountModeSignIn => '登入';

  @override
  String get accountModeSignUp => '建立帳號';

  @override
  String get accountEmailLabel => '電子郵件';

  @override
  String get accountEmailHint => 'observer@example.com';

  @override
  String get accountPasswordLabel => '密碼';

  @override
  String get accountPasswordHint => '至少 6 個字元';

  @override
  String get accountDisplayNameLabel => '顯示名稱（選填）';

  @override
  String get accountDisplayNameHint => '顯示於個人帳號資訊';

  @override
  String get accountShowPasswordTooltip => '顯示密碼';

  @override
  String get accountHidePasswordTooltip => '隱藏密碼';

  @override
  String get accountSignInButton => '登入';

  @override
  String get accountSignUpButton => '建立帳號';

  @override
  String get accountForgotPasswordButton => '重設密碼';

  @override
  String get accountGoogleSignInButton => '使用 Google 登入';

  @override
  String get accountGoogleHint => '將開啟系統瀏覽器完成安全驗證。';

  @override
  String get accountGoogleWaiting => '已在瀏覽器開啟登入頁，完成後回到這裡。';

  @override
  String get accountGoogleCancelButton => '取消';

  @override
  String get accountProfileHeading => '帳號資訊';

  @override
  String get accountProfileEmailLabel => '電子郵件';

  @override
  String get accountProfileNameLabel => '顯示名稱';

  @override
  String get accountProfileProviderLabel => '登入方式';

  @override
  String get accountProviderPassword => '電子郵件與密碼';

  @override
  String get accountProviderGoogle => 'Google';

  @override
  String get accountSignOutButton => '登出';

  @override
  String get accountSignOutDialogTitle => '確定登出？';

  @override
  String get accountSignOutDialogBody =>
      '本機安全儲存區中的登入權杖將被清除；你已儲存的觀測地點、設備與觀測日誌會完整保留在這台裝置上。';

  @override
  String get accountSignOutConfirm => '登出';

  @override
  String get accountResetDialogTitle => '重設密碼';

  @override
  String get accountResetDialogBody => '輸入你的帳號電子郵件，系統將寄出密碼重設連結。';

  @override
  String get accountResetSendButton => '寄送重設信';

  @override
  String get accountSecurityNoteHeading => '憑證保存方式';

  @override
  String get accountSecurityNoteBody =>
      '本機不會儲存你的密碼。登入權杖只存放在作業系統安全儲存區（Windows 認證管理員或 Android Keystore），登出時會一併清除。登入與重設密碼會把電子郵件（與密碼）透過 HTTPS 送到 Google Firebase 驗證服務；Star Note 本身不保存密碼。';

  @override
  String get accountFeedbackSignedIn => '已完成登入。';

  @override
  String get accountFeedbackSignedUp => '帳號已建立並登入。';

  @override
  String get accountFeedbackSignedOut => '已登出，本機資料仍保留於裝置上。';

  @override
  String accountFeedbackResetSent(String email) {
    return '已寄出密碼重設信至 $email。';
  }

  @override
  String get accountErrorNotConfigured => '尚未設定 Firebase，無法使用帳號功能。';

  @override
  String get accountErrorInvalidEmail => '請輸入有效的電子郵件地址。';

  @override
  String get accountErrorWeakPassword => '密碼至少需要 6 個字元。';

  @override
  String get accountErrorEmailInUse => '這個電子郵件已註冊過帳號。';

  @override
  String get accountErrorInvalidCredentials => '電子郵件或密碼不正確。';

  @override
  String get accountErrorUserDisabled => '此帳號目前已被停用。';

  @override
  String get accountErrorTooManyRequests => '嘗試次數過多，請稍候再試。';

  @override
  String get accountErrorSessionExpired => '登入工作階段已失效，請重新登入。';

  @override
  String get accountErrorNetwork => '無法連線或逾時，請檢查網路後再試。';

  @override
  String get accountErrorCancelled => '已取消登入。';

  @override
  String get accountErrorOAuthNotConfigured => '尚未設定 Google 登入。';

  @override
  String get accountErrorOAuthFailed => '無法完成 Google 登入驗證，請再試一次。';

  @override
  String get accountErrorStorage => '無法存取此裝置的系統安全儲存區。';

  @override
  String get accountErrorService => '驗證服務回傳異常，請稍後再試。';

  @override
  String get accountOAuthPageReceived => '已收到登入結果，你可以關閉此分頁並返回 Star Note。';

  @override
  String get accountOAuthPageCancelled => '已取消登入，你可以關閉此分頁並返回 Star Note。';

  @override
  String get accountOAuthPageFailed => '無法完成登入，你可以關閉此分頁並返回 Star Note。';

  @override
  String get accountOAuthPageVerificationFailed => '登入驗證失敗，請回到 Star Note 重新嘗試。';

  @override
  String get accountOAuthPageAlreadyCompleted => '登入已完成，你可以關閉此分頁。';

  @override
  String get accountSyncHeading => '雲端同步';

  @override
  String get accountSyncStatusLabel => '同步狀態';

  @override
  String get accountSyncStatusSynced => '已同步';

  @override
  String get accountSyncStatusSyncing => '同步中…';

  @override
  String get accountSyncStatusPending => '有變更等待同步';

  @override
  String get accountSyncStatusOfflineQueued => '離線中 · 變更已暫存於本機佇列';

  @override
  String get accountSyncStatusBackoff => '暫時延後 · 請稍候再試';

  @override
  String get accountSyncStatusNeedsMergeConfirmation => '同步前需要確認資料歸屬';

  @override
  String get accountSyncStatusUnauthorized => '登入狀態已失效 · 請重新登入以繼續同步';

  @override
  String get accountSyncStatusError => '無法完成同步';

  @override
  String get accountSyncStatusLocalOnly => '本次啟動僅使用本機儲存，無法同步';

  @override
  String get accountSyncSignedOutNotice =>
      '未登入時不會進行雲端同步。你儲存的觀測地點、設備與觀測日誌皆完整保留在這台裝置上。';

  @override
  String get accountSyncLastSyncedLabel => '上次同步';

  @override
  String get accountSyncLastSyncedNever => '尚未同步';

  @override
  String get accountSyncPendingLabel => '待同步筆數';

  @override
  String get accountSyncPendingNone => '無';

  @override
  String accountSyncPendingCount(int count) {
    return '$count 筆待同步';
  }

  @override
  String get accountSyncAutoHint => '登入期間會自動同步：App 啟動、回到 App，以及資料變更約 30 秒後。';

  @override
  String get accountSyncOfflineQueueHint => '變更已安全寫入本機資料庫，待連上網路並同步後即會上傳。';

  @override
  String accountSyncRetryHint(String time) {
    return '約 $time 後會自動重試，也可以手動按立即同步。';
  }

  @override
  String get accountSyncMergeWarning =>
      '這台裝置上有另一個帳號留下的地點、設備與日誌。同步後它們會上傳到目前登入的帳號。';

  @override
  String get accountSyncMergeConfirmButton => '合併並同步';

  @override
  String get accountSyncMergeCancelButton => '先不要';

  @override
  String accountSyncSummaryResult(int pulled, int pushed) {
    return '已拉取 $pulled 筆 · 已推送 $pushed 筆';
  }

  @override
  String get accountSyncSummaryUpToDate => '已完成檢查 · 與雲端一致';

  @override
  String get accountSyncNowButton => '立即同步';

  @override
  String get accountSyncNowBusyButton => '同步中…';

  @override
  String get accountSyncErrorOffline => '無法連線至同步伺服器，本機變更已安全排入離線佇列。';

  @override
  String get accountSyncErrorRateLimited => '已達伺服器請求速率上限，請稍候再試。';

  @override
  String get accountSyncErrorUnauthorized => '無法驗證登入工作階段，請重新登入以恢復同步。';

  @override
  String get accountSyncErrorServer => '同步服務暫時異常，請稍後再試。';

  @override
  String get accountSyncErrorInvalidData => '部分雲端資料格式無法辨識，本機資料未受影響。';

  @override
  String get accountSyncPrivacyLabel => '地點座標精度';

  @override
  String accountSyncPrivacyFuzzed(String precision) {
    return '上傳前模糊至 $precision';
  }

  @override
  String get accountSyncPrivacyExact => '上傳精確座標';

  @override
  String get accountSyncPrivacyManageButton => '隱私設定';

  @override
  String get accountSyncThumbnailsTitle => '同步日誌照片縮圖';

  @override
  String get accountSyncThumbnailsDesc =>
      '預設關閉。原始照片只留在這台裝置；開啟後會另外產生 64 KiB 以內、去除拍攝資訊（含 GPS）的縮圖上傳。';

  @override
  String get accountSyncQuotaHeading => '免費額度用量提醒';

  @override
  String get accountSyncQuotaBody =>
      'Firebase Spark 免費方案每日提供 50,000 次讀取、20,000 次寫入與 1 GiB 儲存空間。一般個人觀測清單與日誌只會用掉極小比例；開啟照片縮圖會增加讀取與空間用量。若達每日上限，同步會暫停直到額度重置，本機資料不受影響。';

  @override
  String get firebaseSettingsEntryAction => 'Firebase 設定';

  @override
  String get firebaseSettingsTitle => 'Firebase 設定';

  @override
  String get firebaseSettingsIntro =>
      '登入與同步使用你自己的 Firebase 專案。個人使用免費方案就夠，不需要信用卡。';

  @override
  String get firebaseSettingsStatusNotSet => '尚未儲存專案。';

  @override
  String firebaseSettingsStatusSaved(String projectId) {
    return '已儲存的專案：$projectId';
  }

  @override
  String get firebaseSettingsProjectIdLabel => '專案 ID';

  @override
  String get firebaseSettingsWebApiKeyLabel => '網路 API 金鑰';

  @override
  String get firebaseSettingsGoogleOptional =>
      '選填：只有要用 Google 登入時才需要。留空就用電子郵件登入。';

  @override
  String get firebaseSettingsClientIdLabel => 'Google 用戶端 ID';

  @override
  String get firebaseSettingsClientSecretLabel => 'Google 用戶端密鑰';

  @override
  String get firebaseSettingsSaveAction => '儲存設定';

  @override
  String get firebaseSettingsDeleteAction => '刪除設定';

  @override
  String get firebaseSettingsDeleteDialogTitle => '刪除 Firebase 設定？';

  @override
  String get firebaseSettingsDeleteDialogBody =>
      '會登出帳號並停止同步。這台裝置與你 Firebase 專案裡的觀測資料都會保留。';

  @override
  String get firebaseSettingsFeedbackSaved => '已儲存。重新開啟 Star Note 後就能登入。';

  @override
  String get firebaseSettingsFeedbackDeleted => '已刪除。重新開啟 Star Note 後生效。';

  @override
  String get firebaseSettingsFeedbackInvalidProjectId =>
      '請檢查專案 ID：只能有小寫英文、數字與連字號，例如 star-note-12345。';

  @override
  String get firebaseSettingsFeedbackInvalidWebApiKey =>
      '請填入網路 API 金鑰，中間不能有空白。';

  @override
  String get firebaseSettingsFeedbackInvalidGoogleClient =>
      'Google 用戶端 ID 與密鑰中間不能有空白。';

  @override
  String get firebaseSettingsFeedbackStorageError =>
      '系統安全儲存區拒絕這次變更。設定沒有寫進任何一般檔案。';

  @override
  String get firebaseSettingsFeedbackRulesCopied => '已複製安全規則。';

  @override
  String firebaseSettingsFeedbackLinkFailed(String url) {
    return '無法開啟瀏覽器，請自行前往 $url';
  }

  @override
  String get firebaseSettingsStepsHeading => '建立專案的步驟';

  @override
  String get firebaseSettingsStepsBody =>
      '1. 開啟 Firebase 主控台並建立專案，不需要 Google Analytics。\n2. 在 Authentication 啟用「電子郵件/密碼」。\n3. 以正式版模式建立 Firestore 資料庫，把安全規則貼到「規則」分頁並發布。\n4. 在專案設定找到專案 ID 與網路 API 金鑰，填到上面的欄位。';

  @override
  String get firebaseSettingsOpenConsoleAction => '開啟 Firebase 主控台';

  @override
  String get firebaseSettingsCopyRulesAction => '複製安全規則';

  @override
  String get firebaseSettingsStorageNote => '這些設定只存在這台裝置的系統安全儲存區，每台裝置都要各填一次。';

  @override
  String get tonightCategoryDoubleStar => '雙星';

  @override
  String get tonightCategoryVariableStar => '變星';

  @override
  String get targetTypeDoubleStar => '雙星';

  @override
  String get targetTypeVariableStar => '變星';

  @override
  String get targetTypeVariableEstimated => '變星（亮度為估計）';

  @override
  String get targetTypeDoubleEstimated => '雙星（亮度為估計）';

  @override
  String targetCardSeparation(String value) {
    return '角距 $value″';
  }

  @override
  String get targetExpectDouble => '兩顆星緊鄰在一起，可以比比看亮度和顏色。';

  @override
  String get targetExpectDoubleUnsplit => '這套器材在一般視寧度下分不開，只會看到一顆星。';

  @override
  String get targetExpectVariable => '和附近亮度已知的星比一比，隔幾晚再看一次。';

  @override
  String variableEstimateValue(String magnitude) {
    return '約 $magnitude（估計）';
  }

  @override
  String variableRangeValue(String brightest, String faintest) {
    return '$brightest 到 $faintest 等';
  }

  @override
  String get targetDetailDoubleHeading => '雙星資料';

  @override
  String get targetDetailVariableHeading => '變星資料';

  @override
  String get targetDetailSeparation => '角距';

  @override
  String get targetDetailPositionAngle => '位置角（北往東）';

  @override
  String get targetDetailPairMagnitudes => '兩星亮度';

  @override
  String get targetDetailMeasured => '量測年份';

  @override
  String get targetDetailOtherPairs => '其他成分';

  @override
  String get targetDetailSplit => '用這套器材';

  @override
  String get targetDetailSplitYes => '可以分開';

  @override
  String get targetDetailSplitNo => '太近，分不開';

  @override
  String get targetDetailSplitFaint => '角距夠寬，但今晚看不到伴星';

  @override
  String get targetDetailVariableType => '光變類型（VSX）';

  @override
  String get targetDetailPeriod => '週期';

  @override
  String targetDetailPeriodDays(String days) {
    return '$days 天';
  }

  @override
  String get targetDetailRange => '光變範圍';

  @override
  String get targetDetailTonight => '今晚亮度';

  @override
  String get variableNoEstimate => '依星表資料無法估計';

  @override
  String get variableEstimateCaveat => '依星表週期推算，實際亮度和食甚時間可能差很多，請不要當作預報。';

  @override
  String get doubleStarSource =>
      '資料：Washington Double Star Catalog（美國海軍天文台），經 CDS VizieR。';

  @override
  String get variableStarSource =>
      '資料：AAVSO International Variable Star Index (VSX)，經 CDS VizieR。';

  @override
  String get privacySettingsEntryDescLocal => '分享時的地點隱私、白話隱私說明與已匯入清單。';

  @override
  String get privacyNoticeSitesBodyLocal => '分享清單預設不包含地點名稱與座標，除非你自己選擇加入。';

  @override
  String get privacyNoticePhotosBodyLocal => '附加的照片與草圖會複製到 App 私有資料夾，不會上傳。';

  @override
  String get privacyNoticeKeysTitleLocal => 'API 金鑰';

  @override
  String get privacyNoticeKeysBodyLocal =>
      '若你啟用 AI 觀測導覽，你的 Anthropic API 金鑰只存在系統安全儲存區（Windows 認證管理員、Android Keystore），不會寫進設定檔與紀錄檔，只在使用導覽或整理筆記時傳給 api.anthropic.com。';

  @override
  String get privacyNoticeNetworkBodyLocal =>
      'Star Note 不含分析追蹤、廣告或第三方統計 SDK。只有在使用對應功能時才會連線：Open-Meteo 天氣預報（可於設定關閉，座標會取整至 0.01°）、手動地名搜尋（Nominatim）、開啟地圖點選時的 OpenStreetMap 圖磚、太陽頁的 NOAA／SDO／GONG 資料、開啟衛星過境頁時的 CelesTrak 軌道資料、開啟彗星與小行星頁時的 Minor Planet Center 軌道資料、可選的版本檢查，以及你自行輸入金鑰後才會使用的 Claude AI 導覽（api.anthropic.com，送出你的提問與今晚觀測摘要，座標取整至 0.01°，不含地點名稱；請它整理日誌筆記時只送筆記全文、目標名稱與觀測條件，不含地點、座標、照片和草圖）。開啟系統通知後，提醒也會在 App 執行中（Android 含背景）自行檢查：依相同的天氣設定下載預報；若曾用過衛星過境頁，也會更新 CelesTrak 軌道資料。';

  @override
  String get mapSkyGlowToggle => '光害圖層';

  @override
  String get mapSkyGlowLegendTitle => 'Bortle 等級：數字越大，天空越亮';

  @override
  String get mapSkyGlowNoData => '無資料';

  @override
  String get mapSkyGlowCredit => '光害資料：Falchi 等人（2016），CC BY-NC 4.0';

  @override
  String get mapSkyGlowFailed => '無法讀取光害資料。';

  @override
  String get aboutTitle => '關於與授權';

  @override
  String aboutVersion(String version) {
    return '版本 $version';
  }

  @override
  String get aboutIntro => 'Star Note 完全免費，不作商業用途。以下是它用到的資料與程式。';

  @override
  String get aboutPackageLicences => '套件與字型的授權全文';

  @override
  String get aboutDataHeading => 'App 內附的資料';

  @override
  String get aboutOnlineHeading => '連線服務';

  @override
  String get aboutSoftwareHeading => '程式與字型';

  @override
  String aboutLicence(String licence) {
    return '授權：$licence';
  }

  @override
  String get aboutLicenceNotStated => '授權：沒有查到明確條款，在此註明出處；使用條件以提供者為準。';

  @override
  String aboutLinkFailed(String url) {
    return '無法開啟瀏覽器，請自行前往 $url';
  }

  @override
  String get creditOpenNgc => '深空天體目錄（梅西耶、NGC、IC）。經轉換格式、篩選並加上中文名稱，成果以相同授權釋出。';

  @override
  String get creditHyg => '亮星與光譜型。經轉換格式、篩選並加上中文名稱，以相同授權釋出。';

  @override
  String get creditStellarium => '部分恆星的中國星官名，取自中國星空文化並轉為繁體。';

  @override
  String get creditBsc => '更正 24 顆恆星的光譜型。';

  @override
  String get creditWds => '雙星資料，篩選自美國海軍天文台維護的目錄。僅供非商業使用。';

  @override
  String get creditVsx => '變星資料，篩選自 AAVSO 營運的資料庫。僅供非商業使用。';

  @override
  String get creditVizier => '雙星與變星資料經由 VizieR 目錄查詢服務取得。';

  @override
  String get creditSkyGlow => '光害格網，由 30 角秒縮減為 3 角分。僅限非商業使用。';

  @override
  String get creditTimeZoneBoundaries =>
      '由座標判斷時區。邊界資料衍生自 OpenStreetMap，© OpenStreetMap 貢獻者。';

  @override
  String get creditIana => '時區與夏令時間規則。';

  @override
  String get creditImo => '流星雨的參數。';

  @override
  String get creditHerschel => 'Herschel 400 進度所用的天體清單，取自維基百科表格與聯盟的紙本手冊。';

  @override
  String get creditOsm => '地圖選點的圖磚。© OpenStreetMap 貢獻者。';

  @override
  String get creditNominatim => '地名搜尋。地點資料 © OpenStreetMap 貢獻者。';

  @override
  String get creditOpenMeteo => '天氣預報。天氣資料來自 Open-Meteo.com。';

  @override
  String get creditNoaa => '太陽黑子活動區與 X 射線閃焰。';

  @override
  String get creditSdo => '太陽參考影像。';

  @override
  String get creditGong => '太陽 H-alpha 參考影像。';

  @override
  String get creditCelesTrak => '衛星過境所用的軌道根數。';

  @override
  String get creditMpc => '彗星與小行星的軌道根數。';

  @override
  String get creditClaude => '選用的 AI 導覽，使用你自己的金鑰。';

  @override
  String get creditAstronomyEngine => '太陽、月亮與行星的位置，升落時間。';

  @override
  String get creditSgp4 => '推算衛星位置的方法，在本 App 內重新實作。';

  @override
  String get creditFontFraunces => '英文標題字型。';

  @override
  String get creditFontPlex => '內文與數字字型。';

  @override
  String get creditFontNotoSerif => '中文標題字型。';

  @override
  String get jupiterMoonsHeading => '木星的衛星';

  @override
  String get jupiterTimeLabel => '顯示時間';

  @override
  String get jupiterDiagramLabel => '木星與四大衛星示意圖';

  @override
  String get jupiterOrientation => '北在上、東在左，是肉眼看天空的方向。望遠鏡裡可能上下顛倒或左右相反。';

  @override
  String get jupiterMoonIo => '木衛一';

  @override
  String get jupiterMoonEuropa => '木衛二';

  @override
  String get jupiterMoonGanymede => '木衛三';

  @override
  String get jupiterMoonCallisto => '木衛四';

  @override
  String jupiterMoonEast(String radii) {
    return '東 $radii';
  }

  @override
  String jupiterMoonWest(String radii) {
    return '西 $radii';
  }

  @override
  String get jupiterMoonTransit => '在木星盤面前方';

  @override
  String get jupiterMoonOcculted => '在木星後方，看不到';

  @override
  String get jupiterMoonEclipsed => '在木星影子裡，看不到';

  @override
  String get jupiterRadiiNote => '數字是離木星中心的距離，以木星半徑為單位。';

  @override
  String get redSpotHeading => '大紅斑經過盤面中央';

  @override
  String redSpotTransit(int altitude) {
    return '木星高度 $altitude°';
  }

  @override
  String get redSpotNone => '今晚日落到日出之間，木星在地平線上時大紅斑沒有經過中央。';

  @override
  String redSpotCaveat(int longitude, String date, String drift) {
    return '時間是估計值，可能差 10 分鐘以上，因為大紅斑會漂移。依 $date 量到的系統 II 經度 $longitude°、每 30 天漂移 $drift° 推算。前後約 50 分鐘內都看得到。';
  }

  @override
  String redSpotStale(String date) {
    return '不列出時間：這個版本使用的大紅斑經度是 $date 量的，離這一晚太久，推算不可靠。';
  }

  @override
  String get saturnRingsHeading => '土星環';

  @override
  String get saturnTiltLabel => '傾角';

  @override
  String get saturnFaceLabel => '看到的面';

  @override
  String get saturnFaceNorth => '北面';

  @override
  String get saturnFaceSouth => '南面';

  @override
  String get saturnEdgeOn => '幾乎是側面對著我們，土星環只剩一條細線，甚至看不到。';

  @override
  String get moonFeaturesHeading => '晨昏線附近的月面地標';

  @override
  String moonFeaturesTime(String time) {
    return '以 $time 計算，是今晚天黑後月亮最高的時候。';
  }

  @override
  String get moonFeaturesMoonDown => '今晚天黑時，月亮沒有升到 10° 以上。';

  @override
  String get moonFeaturesNone => '今晚清單裡的地標都不在晨昏線附近。';

  @override
  String moonFeatureSunrise(int altitude) {
    return '當地剛日出，太陽高度 $altitude°';
  }

  @override
  String moonFeatureSunset(int altitude) {
    return '當地快日落，太陽高度 $altitude°';
  }

  @override
  String moonFeaturePlace(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'n': '盤面北側',
      's': '盤面南側',
      'e': '盤面東側',
      'w': '盤面西側',
      'ne': '盤面東北',
      'nw': '盤面西北',
      'se': '盤面東南',
      'sw': '盤面西南',
      'other': '盤面中央',
    });
    return '$_temp0';
  }

  @override
  String get moonFeaturesOrientation =>
      '方向以肉眼看天空為準：北在上、東在左。望遠鏡裡可能上下顛倒或左右相反。太陽越低，影子越長，越好辨認。';

  @override
  String get moonFeaturesSource => '名稱與座標：IAU/USGS 行星地名辭典。';

  @override
  String get journalLogObservation => '記到觀測日誌';

  @override
  String get journalOpenLogged => '打開已記的日誌';

  @override
  String get journalSketchesHeading => '草圖';

  @override
  String get journalSketchesLocalNote => '草圖只存在這台裝置，不會上傳。';

  @override
  String get journalDrawSketch => '畫一張';

  @override
  String get journalAddSketchImage => '附加圖片檔';

  @override
  String get journalRemoveSketch => '移除草圖';

  @override
  String get journalSketchPickerTitle => '選一張草圖圖片';

  @override
  String get journalSketchTitle => '目鏡草圖';

  @override
  String get journalSketchPen => '畫筆';

  @override
  String get journalSketchEraser => '橡皮擦';

  @override
  String get journalSketchUndo => '復原';

  @override
  String get journalSketchDone => '收下草圖';

  @override
  String get journalSketchDiscardTitle => '丟掉這張草圖？';

  @override
  String get journalSketchDiscardBody => '這張圖還沒加到紀錄裡。';

  @override
  String journalSketchCount(int count) {
    return '$count 張草圖';
  }

  @override
  String get journalTidyAction => '用 AI 整理筆記';

  @override
  String get journalTidyNoKeyTitle => '先加入你的 Claude API 金鑰';

  @override
  String get journalTidyNoKeyBody =>
      '整理筆記用的是你自己的 Anthropic 帳號。到 console.anthropic.com 建立一把 API 金鑰，貼進 AI 設定頁即可。金鑰只存在這台裝置的安全儲存區，費用由你的帳號計費。';

  @override
  String get journalTidyOpenSettings => '打開 AI 設定';

  @override
  String get journalTidyDisclosureTitle => '會送出的內容';

  @override
  String get journalTidyDisclosureBody =>
      '下面這些會用你的 API 金鑰送給 Anthropic（api.anthropic.com）：筆記全文、目標名稱和觀測條件，並要求只整理、不添加內容。地點名稱、座標、設備、照片和草圖不會送出。筆記裡寫了什麼就照原樣送出。';

  @override
  String get journalTidySend => '送出';

  @override
  String get journalTidyTitle => '整理後的筆記';

  @override
  String get journalTidyWorking => '等 Claude 回覆中……';

  @override
  String get journalTidyOriginal => '原文';

  @override
  String get journalTidyResult => '整理後';

  @override
  String get journalTidyReview => '請對照原文。按下採用之前什麼都不會改，採用後紀錄還要儲存。';

  @override
  String get journalTidyAccept => '採用整理後的文字';

  @override
  String get journalTidyKeep => '保留原文';

  @override
  String get journalTidyRetry => '再試一次';

  @override
  String journalTidyNewNumbers(String numbers) {
    return '這些數字原文沒有：$numbers';
  }

  @override
  String get targetStoryHeading => '故事';

  @override
  String get targetPhotoLabel => '參考照片';

  @override
  String get targetPhotoDeepSkyCaveat => '這是相機長時間曝光拍的；眼睛在目鏡裡看到的少得多，多半沒有顏色。';

  @override
  String get targetPhotoSolarCaveat => '由太空探測器或望遠鏡上的相機拍攝；目鏡裡看到的小得多，細節也少很多。';

  @override
  String targetPhotoCredit(String author, String licence) {
    return '照片：$author · $licence（已縮小）';
  }

  @override
  String get photoCreditsTitle => '參考照片出處';

  @override
  String get photoCreditsIntro =>
      '每張照片的作者、授權與原始頁面。所有照片都經過縮小與重新壓縮。標示 CC BY-SA 的照片（含縮小後的版本）以相同方式分享：轉傳或改作時須標示作者，並使用同一授權。';

  @override
  String get creditTargetPhotos =>
      '月球、行星與深空天體的參考照片。各張作者與授權列在「參考照片出處」；CC BY-SA 照片以相同授權分享。';

  @override
  String get tonightPickDate => '選日期';

  @override
  String get tonightRangeButton => '觀測時段';

  @override
  String tonightRangeActive(String range) {
    return '觀測時段 $range';
  }

  @override
  String get tonightRangeClear => '改回整晚';

  @override
  String get rangeDialogHelp => '只在這段時間內評分和排行程，可以跨過午夜。';

  @override
  String get rangeDialogStart => '開始時間（時:分）';

  @override
  String get rangeDialogEnd => '結束時間（時:分）';

  @override
  String get rangeDialogInvalid => '請輸入像 20:00 的時間。結束要比開始晚至少 30 分鐘，而且不能跨過中午。';

  @override
  String get rangeDialogApply => '套用';

  @override
  String get rangeStatusDaylight =>
      '這段時間太陽一直在地平線上，所以不列夜空目標。請改選晚一點的時間；白天觀測請用「太陽」頁。';

  @override
  String get rangeStatusTwilight => '這段時間天還沒全黑，只適合看比較亮的目標。';

  @override
  String get rangeStatusSkipped => '那一晚時鐘調整，沒有這段時間，以下顯示整晚。';

  @override
  String get tonightListLimit => '清單長度';

  @override
  String get tonightListLimitAll => '全部';

  @override
  String tonightTargetCountLimited(int shown, int total) {
    return '顯示 $shown／共 $total 個目標';
  }

  @override
  String get tonightSkyManual => '手動設定';

  @override
  String get siteSkyTitle => '光害';

  @override
  String get siteSkyHelp => '自動會用光害地圖。如果你更清楚這裡的天空，可以自己設定。';

  @override
  String get siteSkyAuto => '使用自動值';

  @override
  String get siteSkyBortle => '波特爾等級';

  @override
  String get siteSkySqm => '亮度讀值';

  @override
  String get siteSkySqmField => 'mag/arcsec²（數字越大越暗）';

  @override
  String get siteSkySqmError => '請輸入 10 到 23 之間的數字，例如 21.3。';

  @override
  String nlpTargetNoSite(String target) {
    return '先設定觀測地點，才能打開 $target。';
  }

  @override
  String nlpTargetNotListed(String target) {
    return '清單裡沒有 $target。Star Note 收錄 12 等以內的深空天體、亮星、行星、雙星與變星。';
  }

  @override
  String nlpTargetBelowHorizon(String target) {
    return '清單裡沒有 $target：在這個地點、這段觀測時間它都在地平線下。';
  }

  @override
  String get wizardSkip => '略過';

  @override
  String get scoreWeightPreference => '偏好的天體類型';

  @override
  String get scoreWeightPreferenceHelp => '看得到的前提下，讓勾選的類型排前面一點。0 是不使用。';

  @override
  String get siteDiscardBody => '這次填的地點資料還沒儲存。';

  @override
  String get exposureHeading => '曝光起始值';

  @override
  String get exposureSingle => '單張曝光';

  @override
  String get exposureFrames => '張數';

  @override
  String get exposureTotal => '總時間';

  @override
  String get exposureUntracked => '不追蹤最長曝光';

  @override
  String exposureSeconds(String seconds) {
    return '$seconds 秒';
  }

  @override
  String exposureCount(int count) {
    return '$count 張';
  }

  @override
  String exposureMinutes(int minutes) {
    return '約 $minutes 分鐘';
  }

  @override
  String exposureBasis(String equipment, int bortle, String tracking) {
    return '依 $equipment・波特爾 $bortle 級・$tracking';
  }

  @override
  String get exposureTrackingNone => '無追蹤';

  @override
  String get exposureTrackingEq => '赤道儀追蹤（未導星）';

  @override
  String get exposureTrackingGuided => '赤道儀追蹤＋自動導星';

  @override
  String get exposureLimitTrails => '再長，星星就會拖成線。';

  @override
  String get exposureLimitDrift => '沒有導星時，再長追蹤誤差可能會顯現。';

  @override
  String get exposureLimitSky => '再長主要只會讓天空背景變亮。';

  @override
  String get exposureLimitFilter => '窄頻濾鏡壓暗了天空，所以單張可以拉長。';

  @override
  String get exposureSmartNote =>
      '望遠鏡如果會自動追蹤（例如智慧望遠鏡），請照它內建的曝光設定；有赤道儀的話，到「設備」勾選。';

  @override
  String get exposureStartingNote => '這些只是起始值，不是標準答案。先試拍一張，看星點和直方圖再調整。';

  @override
  String get exposureAddCamera => '要看曝光建議，請到「設備」加入望遠鏡或鏡頭，填上焦距和相機。';

  @override
  String get exposureVideoNote => '行星和月亮是用很短的影格錄影來拍，不用長曝光。做法請看下面的教學。';

  @override
  String get exposureStarNote => '亮星很容易過曝。從遠低於上限的秒數開始，縮短到星點不是一片死白為止。';

  @override
  String get exposureMilkyWayHeading => '廣角銀河曝光起始值';

  @override
  String exposureMilkyWayExample(String focal, String ratio) {
    return '$focal mm f/$ratio（示範鏡頭）';
  }

  @override
  String get targetDetailApparentDiameter => '視直徑';

  @override
  String get targetDetailPhaseLit => '相位（受光）';

  @override
  String get targetDetailMoonSeparation => '與月亮角距';

  @override
  String get targetDetailColour => '顏色';

  @override
  String get targetDetailColourIndex => '色指數 B−V';

  @override
  String get targetDetailColourContrast => '顏色對比';

  @override
  String get starColourBlue => '藍色';

  @override
  String get starColourBlueWhite => '藍白色';

  @override
  String get starColourWhite => '白色';

  @override
  String get starColourYellowWhite => '黃白色';

  @override
  String get starColourYellow => '黃色';

  @override
  String get starColourOrange => '橙色';

  @override
  String get starColourRed => '橙紅色';

  @override
  String starColourPair(String primary, String companion) {
    return '$primary配$companion';
  }

  @override
  String starColourPrimaryOnly(String colour) {
    return '主星$colour；星表沒有伴星顏色';
  }

  @override
  String get glossaryExplainHint => '查看名詞解釋';

  @override
  String get eventsDetailPartial => '只遮住一部分';

  @override
  String get eventsDetailDisappears => '掩入';

  @override
  String get eventsDetailReappears => '復出';

  @override
  String get eventsDetailPlanetAltitude => '行星仰角（開始／結束）';

  @override
  String get eventsDaytimeOccultationWarning =>
      '這次掩星有一部分發生在白天。不要把雙筒或望遠鏡指向太陽附近；要找行星時，先站到建築物的陰影裡、讓太陽完全被擋住，沒有把握就不要看。';

  @override
  String get marathonOrderTitle => '觀測順序';

  @override
  String get marathonOrderPreviousDay => '前一晚';

  @override
  String get marathonOrderNextDay => '後一晚';

  @override
  String marathonOrderUseWindow(String date) {
    return '改排馬拉松季節（$date）';
  }

  @override
  String marathonOrderDark(String start, String end) {
    return '天黑時段 $start 到 $end';
  }

  @override
  String get marathonOrderNoDark => '這一晚天空不會真正變黑。';

  @override
  String marathonOrderCounts(int visible, int total, int logged) {
    return '$total 個中可看到 $visible 個 · 這一晚已記錄 $logged 個';
  }

  @override
  String get marathonOrderHow =>
      '最先看不到的排最前面。時間是建議值，以高出地平線 5° 以上估算；打勾來自觀測日誌中這一晚的紀錄。';

  @override
  String marathonOrderWindow(String start, String end) {
    return '$start–$end';
  }

  @override
  String get marathonOrderTwilight => '只能在微亮天色中找，很難';

  @override
  String get marathonOrderShort => '時間很短';

  @override
  String get marathonOrderLatitude => '這個緯度看不到';

  @override
  String get marathonOrderNotTonight => '這一晚天黑時看不到';

  @override
  String get marathonOrderSeenBefore => '以前看過';

  @override
  String get marathonOrderLogged => '這一晚已記錄';

  @override
  String get marathonOrderHidden => '這一晚看不到';

  @override
  String get remindersClearTomorrowTitle => '明晚天晴又沒什麼月光';

  @override
  String remindersClearTomorrowSummary(
    String cloud,
    String moon,
    String hours,
  ) {
    return '預報：雲量 $cloud% · 月面照度 $moon% · 約 $hours 小時可看。這是一天以後的預報，雲常常跟預報不一樣，明天出門前再看一次。';
  }

  @override
  String get displayKeepAwakeTitle => '紅光模式時螢幕不熄滅';

  @override
  String get displayKeepAwakeNote =>
      '紅光模式開著、而且 Star Note 在畫面上時，手機螢幕不會自己關掉。這樣比較耗電，不看的時候請按電源鍵鎖定，或離開紅光模式。';

  @override
  String get journalStreakMilestoneReached => '已達成';

  @override
  String get keyboardHelpHeading => '鍵盤操作';

  @override
  String get keyboardHelpMoveKeys => 'Tab、Shift+Tab';

  @override
  String get keyboardHelpMove => '移到下一個或上一個按鈕';

  @override
  String get keyboardHelpActivateKeys => 'Enter、空白鍵';

  @override
  String get keyboardHelpActivate => '按下外框標示的按鈕';

  @override
  String get keyboardHelpBack => '關閉小視窗，或回上一頁';

  @override
  String get keyboardHelpRedLight => '開關紅光模式';

  @override
  String get keyboardHelpNote => 'Ctrl+1 到 Ctrl+4 在主畫面使用。在輸入框打字時，Ctrl 快速鍵不會作用。';
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class AppLocalizationsZhTw extends AppLocalizationsZh {
  AppLocalizationsZhTw() : super('zh_TW');

  @override
  String get appTitle => 'Star Note';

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
      '設定地點與器材後，Star Note 就能計算晨昏蒙影、光害等級，並只列出你的設備看得到的目標。';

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
  String tonightTopPickSemantics(
    String designation,
    String name,
    String time,
    String score,
  ) {
    return '$designation $name，最佳時間 $time，評分 $score';
  }

  @override
  String get tonightCategoryAll => '全部';

  @override
  String get tonightCategoryPlanet => '行星與月球';

  @override
  String get tonightCategoryMinorBody => '彗星與小行星';

  @override
  String get tonightNearSunWarning => '靠近太陽：只在太陽位於地平線下時對準，清晨要在日出前停止，不可掃到太陽';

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
  String get tonightFilterHideLogged => '隱藏看過的';

  @override
  String tonightHiddenCount(int count) {
    return '已隱藏 $count 個看過的';
  }

  @override
  String tonightAllLoggedHidden(int count) {
    return '這份清單裡的目標都記在觀測日誌了（隱藏 $count 個）。';
  }

  @override
  String get tonightShowLogged => '顯示看過的目標';

  @override
  String get tonightTopPicksAllLogged => '隱藏看過的目標後，沒有其他推薦。';

  @override
  String get scoreWeightsButton => '評分權重';

  @override
  String get scoreWeightsCustomButton => '評分權重：已調整';

  @override
  String get scoreWeightsTitle => '評分權重';

  @override
  String get scoreWeightsIntro =>
      '1 是原本的算法，0 表示不考慮這一項，2 表示加倍重視。算起來看不到的目標，分數不會比原本高。新手模式一律用原本的分數。';

  @override
  String get scoreWeightsCustomNotice => '目前分數套用了你調整的權重。';

  @override
  String get scoreWeightAltitude => '高度與大氣厚度';

  @override
  String get scoreWeightAltitudeHelp => '目標位置偏低時扣多少分。';

  @override
  String get scoreWeightSky => '天空亮度';

  @override
  String get scoreWeightSkyHelp => '光害、月光與晨昏天光。';

  @override
  String get scoreWeightEquipment => '設備能力';

  @override
  String get scoreWeightEquipmentHelp => '在暗空下，你的設備看這個目標有多輕鬆。';

  @override
  String get scoreWeightWeather => '天氣';

  @override
  String get scoreWeightWeatherHelp => '雲量、透明度與視寧度。全天陰雲仍是 0 分。';

  @override
  String get scoreWeightDifficulty => '偏好好找的目標';

  @override
  String get scoreWeightDifficultyHelp => '降低勉強才看得到的目標分數；0 為關閉。';

  @override
  String get scoreWeightsReset => '恢復預設';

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
  String get tonightDifficultyFaint => '不易看見';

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
    return '約 $peakTime 達最高仰角 $peakAlt，但以目前的器材與天況不易看見。';
  }

  @override
  String targetNoteFaintDark(String peakAlt, String peakTime) {
    return '天黑後最高 $peakAlt（$peakTime），但以目前的器材與天況不易看見。';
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
  String get displayLanguageHeading => '語言';

  @override
  String get displayLanguageSystem => '跟隨裝置';

  @override
  String get displayLanguageSystemDesc => '裝置設為中文時顯示中文，其他語言顯示英文。';

  @override
  String get displayLanguageOwnName => '繁體中文';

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

  @override
  String get solarNavLabel => '太陽';

  @override
  String get solarPageTitle => '太陽觀測';

  @override
  String get solarSafetyNoticeHeading => '太陽觀測安全須知';

  @override
  String get solarSafetyNoticeLead =>
      '望遠鏡、雙筒、尋星鏡或相機鏡頭只要沒有合格的前端太陽濾鏡就對準太陽，一瞬間就可能造成永久性視力損傷。視網膜沒有痛覺，受傷當下不會感到疼痛。';

  @override
  String get solarSafetyRule1 =>
      '對準太陽前，必須在鏡筒最前端（物鏡端）裝上合格太陽濾鏡。目視觀測僅限 ND 5.0 白光太陽膜或玻璃濾鏡，或完整的太陽專用 Hα 系統。';

  @override
  String get solarSafetyRule2 =>
      '絕對不要使用旋在目鏡上的「SUN」太陽濾鏡、太陽眼鏡、燻黑玻璃、底片、光碟或來源不明的自製濾鏡。聚焦後的陽光可在數秒內震裂目鏡端濾鏡。';

  @override
  String get solarSafetyRule3 =>
      '每次使用前先在室內或背對太陽檢查濾鏡是否有針孔、刮痕、裂紋或固定不牢。發現任何破損請立即淘汰換新。';

  @override
  String get solarSafetyRule4 =>
      '拆下或蓋上尋星鏡、導星鏡與所有未加濾鏡的開口；對準太陽時改看鏡筒地面影子，不要沿鏡筒直視。';

  @override
  String get solarSafetyRule5 =>
      '望遠鏡對著太陽時不可無人看管，旁有孩童或圍觀者時更需全程看顧。夜間深空 Hα 濾鏡不是太陽濾鏡；Ca-K（393.4 nm）僅供相機拍攝，不可用於目視。';

  @override
  String get solarSafetyCheckboxLabel => '我已完整閱讀並理解上述太陽觀測安全規範。';

  @override
  String get solarSafetyConfirmButton => '確認並進入太陽觀測';

  @override
  String get solarSafetyOpenGuide => '閱讀完整太陽安全指南';

  @override
  String get solarSafetyGuideTitle => '太陽觀測安全指南';

  @override
  String get solarSafetyGuideLoadError => '無法載入離線太陽安全指南。';

  @override
  String get solarSafetySaveError => '這台裝置無法寫入確認紀錄，本次確認僅在這次開啟期間有效。';

  @override
  String get solarDaytimeHeading => '白天太陽高度與時段';

  @override
  String get solarDaylightNormal => '仰角條件良好';

  @override
  String get solarDaylightLowSun => '全日低仰角';

  @override
  String get solarDaylightPolarDay => '極晝';

  @override
  String get solarDaylightPolarNight => '極夜';

  @override
  String get solarMetricSunrise => '日出';

  @override
  String get solarMetricNoon => '中天';

  @override
  String get solarMetricSunset => '日落';

  @override
  String get solarMetricOptimal => '20° 以上較佳時段';

  @override
  String solarMetricPeakAlt(String alt) {
    return '最高 $alt';
  }

  @override
  String get solarMetricNoneToday => '今日無';

  @override
  String solarOptimalSummary(String duration) {
    return '太陽位於 20° 以上共 $duration，大氣色散較低、白晝視寧度較穩。';
  }

  @override
  String solarLowSunSummary(String alt) {
    return '今日最高仰角僅 $alt，未達 20° 門檻，大氣擾動會較明顯。';
  }

  @override
  String get solarPolarNightSummary => '太陽在整個當地日期內都位於地平線以下。';

  @override
  String get solarChartThresholdLabel => '20° 較佳線';

  @override
  String get solarFilterGateHeading => '太陽濾鏡與觀測項目';

  @override
  String get solarBlockedNoEquipmentTitle => '尚未設定設備檔';

  @override
  String get solarBlockedNoFilterTitle => '目前設備未設定合格太陽濾鏡';

  @override
  String get solarBlockedBody =>
      '在設備檔明確勾選合格太陽濾鏡（白光 ND 5.0、太陽 Hα 或太陽 Ca-K）之前，系統不會顯示望遠鏡太陽觀測建議。沒有濾鏡時，請改用針孔投影等間接方式，或瀏覽下方太空望遠鏡即時影像。';

  @override
  String get solarNightHAlphaWarning =>
      '你目前的設備勾選了夜間深空 Hα 濾鏡。這不是太陽濾鏡，會通過危險的熱能與強光，絕不可拿來對準太陽。';

  @override
  String get solarOpenEquipment => '前往設定設備';

  @override
  String get solarActiveFiltersLabel => '已設定的合格太陽濾鏡';

  @override
  String get solarImagingOnlyBadge => '僅供相機拍攝';

  @override
  String get solarImagingOnlyNote =>
      'Ca-K（393.4 nm）接近紫外波段，人眼幾乎無法感光，看起來很暗不代表安全。僅限接相機拍攝，請勿目視。';

  @override
  String get solarFeatureSunspots => '太陽黑子';

  @override
  String get solarFeatureSunspotsNote => '光球層活躍區中的暗本影與纖維狀半影結構。';

  @override
  String get solarFeatureFaculae => '光斑';

  @override
  String get solarFeatureFaculaeNote => '靠近太陽邊緣變暗區最容易辨識的明亮磁場斑塊。';

  @override
  String get solarFeatureGranulation => '米粒組織';

  @override
  String get solarFeatureGranulationNote => '遍布日面的細密對流胞，需清晨較穩定的視寧度與中倍率。';

  @override
  String get solarFeatureLimbDarkening => '邊緣變暗';

  @override
  String get solarFeatureLimbDarkeningNote => '光球層由日面中央向邊緣逐漸變暗的亮度分布。';

  @override
  String get solarFeatureProminences => '日珥';

  @override
  String get solarFeatureProminencesNote => '656.3 nm Hα 波段下突出日面邊緣的電漿環與柱狀結構。';

  @override
  String get solarFeatureFilaments => '暗條';

  @override
  String get solarFeatureFilamentsNote => '投影在色球層日面上的暗色帶狀日珥。';

  @override
  String get solarFeaturePlages => '譜斑';

  @override
  String get solarFeaturePlagesNote => '圍繞活躍黑子群的明亮色球層區域。';

  @override
  String get solarFeatureSpicules => '針狀體';

  @override
  String get solarFeatureSpiculesNote => '日面邊緣細密的垂直噴流，視寧度佳時以較高倍率可見。';

  @override
  String get solarFeatureFlares => '太陽耀斑';

  @override
  String get solarFeatureFlaresNote => '磁場結構複雜的活躍區內突然出現的局部增亮。';

  @override
  String get solarFeatureChromosphericNetwork => '色球層網絡';

  @override
  String get solarFeatureChromosphericNetworkNote =>
      '393.4 nm 低層色球網狀磁場結構，建議以黑白相機拍攝。';

  @override
  String get solarFeatureCalciumPlages => '鈣線譜斑';

  @override
  String get solarFeatureCalciumPlagesNote => '活躍區周圍高對比的明亮區域，僅供相機拍攝。';

  @override
  String get solarFeatureActiveRegionBrightening => '活躍區增亮';

  @override
  String get solarFeatureActiveRegionBrighteningNote =>
      '新興磁通量區域的緻密 Ca-K 增亮，僅供相機拍攝。';

  @override
  String get solarActivityHeading => '即時太陽活動';

  @override
  String get solarRefreshAction => '更新';

  @override
  String solarSourceLive(String time) {
    return '即時 · $time';
  }

  @override
  String solarSourceCached(String time) {
    return '快取 · $time';
  }

  @override
  String solarSourceStaleCache(String time) {
    return '離線 · 快取於 $time';
  }

  @override
  String get solarSourceUnavailable => '離線 · 尚無快取';

  @override
  String get solarActivityPartialNotice =>
      'NOAA SWPC 其中一項資料源暫時無法連線，目前顯示另一項可用資料。';

  @override
  String get solarActivityOfflineBody =>
      '目前無法連線至 NOAA SWPC，且本機尚無快取紀錄。連線後可更新黑子數、活躍區與 GOES X-ray 耀斑狀態。';

  @override
  String get solarMetricSunspotNumber => '相對黑子數';

  @override
  String get solarMetricTotalSpots => '黑子總數';

  @override
  String get solarMetricActiveRegions => '活躍區數';

  @override
  String get solarMetricLatestFlare => '最新 GOES 耀斑';

  @override
  String get solarNoRecentFlare => '近期無紀錄';

  @override
  String get solarRegionsTableHeading => 'NOAA 編號活躍區';

  @override
  String get solarRegionsEmpty => '目前日面沒有編號的活躍區。';

  @override
  String get solarColRegion => '編號';

  @override
  String get solarColLocation => '日面座標';

  @override
  String get solarColArea => '面積';

  @override
  String get solarColSpots => '黑子';

  @override
  String get solarColMagClass => '磁場型';

  @override
  String get solarColFlareProb => 'C / M / X';

  @override
  String get solarImageryHeading => 'SDO 與 GONG 參考影像';

  @override
  String get solarImageryChannelWhiteLight => '白光日面';

  @override
  String get solarImageryChannelHAlpha => 'GONG Hα';

  @override
  String get solarImageryChannelAia304 => 'AIA 304 Å';

  @override
  String get solarImageryChannelAia1600 => 'AIA 1600 Å';

  @override
  String get solarImageryChannelAia171 => 'AIA 171 Å';

  @override
  String get solarImageryChannelMagnetogram => '磁圖';

  @override
  String get solarImageryOfflineBody => '離線狀態且尚無快取影像。連線後點「更新」即可下載並快取。';

  @override
  String solarImageryAttribution(String observatory) {
    return '來源：$observatory';
  }

  @override
  String get solarEventsHeading => '近期太陽特殊事件';

  @override
  String get solarEventsLocalEclipses => '此地點可見日食';

  @override
  String get solarEventsGlobalEclipses => '全球日食';

  @override
  String get solarEventsTransits => '水星與金星凌日';

  @override
  String get solarEventsNoLocal => '未來 10 年內此地點沒有可見的日食。';

  @override
  String get solarEventsSafetyNote =>
      '日偏食、日環食與行星凌日全程都必須使用合格太陽濾鏡。日全食只有在全食階段（第二接觸到第三接觸之間）可以拿掉濾鏡，偏食階段一樣要加濾鏡；全食一結束、太陽露出第一道光之前就要裝回去。';

  @override
  String get solarEclipsePartial => '日偏食';

  @override
  String get solarEclipseAnnular => '日環食';

  @override
  String get solarEclipseTotal => '日全食';

  @override
  String solarEclipseObscuration(String percent, String alt) {
    return '遮蔽 $percent% · 食甚仰角 $alt';
  }

  @override
  String solarTransitTitle(String planet) {
    return '$planet凌日';
  }

  @override
  String solarTransitDetail(String time, String duration, String sep) {
    return '食甚 $time · 歷時 $duration · 最近角距 $sep';
  }

  @override
  String get solarNoSitePrompt => '請先選擇或新增觀測地點，才能計算白天太陽仰角與當地日食。';

  @override
  String get solarDateToday => '今天';

  @override
  String get solarDatePrev => '前一天';

  @override
  String get solarDateNext => '後一天';

  @override
  String solarDurationHm(int hours, int minutes) {
    return '$hours 小時 $minutes 分';
  }

  @override
  String solarDurationH(int hours) {
    return '$hours 小時';
  }

  @override
  String solarDurationM(int minutes) {
    return '$minutes 分';
  }

  @override
  String get spectrumNavLabel => '光譜';

  @override
  String get spectrumPageTitle => '光譜觀測';

  @override
  String get spectrumCalculating => '正在計算今晚的光譜清單…';

  @override
  String get spectrumCalculatingNight => '正在計算這一晚的光譜清單…';

  @override
  String get spectrumLoadFailed => '無法產生光譜清單，請檢查地點設定後再試。';

  @override
  String get spectrumNoSitePrompt => '請先選擇或新增觀測地點，才能規劃今晚的光譜目標與 A0V 校正標準星。';

  @override
  String get spectrumPolarDayNotice => '這一天太陽整天都在地平線上（永晝），沒有可以做恆星光譜的黑夜。';

  @override
  String get spectrumDefaultGratingTitle => '目前以入門透射光柵（R ≈ 100）預估';

  @override
  String get spectrumDefaultGratingBody =>
      '你目前的設備檔尚未設定光譜設備，系統暫以 Star Analyser 級透射光柵估算極限星等與星雲角徑門檻；前往設備設定指定光譜儀可取得準確清單。';

  @override
  String get spectrumDefaultGratingAndApertureBody =>
      '目前的設備檔尚未設定望遠鏡口徑與光譜儀，暫以 80 mm 口徑搭配入門透射光柵（R ≈ 100）預估。前往設備設定填入器材即可更新清單。';

  @override
  String get spectrumOpenEquipment => '前往設備設定';

  @override
  String get spectrumSummaryHeading => '光譜觀測極限';

  @override
  String get spectrumSummaryBeginnerNote =>
      '色散會把星光攤開到大量像素上，因此光譜極限星等會比目視或直接拍照亮上好幾個星等。';

  @override
  String get spectrumMetricSetup => '估算配置';

  @override
  String spectrumSetupValue(int aperture, String r) {
    return '$aperture mm · R ≈ $r';
  }

  @override
  String get spectrumMetricContinuumLimit => '連續譜極限';

  @override
  String get spectrumMetricEmissionLimit => '發射線極限';

  @override
  String get spectrumMetricTourCoverage => 'OBAFGKM';

  @override
  String spectrumTourCoverageValue(int count) {
    return '$count / 7';
  }

  @override
  String spectrumFilteredOutNote(int count) {
    return '已略過 $count 個未達 15°、超出極限或大於無狹縫光柵角徑上限的目錄目標。';
  }

  @override
  String get spectrumFilterAll => '全部';

  @override
  String get spectrumFilterTour => 'OBAFGKM';

  @override
  String get spectrumFilterSpecial => '特殊恆星';

  @override
  String get spectrumCategoryPlanet => '行星';

  @override
  String get spectrumCategoryMoonlight => '月光';

  @override
  String get spectrumFilterPlanets => '行星與月光';

  @override
  String get spectrumSectionPlanetsTitle => '行星與月光';

  @override
  String get spectrumSectionPlanetsSubtitle =>
      '這些都是反射的太陽光。這裡不列太陽本身：沒有合格的太陽濾鏡，絕對不要把光柵或光譜儀對著太陽。';

  @override
  String get spectrumNoteGasGiant =>
      '雲頂反射的太陽光。和類似太陽的光譜比較，找 619、727 nm 附近的甲烷吸收帶。727 nm 在本圖紅端邊緣，更強的 890 nm 在圖外。';

  @override
  String get spectrumNoteIceGiant =>
      '反射的太陽光被很深的甲烷帶吃掉一大段，紅光部分最明顯，所以這顆行星看起來偏藍綠。亮度低，曝光要拉長。';

  @override
  String get spectrumNoteMoonlight =>
      '月光是反射的太陽光，可以看到太陽的吸收線：Ca II、G 帶、Mg b、Na D。晚上就能安全地拍到太陽光譜。';

  @override
  String spectrumSkippedLow(String name) {
    return '$name：今晚天黑時高度不夠。';
  }

  @override
  String spectrumSkippedFaint(String name) {
    return '$name：對這套設備太暗。';
  }

  @override
  String spectrumSkippedLarge(String name) {
    return '$name：角直徑太大，無狹縫光柵拍不出光譜，需要狹縫光譜儀。';
  }

  @override
  String get spectrumFilterEmission => '發射線星雲';

  @override
  String get spectrumSectionTourTitle => 'OBAFGKM 光譜型巡禮';

  @override
  String get spectrumSectionTourSubtitle => '從高溫 O 型到低溫 M 型，各挑一顆今晚仰角佳且明亮的代表星。';

  @override
  String spectrumMissingClasses(String classes) {
    return '今晚沒有可觀測的代表星（仰角不到 15° 或超出設備極限）：$classes';
  }

  @override
  String get spectrumSectionSpecialTitle => '特殊光譜恆星';

  @override
  String get spectrumSectionSpecialSubtitle =>
      'Be 發射星、碳星 Swan 帶、Wolf-Rayet 寬發射線與 M 型星 TiO 帶。';

  @override
  String get spectrumSectionEmissionTitle => '發射線天體';

  @override
  String get spectrumSectionEmissionSubtitle => '能量集中在 [O III] 與氫巴耳末發射線的氣體星雲。';

  @override
  String get spectrumSectionEmpty => '這個分組今晚沒有符合仰角與設備極限的目標。';

  @override
  String get spectrumEmissionSlitlessNote =>
      '角徑大於 2′ 的延伸星雲在無狹縫光柵中會重疊成單色像；改用狹縫光譜儀（R ≈ 1000+）才會納入大型 H II 區。';

  @override
  String get spectrumCategoryTour => 'OBAFGKM 巡禮';

  @override
  String get spectrumCategoryBeStar => 'Be 星';

  @override
  String get spectrumCategoryCarbonStar => '碳星';

  @override
  String get spectrumCategoryWolfRayet => 'Wolf-Rayet 星';

  @override
  String get spectrumCategoryMType => 'M 型星';

  @override
  String get spectrumCategoryPlanetaryNebula => '行星狀星雲';

  @override
  String get spectrumCategoryHiiRegion => 'H II 區';

  @override
  String spectrumBestWindowLabel(String time, String alt) {
    return '最佳 $time · $alt';
  }

  @override
  String spectrumStandardShort(String name, String deltaAlt, String sep) {
    return 'A0V 標準星：$name · Δ仰角 $deltaAlt · 角距 $sep';
  }

  @override
  String spectrumStandardBeginnerShort(String name, String deltaAlt) {
    return 'A0V 校正星：$name（仰角相近，差 $deltaAlt）';
  }

  @override
  String get spectrumStandardNone => '此時段沒有高於 15° 的 A0V 標準星';

  @override
  String get spectrumDetailChartHeading => '參考光譜線圖（380–720 nm）';

  @override
  String get spectrumChartLegendAbsorption => '吸收線';

  @override
  String get spectrumChartLegendEmission => '發射線';

  @override
  String get spectrumChartLegendBand => '分子帶';

  @override
  String get spectrumChartLegendPCygni => 'P Cygni';

  @override
  String spectrumChartSemantics(int count) {
    return '380 至 720 奈米參考光譜線圖，標示 $count 條關鍵譜線。';
  }

  @override
  String get spectrumDetailStandardHeading => 'A0V 校正標準星';

  @override
  String get spectrumDetailStandardBeginnerTip =>
      '在拍攝目標前後，於相近仰角拍攝這顆 A0V 標準星，用來求取儀器響應曲線並扣除大氣消光。';

  @override
  String get spectrumDetailLinesHeading => '關鍵譜線一覽';

  @override
  String get spectrumColWavelength => '波長 (nm)';

  @override
  String get spectrumColFeature => '譜線';

  @override
  String get spectrumColType => '類型';

  @override
  String get spectrumColResolution => '解析力';

  @override
  String get spectrumResGrating => 'R ≈ 100';

  @override
  String get spectrumResHigh => 'R ≈ 1000+';

  @override
  String get spectrumDetailWindowHeading => '觀測時段';

  @override
  String get spectrumDetailBestTime => '最佳時刻';

  @override
  String get spectrumDetailPeakAlt => '黑夜最高仰角';

  @override
  String get spectrumDetailAirmass => '大氣質量';

  @override
  String get spectrumDetailLimit => '設備光譜極限';

  @override
  String get spectrumDetailMargin => '星等餘裕';

  @override
  String get spectrumDetailObservableSpans => '可觀測時段';

  @override
  String get spectrumDetailAltDiff => '仰角差';

  @override
  String get spectrumDetailAirmassDiff => '大氣質量差';

  @override
  String get spectrumDetailSeparation => '天球角距';

  @override
  String get spectrumNoteClassO =>
      '極高溫藍星，連續譜往紫端急升；可留意中性與電離氦線（He I、He II）搭配較弱的巴耳末線。';

  @override
  String get spectrumNoteClassB => '高溫藍白星，同時呈現氫巴耳末吸收線與 447、588 nm 的 He I 吸收線。';

  @override
  String get spectrumNoteClassA => '氫巴耳末吸收線（Hα 到 Hδ）最為深銳，非常適合用來幫光柵對焦與做波長校正。';

  @override
  String get spectrumNoteClassF =>
      '巴耳末線開始變淺，紫端的電離鈣線（Ca II H、K）與 CH G-band 逐漸浮現。';

  @override
  String get spectrumNoteClassG =>
      '類太陽型光譜，Ca II H、K、430 nm G-band、Mg b 三重線與 Na D 雙線都相當清楚。';

  @override
  String get spectrumNoteClassK =>
      '偏低溫橘星，中性金屬線（Ca I 423 nm、Mg b、Na D）顯著，連續譜偏向紅端。';

  @override
  String get spectrumNoteClassM => '低溫紅巨星或超巨星，寬闊的 TiO 分子吸收帶讓光譜呈現明顯的鋸齒階梯狀。';

  @override
  String get spectrumNoteBeStar =>
      '高速自轉並帶有氣體盤的 B 型星，重點觀察 656.3 nm 的 Hα 高出連續譜呈發射線。';

  @override
  String get spectrumNotePCygni =>
      '具強烈星風的亮藍變星，Hα 與 Hβ 呈現經典的 P Cygni 輪廓：藍移吸收緊鄰紅移發射。';

  @override
  String get spectrumNoteCarbonStar =>
      '低溫富碳巨星，474、517 與 564 nm 的 C₂ Swan 分子帶在偏紅連續譜上切出深凹槽。';

  @override
  String get spectrumNoteWolfRayet => '演化晚期大質量恆星，高速星風在氦、碳（WC）或氮（WN）波段形成極寬的發射帶。';

  @override
  String get spectrumNotePlanetaryNebula =>
      '緻密電離氣殼，幾乎所有能量集中在 [O III] 500.7/495.9 nm 與巴耳末發射線上，連續譜極弱。';

  @override
  String get spectrumNoteHiiRegion =>
      '延伸恆星形成區，以 Hα、[O III] 與 Hβ 發射線為主，需搭配狹縫光譜儀才能取得乾淨的一維光譜。';

  @override
  String get updateSectionHeading => '關於與版本檢查';

  @override
  String get updateCurrentVersionLabel => '目前版本';

  @override
  String get updateStatusUnconfigured => '尚未設定版本檢查網址，所以不會檢查更新。';

  @override
  String get updateStatusIdle => '尚未檢查更新。';

  @override
  String get updateStatusChecking => '正在檢查更新…';

  @override
  String get updateStatusUpToDate => '目前已是最新版本。';

  @override
  String updateStatusAvailable(String version) {
    return '已有新版本 $version 可供下載。';
  }

  @override
  String get updateStatusOffline => '目前無法連線至更新伺服器，離線仍可正常觀測，稍後再試即可。';

  @override
  String updateLastChecked(String timestamp) {
    return '上次檢查：$timestamp';
  }

  @override
  String get updateCheckNow => '檢查更新';

  @override
  String get updateViewDetails => '查看更新說明';

  @override
  String get updateAutoCheckTitle => '啟動時自動檢查更新';

  @override
  String get updateAutoCheckDesc =>
      '已設定網址時，每 24 小時最多連線查詢一次最新版本；伺服器會看到你的 IP 位址與 App 版本，不會送出位置或其他個人資料。';

  @override
  String get updateUrlLabel => '版本檢查網址';

  @override
  String get updateUrlNotSet => '未設定';

  @override
  String get updateUrlEdit => '設定';

  @override
  String get updateUrlDialogTitle => '設定版本檢查網址';

  @override
  String get updateUrlDialogHint => 'https://example.org/star-note/latest.json';

  @override
  String get updateUrlDialogHelper =>
      '接受 HTTPS 格式的 Star Note 版本清單 JSON 或 GitHub latest release API 網址；留空則停用檢查。本程式不會自動下載或執行安裝檔。';

  @override
  String get updateUrlInvalid => '請輸入有效的 https:// 網址（不可含空白或帳密資訊），或留空以清除。';

  @override
  String get updateUrlClear => '清除';

  @override
  String updateBannerTitle(String current, String latest) {
    return '有新版本可用：v$current → v$latest';
  }

  @override
  String get updateBannerDismiss => '略過此版';

  @override
  String updateDialogTitle(String version) {
    return 'Star Note v$version';
  }

  @override
  String updateDialogVersionCompare(String current, String latest) {
    return '目前 v$current · 最新 v$latest';
  }

  @override
  String get updateDialogNotesHeading => '更新說明';

  @override
  String get updateDialogNoNotes => '此版本未附帶更新說明。';

  @override
  String get updateDialogSafetyNote => 'Star Note 僅提供外部下載頁面連結，不會自動下載或執行任何檔案。';

  @override
  String get updateOpenDownload => '開啟下載頁';

  @override
  String get updateCopyLink => '複製連結';

  @override
  String get updateLinkCopied => '已複製下載連結。';

  @override
  String get updateOpenLinkFailed => '無法自動開啟瀏覽器，請複製下方連結手動前往。';

  @override
  String get updateSettingsReadFailed => '無法讀取先前的版本檢查設定，已改名保留並回復預設值。';

  @override
  String get updateSettingsSaveFailed => '無法儲存版本檢查設定。';

  @override
  String get tonightLimitingResolution => '太近分不開';

  @override
  String get targetLimitExplainResolution =>
      '兩顆星靠得太近，這套器材分不開。提高倍率、加大口徑或等氣流穩定會有幫助。';

  @override
  String get tonightLimitingWeather => '天氣受限';

  @override
  String get targetLimitExplainWeather => '預報顯示雲量、水氣霾害或氣流不穩，會降低此目標的可見程度。';

  @override
  String get weatherSummaryLabel => '天氣條件';

  @override
  String get weatherVerdictGo => '值得出門';

  @override
  String get weatherVerdictMarginal => '勉強可看';

  @override
  String get weatherVerdictStayHome => '建議在家';

  @override
  String get weatherLevelExcellent => '極佳';

  @override
  String get weatherLevelGood => '良好';

  @override
  String get weatherLevelAverage => '普通';

  @override
  String get weatherLevelPoor => '偏弱';

  @override
  String get weatherLevelBad => '不佳';

  @override
  String get weatherCloudLabel => '雲量';

  @override
  String weatherCloudDetail(int total, int low, int mid, int high) {
    return '$total%（低/中/高 $low/$mid/$high%）';
  }

  @override
  String get weatherTransparencyLabel => '透明度';

  @override
  String get weatherSeeingLabel => '視寧度';

  @override
  String get weatherHumidityLabel => '濕度';

  @override
  String get weatherDewPointLabel => '露點';

  @override
  String weatherDewPointRisk(String dewPointC) {
    return '$dewPointC°C（易起霧）';
  }

  @override
  String get weatherWindLabel => '風速';

  @override
  String weatherWindSpeed(int kmh) {
    return '$kmh km/h';
  }

  @override
  String get weatherRefresh => '更新';

  @override
  String get weatherLoading => '正在取得 Open-Meteo 天氣預報…';

  @override
  String get weatherUpdating => '更新中…';

  @override
  String get weatherOutOfRange => '所選日期超出 7 天預報範圍。';

  @override
  String get weatherUnavailable => '無法取得天氣預報（離線模式，評分未計入天氣）。';

  @override
  String weatherStatusUpdated(String time) {
    return '更新於 $time';
  }

  @override
  String weatherStatusCached(String time) {
    return '快取 $time';
  }

  @override
  String weatherStatusStale(String time) {
    return '離線 · 快取 $time';
  }

  @override
  String get weatherStatusOffline => '離線';

  @override
  String get weatherSettingsHeading => '天氣預報';

  @override
  String get weatherSettingsToggleTitle => '自動取得天氣預報';

  @override
  String get weatherPrivacyNote =>
      '開啟後，App 會把觀測地點四捨五入到約 1 公里的座標送到 Open-Meteo（api.open-meteo.com）取得預報，對方也會看到你的 IP 位址。不會送出地點名稱或其他資料。';

  @override
  String get weatherDisabled => '天氣預報已關閉。';

  @override
  String get weatherAttribution => '資料：Open-Meteo.com';

  @override
  String get weatherAttributionLicense => '資料來源：Open-Meteo.com（CC BY 4.0）。';

  @override
  String get weatherPrivacyLink => '隱私';

  @override
  String get exportButton => '匯出';

  @override
  String get exportDialogTitle => '匯出觀測清單';

  @override
  String get exportFormatHeading => '檔案格式';

  @override
  String get exportFormatCsvTitle => 'CSV 試算表 (.csv)';

  @override
  String get exportFormatCsvDesc => 'UTF-8 含 BOM，以 Excel 或試算表開啟不亂碼。';

  @override
  String get exportFormatPdfTitle => '可列印清單 (.pdf)';

  @override
  String get exportFormatPdfDesc => 'A4 紙本天文台帳本排版，含整晚行程表、座標與現場打勾欄。';

  @override
  String get exportFormatStellariumTitle => 'Stellarium 觀測清單 (.sol)';

  @override
  String get exportFormatStellariumDesc =>
      '適用於 Stellarium 0.21.2 以上版本的單一觀測清單 JSON。';

  @override
  String get exportFormatSkySafariTitle => 'SkySafari 觀測清單 (.skylist)';

  @override
  String get exportFormatSkySafariDesc => 'SkySafari 3.0 純文字清單，含星表編號與觀測備註。';

  @override
  String get exportFormatNinaJsonTitle => 'N.I.N.A. 序列 (.json)';

  @override
  String get exportFormatNinaJsonDesc =>
      '在 N.I.N.A. 進階序列器用「載入序列」開啟，含 J2000 座標。';

  @override
  String get exportScopeHeading => '匯出範圍';

  @override
  String exportScopeScheduled(int count) {
    return '僅整晚行程表（$count 個目標）';
  }

  @override
  String exportScopeCurrent(int count) {
    return '目前篩選清單（$count 個目標）';
  }

  @override
  String exportScopeAllVisible(int count) {
    return '全部可見目標（$count 個目標）';
  }

  @override
  String get exportFolderLabel => '儲存資料夾';

  @override
  String get exportFileNameLabel => '檔案名稱';

  @override
  String get exportAction => '匯出檔案';

  @override
  String get exportChooseLocationAction => '選擇儲存位置…';

  @override
  String get exportCancelled => '已取消匯出。';

  @override
  String get exportWorking => '正在產生檔案…';

  @override
  String get exportClose => '關閉';

  @override
  String get exportCopyPath => '複製路徑';

  @override
  String get exportPathCopied => '已複製檔案路徑。';

  @override
  String exportSavedSummary(int count, String size) {
    return '已匯出 $count 個目標（$size）至：';
  }

  @override
  String get exportErrorEmptyFolder => '請輸入儲存資料夾路徑。';

  @override
  String get exportErrorInvalidFileName => '請輸入有效的檔案名稱。';

  @override
  String exportErrorWriteFailed(String reason) {
    return '無法寫入檔案：$reason';
  }

  @override
  String get exportErrorFileInUse => '檔案正由其他程式開啟中，請先關閉該檔案後再試。';

  @override
  String get exportErrorAccessDenied => '沒有這個資料夾的寫入權限，請改選其他資料夾。';

  @override
  String get exportErrorPickerUnavailable => '這台裝置沒有可用的檔案儲存程式。';

  @override
  String get exportErrorWriteFailedGeneric => '無法寫入檔案，請換個位置再試一次。';

  @override
  String get exportSheetTitle => '觀測清單與行程表';

  @override
  String get exportScheduleHeading => '整晚行程表';

  @override
  String get exportListHeading => '觀測清單';

  @override
  String get exportMetaSite => '地點';

  @override
  String get exportMetaDate => '日期';

  @override
  String get exportMetaSky => '夜空與條件';

  @override
  String get exportMetaMoon => '月相';

  @override
  String get exportMetaEquipment => '設備';

  @override
  String get exportMetaScope => '匯出範圍';

  @override
  String exportMoonRise(String time) {
    return '月出 $time';
  }

  @override
  String exportMoonSet(String time) {
    return '月落 $time';
  }

  @override
  String exportMoonMaxAlt(int deg) {
    return '最高仰角 $deg°';
  }

  @override
  String get exportTwilightSunset => '日落';

  @override
  String get exportTwilightCivilDusk => '民用暮';

  @override
  String get exportTwilightNauticalDusk => '航海暮';

  @override
  String get exportTwilightAstroDusk => '天文暮';

  @override
  String get exportTwilightAstroDawn => '天文曙';

  @override
  String get exportTwilightNauticalDawn => '航海曙';

  @override
  String get exportTwilightCivilDawn => '民用曙';

  @override
  String get exportTwilightSunrise => '日出';

  @override
  String get exportColOrder => '順序';

  @override
  String get exportColDesignation => '編號';

  @override
  String get exportColSecondaryDesignation => '副編號';

  @override
  String get exportColName => '名稱';

  @override
  String get exportColType => '類型';

  @override
  String get exportColConstellation => '星座';

  @override
  String get exportColMagnitude => '星等';

  @override
  String get exportColSurfaceBrightness => '表面亮度';

  @override
  String get exportColAngularSize => '視大小';

  @override
  String get exportColRaJ2000 => '赤經 (J2000)';

  @override
  String get exportColDecJ2000 => '赤緯 (J2000)';

  @override
  String get exportColRaDeg => '赤經 (°)';

  @override
  String get exportColDecDeg => '赤緯 (°)';

  @override
  String get exportColScheduledWindow => '排程時段';

  @override
  String get exportColBestTime => '最佳時間';

  @override
  String get exportColAltitudeDeg => '仰角 (°)';

  @override
  String get exportColAzimuthDeg => '方位角 (°)';

  @override
  String get exportColDirection => '方位';

  @override
  String get exportColPeakAltitudeDeg => '最高仰角 (°)';

  @override
  String get exportColPeakTime => '最高時間';

  @override
  String get exportColAirmass => '大氣質量';

  @override
  String get exportColScore => '評分';

  @override
  String get exportColVisibleWindows => '可見時段';

  @override
  String get exportColLimitingFactor => '主要限制';

  @override
  String get exportColNotes => '觀測備註';

  @override
  String get exportPdfColTime => '時段';

  @override
  String get exportPdfColTarget => '目標';

  @override
  String get exportPdfColAltAz => '仰角 / 方位';

  @override
  String get exportPdfColLog => '紀錄';

  @override
  String get exportPdfColWindow => '最佳 / 可見時段';

  @override
  String get exportPdfColAltAir => '仰角 / 氣團';

  @override
  String get exportPdfEmptyList => '目前範圍沒有可匯出的目標。';

  @override
  String exportPdfPageOf(int page, int total) {
    return '第 $page / $total 頁';
  }

  @override
  String get tutorialsNavLabel => '教學';

  @override
  String get glossaryTitle => '名詞小辭典';

  @override
  String get glossaryEntrySummary => '查看觀測常用名詞的解釋。';

  @override
  String get glossarySearchHint => '搜尋名詞（中文或英文）';

  @override
  String get glossaryEmpty => '沒有符合的名詞。';

  @override
  String get glossaryRelated => '相關名詞';

  @override
  String get glossaryClose => '關閉';

  @override
  String get glossaryLoadFailed => '無法載入名詞小辭典。';

  @override
  String get tutorialsPageTitle => '教學中心';

  @override
  String get tutorialsSearchHint => '搜尋教學、軟體或主題';

  @override
  String get tutorialsFilterAllCategories => '全部分類';

  @override
  String get tutorialsFilterAllSoftware => '全部軟體';

  @override
  String get tutorialsFilterAllLevels => '全部程度';

  @override
  String get tutorialsLevelBeginner => '新手';

  @override
  String get tutorialsLevelAdvanced => '進階';

  @override
  String get tutorialsClearFilters => '清除篩選';

  @override
  String tutorialsCount(int count) {
    return '$count 篇教學';
  }

  @override
  String get tutorialsEmptyMatch => '沒有符合目前搜尋或篩選條件的教學。';

  @override
  String get tutorialsLoadFailed => '無法載入離線教學目錄。';

  @override
  String get tutorialsDocLoadFailed => '無法載入這篇離線教學內容。';

  @override
  String get tutorialsQuickAccessHeading => '現場快速入口';

  @override
  String get tutorialsCatalogueHeading => '全部教學';

  @override
  String tutorialsEstimatedMinutes(int minutes) {
    return '$minutes 分鐘';
  }

  @override
  String tutorialsUpdatedDate(String date) {
    return '核對日期 $date';
  }

  @override
  String get tutorialsSoftwareHeading => '核對軟體版本';

  @override
  String get tutorialsPrerequisitesHeading => '建議先讀';

  @override
  String get tutorialsOfficialLinksHeading => '官方連結';

  @override
  String get tutorialsOfficialLinksNote => '外部連結會以系統瀏覽器開啟；本程式不含第三方軟體安裝檔。';

  @override
  String get tutorialsCopyLink => '複製網址';

  @override
  String get tutorialsLinkCopied => '已複製連結。';

  @override
  String get tutorialsOpenLinkFailed => '無法自動開啟瀏覽器，請複製連結手動前往。';

  @override
  String get tutorialsSolarWarningTitle => '涉及太陽安全';

  @override
  String get tutorialsSolarWarningBody => '將任何望遠鏡、鏡頭或相機對準太陽前，請先完整閱讀太陽觀測安全指南。';

  @override
  String get tutorialsOpenSolarSafety => '閱讀安全指南';

  @override
  String get tutorialsSolarTag => '太陽安全';

  @override
  String get tutorialsScreenshotPending => '截圖待補';

  @override
  String get tutorialsViewStructured => '步驟與檢索視圖';

  @override
  String get tutorialsViewFullText => '完整全文';

  @override
  String get tutorialsWorkflowStepsHeading => '整晚步驟流程';

  @override
  String tutorialsWorkflowStepLabel(int index) {
    return '步驟 $index';
  }

  @override
  String get tutorialsWorkflowChecklistHeading => '今晚檢查清單';

  @override
  String tutorialsWorkflowChecklistProgress(int done, int total) {
    return '已勾選 $done / $total';
  }

  @override
  String get tutorialsWorkflowRelatedGuides => '對應教學';

  @override
  String get tutorialsTroubleshootSearchHint => '依症狀、原因或解法搜尋';

  @override
  String get tutorialsTroubleshootAllStages => '全部階段';

  @override
  String get tutorialsTroubleshootCause => '原因';

  @override
  String get tutorialsTroubleshootFix => '解法';

  @override
  String get tutorialsTroubleshootSeeAlso => '詳見';

  @override
  String get tutorialsTroubleshootNoMatch => '找不到符合的症狀，請換個關鍵字或切回「全部階段」。';

  @override
  String get tutorialsCategorySafety => '安全';

  @override
  String get tutorialsCategoryCapture => '擷取';

  @override
  String get tutorialsCategoryGuiding => '導星';

  @override
  String get tutorialsCategoryAutomation => '排程自動化';

  @override
  String get tutorialsCategoryPlateSolving => '星場解析';

  @override
  String get tutorialsCategoryPlanetaryProcessing => '行星與月面後製';

  @override
  String get tutorialsCategoryDeepSkyProcessing => '深空處理';

  @override
  String get tutorialsCategorySpectroscopy => '光譜';

  @override
  String get tutorialsCategoryWorkflow => '工作流程';

  @override
  String get tutorialsCategoryTroubleshooting => '疑難排解';

  @override
  String get targetDetailHowToImageHeading => '怎麼拍這個';

  @override
  String get targetDetailHowToImageM42 =>
      '依照完整 M42 整晚流程：極軸校正、導星、長短雙曝光序列與 Siril 疊圖。';

  @override
  String get targetDetailHowToImageDeepSky =>
      '深空長曝光流程：極軸校正、PHD2 導星、N.I.N.A. 構圖與排程，再用 Siril 疊圖處理。曝光與構圖依目標亮度與大小調整。';

  @override
  String get targetDetailHowToImageSolar =>
      '先在望遠鏡最前端裝好合格的全口徑太陽濾鏡、蓋上尋星鏡，再用 SharpCap 錄影、疊圖，最後用 ImPPG 銳化。';

  @override
  String get targetDetailHowToImagePlanetary =>
      '幸運成像流程：用 SharpCap 錄製高影格率 SER 影片，再交由 AutoStakkert 疊圖與銳化。';

  @override
  String get targetDetailHowToImageStar =>
      '可用 SharpCap 拍攝恆星或光譜影像，並在 BASS Project 中完成波長校正與譜線辨識。';

  @override
  String get targetDetailOpenWorkflow => '查看對應流程';

  @override
  String targetDetailOpenTutorialNamed(String title) {
    return '查看：$title';
  }

  @override
  String get targetDetailOpenTutorials => '教學中心';

  @override
  String get tonightNavLabel => '夜空';

  @override
  String get navToolsHeading => '設定與工具';

  @override
  String get journalTitle => '觀測日誌';

  @override
  String get journalViewList => '列表';

  @override
  String get journalViewCalendar => '日曆';

  @override
  String get journalSearchHint => '搜尋目標、地點、設備或筆記';

  @override
  String journalSummary(int entries, int targets) {
    return '$entries 筆紀錄 · $targets 個目標';
  }

  @override
  String get journalEmptyTitle => '還沒有觀測紀錄';

  @override
  String get journalEmptyBody =>
      '在夜空清單裡，按目標旁的「記錄」。時間、地點、設備、月相與天空亮度會自動記下，筆記和照片之後再補。';

  @override
  String get journalNoMatches => '沒有符合搜尋的紀錄。';

  @override
  String get journalLoadFailed => '讀不到觀測日誌。資料沒有被更動，請重新開啟 App 再試。';

  @override
  String get journalSessionOnly => '沒有可用的 App 資料夾，紀錄只會保留到關閉 App 為止。';

  @override
  String journalNightCount(int count) {
    return '$count 筆';
  }

  @override
  String get journalNoNotes => '沒有筆記';

  @override
  String journalPhotoCount(int count) {
    return '$count 張照片';
  }

  @override
  String get journalCalendarPrev => '上個月';

  @override
  String get journalCalendarNext => '下個月';

  @override
  String get journalCalendarNoEntries => '這晚沒有紀錄。';

  @override
  String journalCalendarDaySemantics(String date, int count) {
    return '$date，$count 筆紀錄';
  }

  @override
  String get journalLogAction => '記錄';

  @override
  String get journalLoggedAction => '已記錄';

  @override
  String get journalLogTooltip => '記入觀測日誌';

  @override
  String get journalLoggedTooltip => '這晚已記錄，開啟紀錄';

  @override
  String journalLoggedSnack(String target, String time) {
    return '已記錄 $target（$time）';
  }

  @override
  String get journalSnackEdit => '編輯';

  @override
  String get journalLogFailed => '無法寫入觀測日誌。';

  @override
  String get journalEditorTitle => '觀測紀錄';

  @override
  String get journalFieldTime => '觀測時間';

  @override
  String get journalChangeTime => '修改時間';

  @override
  String get journalFieldSite => '地點';

  @override
  String get journalFieldEquipment => '設備';

  @override
  String get journalEquipmentNakedEye => '肉眼';

  @override
  String journalEquipmentAperture(String aperture) {
    return '口徑 $aperture mm';
  }

  @override
  String get journalFieldMoon => '月亮';

  @override
  String get journalMoonBelow => '在地平線下';

  @override
  String get journalFieldSky => '天空亮度';

  @override
  String journalSkyValue(String value) {
    return '$value mag/arcsec²';
  }

  @override
  String get journalFieldWeather => '天氣';

  @override
  String journalWeatherCloud(int pct) {
    return '雲量 $pct%';
  }

  @override
  String journalWeatherHumidity(int pct) {
    return '濕度 $pct%';
  }

  @override
  String get journalWeatherNone => '當時沒有天氣預報';

  @override
  String get journalSnapshotHeading => '當時條件';

  @override
  String get journalSeeingLabel => '視寧度';

  @override
  String get journalTransparencyLabel => '透明度';

  @override
  String get journalSeeingHint => '星點穩不穩？1 是一直抖動，5 是非常穩定。';

  @override
  String get journalTransparencyHint => '天空通不通透？1 是霧濛濛，5 是非常清澈。';

  @override
  String get journalRating1 => '很差';

  @override
  String get journalRating2 => '偏差';

  @override
  String get journalRating3 => '普通';

  @override
  String get journalRating4 => '好';

  @override
  String get journalRating5 => '極好';

  @override
  String get journalRatingNone => '未評分';

  @override
  String get journalRatingClear => '清除';

  @override
  String journalRatingSemantics(String label, int rating) {
    return '$label $rating 分（滿分 5）';
  }

  @override
  String get journalSkyFieldLabel => '天空亮度（mag/arcsec²）';

  @override
  String get journalSkyFieldHelp => '有 SQM 就填實測值；預設是模型估算，天還亮時留空。';

  @override
  String get journalSkyFieldError => '請輸入 10 到 25 之間的數值，或留空。';

  @override
  String get journalNotesLabel => '筆記';

  @override
  String get journalNotesHint => '看到了什麼？目鏡、細節、值得記下的事。';

  @override
  String get journalPhotosHeading => '照片';

  @override
  String get journalPhotosLocalNote => '照片只存在這台裝置，不會上傳。';

  @override
  String get journalAddPhoto => '附加照片';

  @override
  String get journalRemovePhoto => '移除照片';

  @override
  String get journalPhotoMissing => '找不到照片檔';

  @override
  String get journalPhotoUnavailable => '這台裝置無法附加照片。';

  @override
  String get journalPhotoUnsupported => '請選 JPG、PNG、WebP、GIF 或 BMP 圖片。';

  @override
  String get journalPhotoTooLarge => '圖片超過 40 MB。';

  @override
  String get journalPhotoReadFailed => '讀不到這張圖片。';

  @override
  String get journalPhotoWriteFailed => '無法把圖片複製進 App 資料夾。';

  @override
  String get journalPickerTitle => '選擇要附在日誌的照片';

  @override
  String get journalSave => '儲存';

  @override
  String get journalDelete => '刪除紀錄';

  @override
  String get journalDeleteConfirmTitle => '刪除這筆紀錄？';

  @override
  String get journalDeleteConfirmBody => '紀錄和 App 資料夾中的照片都會刪除。';

  @override
  String get journalDeleteConfirm => '刪除';

  @override
  String get journalCancel => '取消';

  @override
  String get journalSaveFailed => '儲存失敗。修改內容還在，請再試一次。';

  @override
  String get journalEntryMissing => '這筆紀錄已不存在。';

  @override
  String get journalDiscardTitle => '放棄修改？';

  @override
  String get journalDiscardBody => '這次填的筆記、評分、新照片和草圖都不會保留。';

  @override
  String get journalDiscard => '放棄';

  @override
  String get journalKeepEditing => '繼續編輯';

  @override
  String get journalAchievementsTitle => '成就與統計';

  @override
  String get journalAchievementsButton => '成就與統計';

  @override
  String get journalAchievementsHeading => '目錄收集';

  @override
  String get journalAchievementsMessier => '梅西耶';

  @override
  String get journalAchievementsCaldwell => '考德威爾';

  @override
  String get journalAchievementsHerschel400 => '赫歇爾 400';

  @override
  String get journalAchievementsSpectral => '光譜型';

  @override
  String journalAchievementsProgress(int observed, int total) {
    return '$observed / $total';
  }

  @override
  String journalAchievementsCompletedOn(String date) {
    return '已於 $date 完成';
  }

  @override
  String journalAchievementsMissingCount(int count) {
    return '尚缺 $count 項';
  }

  @override
  String get journalAchievementsShowMissing => '查看未完成清單';

  @override
  String get journalAchievementsHideMissing => '收合未完成清單';

  @override
  String get journalAchievementsCompleteAll => '這份清單的所有目標都已記錄。';

  @override
  String get journalStreakHeading => '連續觀測';

  @override
  String get journalStreakSolarTitle => '太陽連續觀測';

  @override
  String get journalStreakCurrent => '目前連續';

  @override
  String get journalStreakLongest => '最長連續';

  @override
  String get journalStreakTotalDays => '太陽觀測天數';

  @override
  String get journalStreakNightLongest => '最長連續觀測夜';

  @override
  String journalStreakDays(int days) {
    return '$days 天';
  }

  @override
  String journalStreakRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get journalStreakMilestones => '里程碑';

  @override
  String journalStreakMilestoneItem(int days) {
    return '$days 天';
  }

  @override
  String journalStreakNextMilestone(int days) {
    return '下一個里程碑：連續 $days 天';
  }

  @override
  String get journalStreakAllMilestones => '已達成所有太陽連續觀測里程碑。';

  @override
  String get journalStatsHeading => '日誌統計';

  @override
  String get journalStatsEmpty => '目前還沒有觀測紀錄。從夜空、太陽或光譜清單記錄目標後，進度與統計會自動出現在這裡。';

  @override
  String get journalStatsEntries => '紀錄數';

  @override
  String get journalStatsTargets => '不重複目標';

  @override
  String get journalStatsNights => '觀測夜數';

  @override
  String get journalStatsSites => '地點數';

  @override
  String get journalStatsPhotos => '含照片紀錄';

  @override
  String get journalStatsSpan => '紀錄範圍';

  @override
  String get journalStatsConditionsHeading => '觀測條件紀錄';

  @override
  String get journalStatsAvgSeeing => '平均視寧度';

  @override
  String get journalStatsAvgTransparency => '平均透明度';

  @override
  String get journalStatsDarkestSky => '最暗天空';

  @override
  String get journalStatsByKindHeading => '依模組';

  @override
  String get journalStatsKindNight => '夜空';

  @override
  String get journalStatsKindSolar => '太陽';

  @override
  String get journalStatsKindSpectrum => '光譜';

  @override
  String get journalStatsByCategoryHeading => '依目標分類';

  @override
  String get journalStatsCategoryOther => '其他';

  @override
  String get journalStatsMostObservedHeading => '最常觀測';

  @override
  String journalStatsTargetCount(int nights, int entries) {
    return '$nights 夜 · $entries 筆';
  }

  @override
  String get journalStatsMonthlyHeading => '每月活動';

  @override
  String journalStatsMonthSummary(int entries, int nights) {
    return '$entries 筆 · $nights 夜';
  }

  @override
  String get privacyTitle => '隱私與分享';

  @override
  String get privacySettingsEntryDesc => '同步與分享的座標模糊化、白話隱私說明與已匯入清單。';

  @override
  String get privacyLocationHeading => '觀測地點隱私';

  @override
  String get privacySyncFuzzTitle => '同步時模糊化觀測地點座標';

  @override
  String get privacySyncFuzzDesc => '本機資料庫維持精確座標；開啟後，上傳到雲端同步的地點與日誌座標會依下方精度取整。';

  @override
  String get privacySyncPrecisionLabel => '同步座標精度';

  @override
  String get privacySyncPrecisionReuploadHint =>
      '改成較粗的精度後，下次同步會把已上傳的地點與日誌重新以新精度上傳。';

  @override
  String get privacyShareDefaultLabel => '分享清單預設地點隱私';

  @override
  String get privacyPrecisionExact => '精確座標';

  @override
  String get privacyPrecisionApprox1km => '約 1 km（0.01°）';

  @override
  String get privacyPrecisionApprox10km => '約 10 km（0.1°）';

  @override
  String get privacyPrecisionApprox50km => '約 50 km（0.5°）';

  @override
  String get privacyShareOmit => '不含地點（預設私密）';

  @override
  String privacyFuzzPreviewLabel(String from, String to) {
    return '範例：$from → $to';
  }

  @override
  String get privacyNoticeHeading => 'Star Note 如何處理你的資料';

  @override
  String get privacyNoticeLocalTitle => '本機優先儲存';

  @override
  String get privacyNoticeLocalBody => '常用地點、設備檔、觀測日誌與偏好設定都儲存在本機的 SQLite 資料庫中。';

  @override
  String get privacyNoticeSitesTitle => '觀測地點預設私密';

  @override
  String get privacyNoticeSitesBody =>
      '分享清單預設不包含地點名稱與座標；雲端同步預設會模糊化地點與日誌座標，並可自行調整精度。';

  @override
  String get privacyNoticePhotosTitle => '日誌照片只留在本機';

  @override
  String get privacyNoticePhotosBody =>
      '附加的照片與草圖會複製到 App 私有資料夾，雲端同步預設不會上傳原始照片。';

  @override
  String get privacyNoticeNetworkTitle => '可選的外部網路查詢';

  @override
  String get privacyNoticeNetworkBody =>
      'Star Note 不含分析追蹤、廣告或第三方統計 SDK。只有在使用對應功能時才會連線：Open-Meteo 天氣預報（可於設定關閉，座標會取整至 0.01°）、手動地名搜尋（Nominatim）、開啟地圖點選時的 OpenStreetMap 圖磚、太陽頁的 NOAA／SDO／GONG 資料、開啟衛星過境頁時的 CelesTrak 軌道資料、開啟彗星與小行星頁時的 Minor Planet Center 軌道資料、可選的版本檢查、登入帳號時的 Google Firebase 驗證（identitytoolkit.googleapis.com、securetoken.googleapis.com；送出你的電子郵件與密碼，或在 Google 登入時由瀏覽器連到 accounts.google.com）、登入後的雲端同步（firestore.googleapis.com；登入期間會在 App 啟動、回到前景與資料變更約 30 秒後自動上傳地點、設備與觀測日誌，地點與日誌座標依隱私設定模糊化，原始照片不上傳），以及你自行輸入金鑰後才會使用的 Claude AI 導覽（api.anthropic.com，送出你的提問與今晚觀測摘要，座標取整至 0.01°，不含地點名稱；請它整理日誌筆記時只送筆記全文、目標名稱與觀測條件，不含地點、座標、照片和草圖）。開啟系統通知後，提醒也會在 App 執行中（Android 含背景）自行檢查：依相同的天氣設定下載預報；若曾用過衛星過境頁，也會更新 CelesTrak 軌道資料。';

  @override
  String get privacyNoticeKeysTitle => '帳號與金鑰';

  @override
  String get privacyNoticeKeysBody =>
      '登入為選用功能，不登入也能離線使用全部核心功能。若你登入帳號或啟用 AI 觀測導覽，登入權杖與你的 Anthropic API 金鑰只存在系統安全儲存區（Windows 認證管理員、Android Keystore），不會同步、上傳或寫進設定檔與紀錄檔。';

  @override
  String get privacyImportedHeading => '已匯入的分享清單';

  @override
  String get privacyImportedEmpty => '尚未匯入任何分享清單。點「匯入清單」可讀取同好分享的 JSON 或 CSV 檔。';

  @override
  String privacyImportedCount(int count) {
    return '$count 個目標';
  }

  @override
  String get privacyDeleteImportedTooltip => '移除已匯入清單';

  @override
  String get shareListButton => '分享清單';

  @override
  String get shareListDialogTitle => '分享觀測清單';

  @override
  String get shareListFormatHeading => '檔案格式';

  @override
  String get shareListFormatBoth => 'JSON + CSV';

  @override
  String get shareListFormatBothDesc => '同時產生 Star Note JSON（方便匯入）與可讀 CSV 表格。';

  @override
  String get shareListFormatJson => 'Star Note JSON（.json）';

  @override
  String get shareListFormatJsonDesc => '含備註與地點隱私標記的結構化檔案，可直接匯入。';

  @override
  String get shareListFormatCsv => '可讀 CSV（.csv）';

  @override
  String get shareListFormatCsvDesc =>
      '試算表可直接開啟的 UTF-8 表格，也可匯回 Star Note。不含地點與備註。';

  @override
  String get shareListLocationHeading => '地點隱私';

  @override
  String get shareListLocationOmittedPreview => '不會包含地點名稱與座標。';

  @override
  String shareListLocationFuzzedPreview(String coords) {
    return '僅含模糊座標（$coords），不包含地點名稱。';
  }

  @override
  String shareListLocationExactPreview(String name, String coords) {
    return '包含精確座標（$name：$coords）。';
  }

  @override
  String get shareListNoteLabel => '給同好的備註（選填）';

  @override
  String get shareListNoteHint => '簡短觀測說明或集合時間';

  @override
  String get shareListSaveAction => '產生分享檔';

  @override
  String get shareListSavedTitle => '已產生分享檔';

  @override
  String shareListSavedSummary(int count, int targets) {
    return '已儲存 $count 個檔案（$targets 個目標）';
  }

  @override
  String get shareListOpenPrivacy => '隱私設定';

  @override
  String get importListButton => '匯入清單';

  @override
  String get importListDialogTitle => '匯入分享清單';

  @override
  String get importListModeFile => '從檔案路徑';

  @override
  String get importListModeFilePicker => '從檔案';

  @override
  String get importListChooseFileButton => '選擇檔案（.json／.csv）';

  @override
  String get importListNoFileSelected => '尚未選擇檔案（上限 4 MB）';

  @override
  String importListSelectedFile(String name) {
    return '已選取：$name';
  }

  @override
  String get importListErrorNoFileSelected => '請先選擇 .json 或 .csv 檔案。';

  @override
  String get importListErrorTooLarge => '檔案超過 4 MB 上限，無法匯入。';

  @override
  String get importListModePaste => '貼上 JSON 或 CSV';

  @override
  String get importListPathLabel => '檔案路徑（.json 或 .csv）';

  @override
  String get importListPathHint => '輸入 Star Note 分享的 JSON 或 CSV 檔案路徑';

  @override
  String get importListPasteLabel => 'JSON 或 CSV 內容';

  @override
  String get importListPasteHint => '貼上分享的 .json 或 .csv 檔案內容';

  @override
  String get importListConfirmAction => '匯入';

  @override
  String get importListErrorEmpty => '請先輸入檔案路徑或貼上 JSON／CSV 內容。';

  @override
  String get importListErrorNotFound => '找不到檔案或無法讀取。';

  @override
  String get importListErrorFormat =>
      '無法解析這份清單，請確認為有效的 Star Note JSON 或 CSV 檔。';

  @override
  String get sharedListDetailTitle => '分享清單';

  @override
  String get sharedListLocationOmitted => '未含地點（私密）';

  @override
  String sharedListLocationApprox(int km, String coords) {
    return '約略地點（約 $km km）：$coords';
  }

  @override
  String sharedListLocationExact(String coords) {
    return '地點：$coords';
  }

  @override
  String get sharedListEmptyItems => '這份分享清單沒有目標。';

  @override
  String get importListFilterLists => 'Star Note 清單';

  @override
  String get importListFilterAll => '所有檔案';

  @override
  String get journalPhotoFilterImages => '圖片';

  @override
  String get remindersTitle => '提醒中心';

  @override
  String get remindersMenuAction => '提醒中心';

  @override
  String get remindersSectionActive => '目前提醒';

  @override
  String get remindersSectionUpcoming => '即將到來';

  @override
  String get remindersSectionDismissed => '已略過';

  @override
  String get remindersSectionRules => '提醒規則';

  @override
  String get remindersEmpty => '目前沒有符合條件的提醒。條件轉好或有天象接近時，會列在這裡。';

  @override
  String get remindersSessionOnlyBanner => '無法寫入本機設定，本次提醒設定與略過紀錄僅在關閉 App 前保留。';

  @override
  String get remindersSaveFailedBanner => '無法儲存提醒設定，請稍後再試。';

  @override
  String get remindersNoSiteNote => '尚未選擇觀測地點，提醒需要地點才能計算。';

  @override
  String get remindersLocalOnlyNote => '提醒規則、略過紀錄與已送出通知紀錄只保存在這台裝置，不會上傳同步。';

  @override
  String get remindersDismissAction => '略過';

  @override
  String get remindersRestoreAction => '恢復';

  @override
  String get remindersClearNewMoonTitle => '晴朗新月夜';

  @override
  String remindersClearNewMoonSummary(String cloud, String moon, String hours) {
    return '雲量 $cloud% · 月面照度 $moon% · 約 $hours 小時可看';
  }

  @override
  String get remindersWeatherImprovingTitle => '天氣預報轉好';

  @override
  String remindersWeatherImprovingSummary(String prev, String curr) {
    return '預估雲量由 $prev% 降至 $curr%';
  }

  @override
  String remindersEventSolarEclipse(String kind) {
    return '日食（$kind）';
  }

  @override
  String get remindersEventTransitMercury => '水星凌日';

  @override
  String get remindersEventTransitVenus => '金星凌日';

  @override
  String get remindersEventOther => '天文事件';

  @override
  String remindersEventMeteorPeak(String name) {
    return '$name極大';
  }

  @override
  String remindersEventStationPass(String name) {
    return '$name 過境';
  }

  @override
  String remindersEventPassSummary(String time, String elevation) {
    return '開始時間：$time · 最高仰角 $elevation°';
  }

  @override
  String remindersEventStartsAt(String time) {
    return '開始時間：$time';
  }

  @override
  String remindersScheduledAt(String time) {
    return '提醒時間：$time';
  }

  @override
  String get remindersEclipseKindTotal => '全食';

  @override
  String get remindersEclipseKindAnnular => '環食';

  @override
  String get remindersEclipseKindPartial => '偏食';

  @override
  String get remindersEclipseKindHybrid => '全環食';

  @override
  String get remindersRuleClearNewMoon => '今晚或明晚晴朗且接近新月';

  @override
  String remindersRuleClearNewMoonHint(String cloud, String moon) {
    return '雲量 ≤ $cloud%、月照度 ≤ $moon%';
  }

  @override
  String get remindersRuleEventStarting => '天象開始前提醒';

  @override
  String remindersRuleEventStartingHint(String hours, String days) {
    return '提前 $hours 小時提示（未來 $days 天內）；太空站過境提前 10 分鐘';
  }

  @override
  String get remindersRuleWeatherImproving => '天氣明顯轉好';

  @override
  String remindersRuleWeatherImprovingHint(String drop, String max) {
    return '雲量減少 ≥ $drop% 且低於 $max%';
  }

  @override
  String get remindersSolarSafetyLine =>
      '直接看太陽會傷眼：只用物鏡前端的合格太陽濾鏡或日食眼鏡，先讀太陽觀測安全須知。';

  @override
  String get remindersOpenSolarAction => '太陽觀測頁';

  @override
  String get remindersSectionSystemNotifications => '系統通知';

  @override
  String get remindersSystemSwitchTitle => '發送系統通知';

  @override
  String get remindersSystemPermissionGranted => '已允許通知，每筆到期提醒只會送出一次。';

  @override
  String get remindersSystemPermissionDenied => '尚未允許通知，開啟權限後才會收到系統提示。';

  @override
  String get remindersSystemPermissionPermanentlyDenied =>
      '系統設定已封鎖通知，請至系統設定開啟後再試。';

  @override
  String get remindersSystemUnsupported => '此平台尚未接上系統通知，提醒仍會留在這裡顯示。';

  @override
  String get remindersRequestPermissionAction => '允許通知';

  @override
  String get remindersSendTestAction => '發送測試通知';

  @override
  String get remindersTestNotificationTitle => 'Star Note 提醒測試';

  @override
  String get remindersTestNotificationBody => '這台裝置的系統通知已可正常運作。';

  @override
  String get remindersTestNotificationSent => '已送出測試通知。';

  @override
  String get remindersTestNotificationFailed => '無法送出測試通知，請確認通知權限。';

  @override
  String get aiSettingsTitle => 'AI 觀測助手（Claude API）';

  @override
  String get aiSettingsEntryDesc => '自帶 Claude API 金鑰以啟用今晚導覽與問答。';

  @override
  String get aiSettingsStatusHeading => '金鑰狀態';

  @override
  String get aiSettingsStatusSaved => '已存於本機安全儲存';

  @override
  String get aiSettingsStatusNotSet => '尚未設定';

  @override
  String get aiSettingsStatusUnsupported => '此平台不支援系統安全儲存，本 App 不會以明文保存金鑰。';

  @override
  String get aiSettingsKeyHeading => 'Anthropic API 金鑰';

  @override
  String get aiSettingsKeyLabel => 'Claude API 金鑰';

  @override
  String get aiSettingsKeyHint => 'sk-ant-...';

  @override
  String get aiSettingsKeyReplaceHint => '輸入新金鑰即可取代目前已儲存的金鑰。';

  @override
  String get aiSettingsKeyShow => '顯示';

  @override
  String get aiSettingsKeyHide => '隱藏';

  @override
  String get aiSettingsSaveAction => '儲存金鑰';

  @override
  String get aiSettingsTestAction => '測試連線';

  @override
  String get aiSettingsTestingAction => '測試中…';

  @override
  String get aiSettingsDeleteAction => '刪除金鑰';

  @override
  String get aiSettingsDeleteDialogTitle => '刪除 Claude API 金鑰';

  @override
  String get aiSettingsDeleteDialogBody => '這會從本機安全儲存移除金鑰；重新輸入前，AI 功能會保持關閉。';

  @override
  String get aiSettingsDeleteConfirm => '刪除';

  @override
  String get aiSettingsFeedbackSaved => '金鑰已存至本機安全儲存。';

  @override
  String get aiSettingsFeedbackDeleted => '已刪除儲存的金鑰。';

  @override
  String aiSettingsFeedbackTestOk(String model) {
    return '連線成功（$model）。';
  }

  @override
  String get aiSettingsFeedbackMissingKey => '請先輸入 API 金鑰。';

  @override
  String get aiSettingsFeedbackInvalidKey => 'API 金鑰格式不正確或遭 Anthropic 拒絕。';

  @override
  String get aiSettingsFeedbackQuotaExceeded => 'Anthropic 帳號額度或餘額不足，請檢查帳單設定。';

  @override
  String get aiSettingsFeedbackRateLimited => '已達請求頻率上限，請稍後再試。';

  @override
  String aiSettingsFeedbackRateLimitedRetry(String seconds) {
    return '已達請求頻率上限，請於 $seconds 秒後再試。';
  }

  @override
  String get aiSettingsFeedbackOverloaded => 'Anthropic 服務暫時忙碌，請稍後再試。';

  @override
  String get aiSettingsFeedbackOffline => '無法連線至 api.anthropic.com，請檢查網路狀態。';

  @override
  String get aiSettingsFeedbackTimeout => '連線逾時，請在網路穩定時再試。';

  @override
  String get aiSettingsFeedbackModelUnavailable =>
      '目前使用的 Claude 模型已無法使用，請更新 Star Note。';

  @override
  String get aiSettingsFeedbackServerError => 'Anthropic 伺服器回傳錯誤，請稍後再試。';

  @override
  String get aiSettingsFeedbackStorageError => '無法存取本機安全儲存。';

  @override
  String get aiSettingsNotesHeading => '金鑰與資料處理說明';

  @override
  String get aiSettingsNoteStorage =>
      '金鑰只存在本機系統安全儲存（Windows 認證管理員或 Android Keystore），不會同步也不會上傳至 Star Note。';

  @override
  String get aiSettingsNoteBilling =>
      '請求直接經由 HTTPS 傳送至 api.anthropic.com，費用由你自己的 Anthropic 帳號計費；內容僅包含你的提問與今晚觀測摘要（取至 0.01° 的約略座標、日期、設備與目標清單）。整理日誌筆記時只送筆記全文、目標名稱與觀測條件。';

  @override
  String get aiSettingsNoteGrounding =>
      '天體位置、時間與評分一律由本機計算引擎產生；AI 僅負責解讀數據，且不會繞過太陽濾鏡安全檢查。';

  @override
  String get aiGuideTitle => '今晚導覽與問答';

  @override
  String get aiGuideTargetTitle => '目標觀測問答';

  @override
  String get aiGuideTonightButton => '今晚導覽';

  @override
  String get aiGuideTargetButton => '詢問此目標觀測建議';

  @override
  String get aiGuideClearAction => '清除對話';

  @override
  String get aiGuideDisabledTitle => '尚未啟用 AI 觀測導覽';

  @override
  String get aiGuideDisabledBody =>
      '此功能為選用，不輸入金鑰也不影響星曆與清單計算。若要啟用今晚導覽與問答，請到「顯示設定 → AI 觀測助手（Claude API）」輸入你自己的 Anthropic API 金鑰（僅存於本機安全儲存）。';

  @override
  String get aiGuideOpenSettings => '前往金鑰設定';

  @override
  String get aiGuideIntroHeading => '今晚觀測導覽';

  @override
  String aiGuideTargetHeading(String target) {
    return '目標導覽：$target';
  }

  @override
  String get aiGuideIntroBody =>
      '回答一律以今晚本機引擎算出的時間、高度、月相與天況為依據，並會自動核對回答中的數字是否與星表相符。';

  @override
  String get aiGuideGenerateAction => '產生今晚導覽';

  @override
  String get aiGuideGenerateTargetAction => '產生此目標導覽';

  @override
  String get aiGuideSuggestionsHeading => '常見問題';

  @override
  String get aiGuideSuggestOrder => '今晚應該照什麼順序看比較順？';

  @override
  String get aiGuideSuggestConditions => '月光和天氣對今晚影響大嗎？';

  @override
  String get aiGuideSuggestBeginnerStart => '我是新手，今晚從哪個目標開始最容易找到？';

  @override
  String aiGuideSuggestTargetTiming(String target) {
    return '$target 今晚幾點看最合適？';
  }

  @override
  String aiGuideSuggestTargetImaging(String target) {
    return '想拍 $target 要參考哪幾篇教學？';
  }

  @override
  String get aiGuideRoleUser => '你的提問';

  @override
  String get aiGuideRoleAssistant => '觀測導覽';

  @override
  String get aiGuideStreaming => '撰寫中…';

  @override
  String get aiGuideThinking => '正在整理今晚數據…';

  @override
  String get aiGuideCitedTutorialsHeading => '相關教學';

  @override
  String get aiGuideDiscrepancyTitle => '部分數字與本機計算引擎不符，請以星表數據為準：';

  @override
  String aiGuideDiscrepancyItem(String claimed, String nearest) {
    return '回答寫 $claimed（引擎最近值 $nearest）';
  }

  @override
  String aiGuideDiscrepancyItemNoNearest(String claimed) {
    return '回答寫 $claimed（不在目前引擎資料內）';
  }

  @override
  String aiGuideVerifiedFigures(int count) {
    return '已核對 $count 項數字，與引擎資料一致';
  }

  @override
  String get aiGuideIncompleteNote => '回答未完成，內容可能缺漏。';

  @override
  String get aiGuideInputHint => '輸入關於今晚清單、器材或觀測順序的問題…';

  @override
  String get aiGuideSendAction => '送出';

  @override
  String get aiGuideStopAction => '停止';

  @override
  String get recommendationsTitle => '個人化推薦';

  @override
  String get recommendationsAction => '推薦';

  @override
  String get recommendationsSubtitle => '依觀測日誌、分類偏好與今晚天況排序。';

  @override
  String get recommendationsSubtitleNoJournal =>
      '目前尚無觀測日誌，先列出今晚條件最佳的目標；開始記錄後會自動調整排序。';

  @override
  String get recommendationsExcludeObserved => '排除已看過的目標';

  @override
  String get recommendationsPreferredCategories => '偏好分類';

  @override
  String get recommendationsWriteReasonsAi => '用 AI 寫推薦理由';

  @override
  String get recommendationsGeneratingAi => '撰寫理由中…';

  @override
  String get recommendationsAiFailed => '無法取得 AI 理由，先保留規則式說明。';

  @override
  String get recommendationsAiLabel => 'AI 筆記';

  @override
  String get recommendationsEmpty => '沒有符合目前條件的目標，試著取消「排除已看過的目標」或切換分類。';

  @override
  String get recommendationsNoneVisible => '今晚沒有條件夠好的目標，可以換一晚或調整器材後再看。';

  @override
  String recommendationsObservedCount(int count) {
    return '已記錄 $count 次';
  }

  @override
  String get recommendationsReasonUnobserved => '尚未觀測';

  @override
  String get recommendationsReasonMessier => '推進梅西耶進度';

  @override
  String get recommendationsReasonCaldwell => '推進考德威爾進度';

  @override
  String get recommendationsReasonFavoriteCategory => '符合偏好分類';

  @override
  String get recommendationsReasonHighScore => '今晚評分高';

  @override
  String get recommendationsReasonOptimalAltitude => '仰角理想';

  @override
  String get recommendationsReasonRevisit => '適合重看';

  @override
  String get nlpQueryHint => '試著輸入「這週末在合歡山拍星雲」「明天白天看太陽」';

  @override
  String get nlpQueryLabel => '自然語言輸入';

  @override
  String get nlpQuerySubmit => '查詢';

  @override
  String get nlpQueryClear => '清除輸入';

  @override
  String get nlpQueryResolving => '解析條件與地點中…';

  @override
  String nlpQueryApplied(String summary) {
    return '已套用：$summary';
  }

  @override
  String get nlpQueryAiTag => '由 AI 解析';

  @override
  String get nlpQueryOsmAttribution => '© OpenStreetMap';

  @override
  String get nlpQueryUnrecognized =>
      '無法解析這句話。可以指定時間、地點或目標，例如「下週六在合歡山拍星雲」「明天白天」。';

  @override
  String nlpQueryPlaceNotFound(String place) {
    return '找不到「$place」，已先套用其餘條件。';
  }

  @override
  String nlpQueryPlaceSearchFailed(String place) {
    return '地名查詢暫時失敗（$place），請檢查網路或手動選地點。';
  }

  @override
  String get nlpQueryAiFailed => 'AI 解析暫時無法使用，請改用簡短的時間、地點或目標類型。';

  @override
  String get nlpQueryDismiss => '關閉提示';

  @override
  String get nlpQueryPrivacyNote =>
      '輸入未儲存的地名送出查詢時，會把該地名與介面語言送到 OpenStreetMap 的 Nominatim 服務（對方也會看到你的 IP）；打字時不會送出。';

  @override
  String nlpQueryConfirmSite(String place) {
    return '加入並切換到「$place」（© OpenStreetMap）';
  }

  @override
  String nlpQuerySiteFound(String place) {
    return '已在 OpenStreetMap 找到「$place」，確認後才會加入並切換。';
  }

  @override
  String get tonightLimitingHorizon => '地平線遮蔽';

  @override
  String get targetLimitExplainHorizon => '這段時間落在這個地點設定的地平線遮蔽輪廓後方，需等目標升高避開遮蔽物。';

  @override
  String get siteHorizonTitle => '地平線遮蔽';

  @override
  String get siteHorizonClear => '無遮蔽（0°）';

  @override
  String siteHorizonSummary(int maxDeg, int meanDeg) {
    return '最高 $maxDeg° · 平均 $meanDeg°';
  }

  @override
  String get siteHorizonEdit => '編輯地平線輪廓';

  @override
  String siteHorizonTag(int maxDeg) {
    return '遮蔽 ≤$maxDeg°';
  }

  @override
  String get horizonEditorTitle => '地平線遮蔽編輯';

  @override
  String get horizonEditorHint => '在圖上拖曳畫出建築、樹木或山脊的高度。落在輪廓線下方的時段會自動從評分與排程中排除。';

  @override
  String get horizonEditorApply => '套用';

  @override
  String get horizonEditorUndo => '復原';

  @override
  String get horizonEditorClear => '清除 (0°)';

  @override
  String horizonEditorPresetFlat(int deg) {
    return '全周 $deg°';
  }

  @override
  String horizonEditorReadout(int azDeg, String dir, int altDeg) {
    return '方位 $azDeg°（$dir）· 遮蔽高度 $altDeg°';
  }

  @override
  String horizonEditorSummary(int maxDeg, int meanDeg, int percent) {
    return '最高 $maxDeg° · 平均 $meanDeg° · 遮蔽範圍 $percent%';
  }

  @override
  String get horizonEditorSectorsTitle => '八方位快速微調（各 45°）';

  @override
  String get horizonEditorChartSemantics =>
      '互動式地平線輪廓圖，方位角 0 到 360 度、遮蔽高度 0 到 90 度';

  @override
  String horizonEditorDecreaseSector(String dir) {
    return '$dir方遮蔽降低 5 度';
  }

  @override
  String horizonEditorIncreaseSector(String dir) {
    return '$dir方遮蔽提高 5 度';
  }

  @override
  String get skyPointerButton => '指天尋星';

  @override
  String get skyPointerTitle => '指天尋星';

  @override
  String get skyPointerHint => '將手機背面朝向夜空，依箭頭旋轉至目標方向。';

  @override
  String get skyPointerTargetLabel => '目標';

  @override
  String get skyPointerAimLabel => '目前指向';

  @override
  String get skyPointerSeparationLabel => '角距';

  @override
  String get skyPointerOnTarget => '已對準目標';

  @override
  String get skyPointerBehindNote => '目標在手機背面另一側，請轉身。';

  @override
  String skyPointerTurnLeft(String deg) {
    return '向左轉 $deg°';
  }

  @override
  String skyPointerTurnRight(String deg) {
    return '向右轉 $deg°';
  }

  @override
  String skyPointerRaise(String deg) {
    return '抬高 $deg°';
  }

  @override
  String skyPointerLower(String deg) {
    return '放低 $deg°';
  }

  @override
  String get skyPointerAligned => '方向一致';

  @override
  String get skyPointerBelowHorizon => '目標目前位於地平線以下，暫時無法直接指天觀測。';

  @override
  String get skyPointerOutsideWindow => '目前時間不在本晚計算時段內，改用計畫建議時刻位置。';

  @override
  String get skyPointerAccuracyLabel => '感測器精度';

  @override
  String get skyPointerAccuracyHigh => '高';

  @override
  String get skyPointerAccuracyMedium => '中';

  @override
  String get skyPointerAccuracyLow => '低';

  @override
  String get skyPointerAccuracyUnreliable => '不可靠';

  @override
  String get skyPointerAccuracyUnknown => '未知';

  @override
  String get skyPointerCalibrationHint => '請將手機在空中緩慢畫出 8 字形，以校正電子羅盤。';

  @override
  String get skyPointerMagneticNote => '已依所在地磁偏角換算成真北；附近有金屬或磁鐵仍可能偏差。';

  @override
  String get skyPointerDeclinationLabel => '磁偏角';

  @override
  String skyPointerDeclinationApplied(String deg) {
    return '$deg（已校正）';
  }

  @override
  String get skyPointerSourceRotationVector => '陀螺儀＋指南針融合';

  @override
  String get skyPointerSourceGeomagnetic => '加速度＋磁力計';

  @override
  String get skyPointerSourceAccelMag => '基礎磁力計';

  @override
  String get skyPointerSourceSimulated => '手動預覽';

  @override
  String get skyPointerWaitingSensor => '正在等待方向感測器資料…';

  @override
  String get skyPointerUnsupportedTitle => '此裝置無方向感測器';

  @override
  String get skyPointerUnsupportedBody =>
      '電腦或部分裝置缺乏陀螺儀與電子羅盤，無法即時指天。可改用下方手動拉桿預覽方位箭頭。';

  @override
  String get skyPointerPreviewHeading => '手動方向預覽';

  @override
  String get skyPointerPreviewAzimuth => '方位角';

  @override
  String get skyPointerPreviewAltitude => '仰角';

  @override
  String skyPointerReticleSemantics(String deg) {
    return '指天準星，目標角距 $deg 度';
  }

  @override
  String get horizonScanOpen => '手機掃描';

  @override
  String get horizonScanTitle => '掃描地平線';

  @override
  String get horizonScanHint => '直握手機，將背面沿著樹梢、建築或山脊邊緣慢慢轉一圈，自動記錄各方位遮蔽高度。';

  @override
  String get horizonScanStart => '開始掃描';

  @override
  String get horizonScanPause => '暫停掃描';

  @override
  String get horizonScanResume => '繼續掃描';

  @override
  String get horizonScanRecordPoint => '記錄此方向';

  @override
  String get horizonScanReset => '重設';

  @override
  String get horizonScanApply => '套用';

  @override
  String horizonScanCoverage(int covered, int total, int percent) {
    return '已掃描 $covered / $total 區段 · $percent%';
  }

  @override
  String get horizonScanComplete => '已完成 360° 掃描。確認輪廓無誤後即可套用。';

  @override
  String horizonScanPartialNote(int percent) {
    return '尚有 $percent% 方位未掃描；30° 以內的小缺口會以相鄰高度補齊，其餘未掃描方位視為無遮蔽。';
  }

  @override
  String horizonScanPartialMergeNote(int percent) {
    return '尚有 $percent% 方位未重掃，套用時將保留原有遮蔽輪廓。';
  }

  @override
  String get horizonScanStatusIdle => '準備就緒';

  @override
  String get horizonScanStatusRecording => '掃描中，請緩慢轉身';

  @override
  String get horizonScanStatusPaused => '已暫停';

  @override
  String get horizonScanStatusUnreliable => '電子羅盤精度不足，已暫停寫入以免記錄偏差；請先畫 8 字校正。';

  @override
  String get horizonScanUnsupportedTitle => '即時掃描需要手機方向感測器';

  @override
  String get horizonScanUnsupportedBody =>
      '此裝置沒有陀螺儀與電子羅盤，無法直接舉機掃描。可使用下方手動拉桿記錄測試點，或回到編輯器直接繪製輪廓。';

  @override
  String horizonScanDialSemantics(int percent) {
    return '360 度地平線掃描羅盤，已完成 $percent%';
  }

  @override
  String get horizonScanPanoramaSemantics => '即時地平線掃描輪廓圖，方位角 0 到 360 度';

  @override
  String get horizonScanCurrentAim => '目前指向';

  @override
  String get horizonScanRecordedPeak => '已記錄最高';

  @override
  String get horizonScanNoDeclination => '尚未設定地點座標，方位以磁北記錄，可能偏差十幾度；建議先填經緯度再掃描。';

  @override
  String get eventsNavLabel => '天象';

  @override
  String get eventsPageTitle => '近期天象';

  @override
  String get eventsNoSiteTitle => '尚未設定觀測地點';

  @override
  String get eventsNoSiteBody => '先選擇或新增地點，才能計算當地的升落仰角、月掩星時刻與月食可見性。';

  @override
  String get eventsOpenLocations => '前往地點設定';

  @override
  String get eventsHorizon30 => '30 天';

  @override
  String get eventsHorizon90 => '90 天';

  @override
  String get eventsHorizon180 => '180 天';

  @override
  String get eventsFilterAll => '全部';

  @override
  String get eventsFilterMeteor => '流星雨';

  @override
  String get eventsFilterConjunction => '合相／合月';

  @override
  String get eventsFilterOpposition => '衝日';

  @override
  String get eventsFilterElongation => '大距';

  @override
  String get eventsFilterOccultation => '月掩星';

  @override
  String get eventsFilterEclipse => '月食';

  @override
  String get eventsLoading => '正在計算近期天象…';

  @override
  String get eventsLoadFailed => '計算天象時發生問題，請再試一次。';

  @override
  String get eventsRetry => '重試';

  @override
  String get eventsEmptyTitle => '這段期間沒有符合條件的天象';

  @override
  String get eventsEmptyBody => '可以放寬查詢範圍或切換其他分類。';

  @override
  String get eventsLocalTimeLabel => '當地時間';

  @override
  String get eventsUtcTimeLabel => 'UTC';

  @override
  String get eventsDetailRate => '預估可見率';

  @override
  String eventsDetailRateValue(String rate, int zhr) {
    return '約 $rate 顆/時（ZHR $zhr）';
  }

  @override
  String eventsDetailRateVariable(String rate, int zhr) {
    return '約 $rate 顆/時（ZHR ~$zhr，年際波動大）';
  }

  @override
  String get eventsDetailRadiantPeak => '輻射點最高仰角';

  @override
  String get eventsDetailMoonImpact => '月光干擾';

  @override
  String get eventsDetailParentBody => '母體';

  @override
  String get eventsDetailSeparation => '最小角距';

  @override
  String get eventsDetailNightSeparation => '當晚最暗時角距';

  @override
  String get eventsDetailSunElongation => '距日角';

  @override
  String get eventsDetailAltitudes => '最接近時仰角';

  @override
  String get eventsDetailObservable => '夜間可觀測';

  @override
  String get eventsDetailDistance => '距離';

  @override
  String get eventsDetailMagnitude => '星等';

  @override
  String get eventsDetailDiameter => '視直徑';

  @override
  String get eventsDetailElongationAngle => '大距角';

  @override
  String get eventsDetailIllumination => '受光比例';

  @override
  String get eventsDetailTwilightAlt => '晨昏仰角';

  @override
  String get eventsDetailPolarNoTwilight => '極晝／極夜無晨昏';

  @override
  String get eventsDetailOccultationTimes => '掩入／復出';

  @override
  String get eventsDetailDuration => '持續時間';

  @override
  String get eventsDetailGrazing => '掠掩';

  @override
  String get eventsDetailImmersionLimb => '掩入位置';

  @override
  String get eventsLimbDark => '暗緣';

  @override
  String get eventsLimbBright => '亮緣';

  @override
  String eventsDurationMinutes(int minutes) {
    return '$minutes 分鐘';
  }

  @override
  String eventsTitleOpposition(String body) {
    return '$body衝日';
  }

  @override
  String eventsTitleOccultation(String star) {
    return '月掩$star';
  }

  @override
  String get eventsDetailEclipseKind => '月食類型';

  @override
  String get eventsDetailEclipseVisibility => '當地可見性';

  @override
  String get eventsDetailVisible => '可見';

  @override
  String get eventsDetailNotVisible => '當地不可見';

  @override
  String get eventsDetailPeakAlt => '食甚仰角';

  @override
  String get eventsDetailYes => '是';

  @override
  String get eventsDetailNo => '否';

  @override
  String get eventsSunSafetyWarning =>
      '這個天象離太陽很近。黃昏時要等太陽完全落到地平線下，清晨要在日出之前，才用雙筒、尋星鏡或望遠鏡搜尋；太陽還在地平線上時，不要把任何光學器材對準這一帶天空。';

  @override
  String get eventsOpenSolarSafety => '閱讀太陽安全指南';

  @override
  String get eventsMoonMinimal => '輕微';

  @override
  String get eventsMoonModerate => '中等';

  @override
  String get eventsMoonSevere => '嚴重';

  @override
  String get eventsElongationEast => '東大距（傍晚）';

  @override
  String get eventsElongationWest => '西大距（清晨）';

  @override
  String get eventsEclipsePenumbral => '半影月食';

  @override
  String get eventsEclipsePartial => '月偏食';

  @override
  String get eventsEclipseTotal => '月全食';

  @override
  String get eventsShowerQua => '象限儀座流星雨';

  @override
  String get eventsShowerLyr => '天琴座流星雨';

  @override
  String get eventsShowerEta => '寶瓶座 η 流星雨';

  @override
  String get eventsShowerSda => '寶瓶座 δ 南流星雨';

  @override
  String get eventsShowerPer => '英仙座流星雨';

  @override
  String get eventsShowerDra => '天龍座流星雨';

  @override
  String get eventsShowerOri => '獵戶座流星雨';

  @override
  String get eventsShowerSta => '金牛座南流星雨';

  @override
  String get eventsShowerNta => '金牛座北流星雨';

  @override
  String get eventsShowerLeo => '獅子座流星雨';

  @override
  String get eventsShowerGem => '雙子座流星雨';

  @override
  String get eventsShowerUrs => '小熊座流星雨';

  @override
  String get eventsTonightHeading => '今晚天象';

  @override
  String get eventsTonightEmpty => '今晚沒有特殊天象紀錄。';

  @override
  String get eventsTonightViewAll => '查看近期天象';

  @override
  String eventsTonightMore(int count) {
    return '另有 $count 項天象';
  }

  @override
  String get eventsMarathonTitle => '梅西耶馬拉松';

  @override
  String get eventsMarathonPrimeBadge => '最佳窗口';

  @override
  String get eventsMarathonShoulderBadge => '接近窗口';

  @override
  String get eventsMarathonOffBadge => '非當季';

  @override
  String get eventsMarathonPrimeBody =>
      '3 月中旬至 4 月初是北半球挑戰一晚看遍 110 個梅西耶天體的最佳時機，挑選新月前後出發。';

  @override
  String get eventsMarathonShoulderBody => '接近梅西耶馬拉松窗口，可先熟悉西南低空與黎明前人馬座一帶的目標順序。';

  @override
  String eventsMarathonOffBody(String start, int days) {
    return '下次最佳窗口為 $start（約 $days 天後），現在適合先練習熟悉較暗的目標。';
  }

  @override
  String get eventsMarathonSouthernNote =>
      '你在南半球，經典馬拉松的北天目標（如 M81、M82、M103）會偏低或在地平線下，可改以南天深空為主。';

  @override
  String eventsMarathonProgress(int observed, int total) {
    return '日誌已記錄 $observed / $total';
  }

  @override
  String get eventsMarathonOpenAchievements => '查看成就進度';

  @override
  String eventsMarathonMoonGood(int pct) {
    return '月光條件理想（照度 $pct%）';
  }

  @override
  String eventsMarathonMoonFair(int pct) {
    return '月光影響中等（照度 $pct%）';
  }

  @override
  String eventsMarathonMoonBright(int pct) {
    return '月光較亮（照度 $pct%），建議另擇新月前後';
  }

  @override
  String get satellitesPageTitle => '人造衛星過境';

  @override
  String get satellitesEntryTitle => '人造衛星過境';

  @override
  String get satellitesEntrySubtitle => '以 CelesTrak 軌道根數本機推算國際太空站、天宮與亮衛星過境。';

  @override
  String get satellitesEntryAction => '查看過境預報';

  @override
  String get satellitesRefreshTooltip => '更新軌道資料';

  @override
  String satellitesSourceAttribution(int count) {
    return '軌道來源：CelesTrak · $count 顆衛星';
  }

  @override
  String satellitesUpdatedAt(String time) {
    return '更新於 $time';
  }

  @override
  String get satellitesBadgeCached => '本機快取';

  @override
  String get satellitesBadgeOfflineCache => '離線快取';

  @override
  String get satellitesBadgeRateLimited => '2 小時內已更新';

  @override
  String satellitesStaleWarning(String days) {
    return '軌道資料已超過 $days 天，過境時刻可能偏差數分鐘，連網後建議更新。';
  }

  @override
  String get satellitesHorizon3 => '3 天';

  @override
  String get satellitesHorizon7 => '7 天';

  @override
  String get satellitesFilterAll => '全部亮星';

  @override
  String get satellitesFilterStations => '太空站';

  @override
  String get satellitesFilterBright => '明亮 ≤ 2 等';

  @override
  String get satellitesVisibleOnlyToggle => '僅顯示可見過境';

  @override
  String get satellitesStationBadge => '太空站';

  @override
  String get satellitesEclipsedBadge => '未受日照';

  @override
  String get satellitesLoadingTle => '正在下載 CelesTrak 軌道資料...';

  @override
  String get satellitesComputing => '正在計算衛星過境...';

  @override
  String get satellitesOfflineEmptyTitle => '尚未下載軌道資料';

  @override
  String get satellitesOfflineEmptyBody => '連網一次下載 CelesTrak 軌道根數後，即可離線推算過境時刻。';

  @override
  String get satellitesRetry => '重新嘗試';

  @override
  String get satellitesEmpty => '此範圍內沒有符合條件的衛星過境，可改看 7 天或關閉「僅顯示可見過境」。';

  @override
  String get satellitesDetailRise => '升起';

  @override
  String get satellitesDetailMax => '最高點';

  @override
  String get satellitesDetailSet => '落下';

  @override
  String get satellitesDetailSunlit => '日照時段';

  @override
  String get satellitesDetailDuration => '持續時間';

  @override
  String satellitesDetailRange(int km) {
    return '$km 公里';
  }

  @override
  String get satellitesDetailTleAge => '軌道資料齡';

  @override
  String satellitesDetailTleAgeDays(String days) {
    return '$days 天';
  }

  @override
  String get satellitesTrackLegend => '實線：可見 · 虛線：地影中或被地平線遮蔽';

  @override
  String get satellitesTrackNorth => '北';

  @override
  String get satellitesTrackSouth => '南';

  @override
  String get satellitesTrackEast => '東';

  @override
  String get satellitesTrackWest => '西';

  @override
  String satellitesPassDurationMinSec(int min, int sec) {
    return '$min 分 $sec 秒';
  }

  @override
  String get targetTypeComet => '彗星';

  @override
  String get targetTypeAsteroid => '小行星';

  @override
  String get minorBodiesPageTitle => '彗星與小行星';

  @override
  String get minorBodiesEntryTitle => '彗星與小行星';

  @override
  String get minorBodiesEntrySubtitle =>
      '依小行星中心（MPC）軌道根數本機推算位置與預估亮度，可加入今晚觀測清單。';

  @override
  String get minorBodiesEntryAction => '查看彗星與小行星';

  @override
  String get minorBodiesRefreshTooltip => '更新 MPC 軌道資料';

  @override
  String minorBodiesSourceAttribution(int comets, int asteroids) {
    return '軌道來源：Minor Planet Center · $comets 顆彗星、$asteroids 顆小行星';
  }

  @override
  String minorBodiesUpdatedAt(String time) {
    return '更新於 $time';
  }

  @override
  String get minorBodiesBadgeCached => '本機快取';

  @override
  String get minorBodiesBadgeOfflineCache => '離線快取';

  @override
  String get minorBodiesBadgeRateLimited => '2 小時內已更新';

  @override
  String minorBodiesStaleWarning(int days) {
    return '軌道資料已超過 $days 天，彗星位置與預估亮度可能偏差，連網後建議更新。';
  }

  @override
  String get minorBodiesFilterAll => '全部';

  @override
  String get minorBodiesFilterComets => '彗星';

  @override
  String get minorBodiesFilterAsteroids => '小行星';

  @override
  String minorBodiesFilterPinned(int count) {
    return '已加入清單 ($count)';
  }

  @override
  String minorBodiesMagLimit(int mag) {
    return '≤ $mag 等';
  }

  @override
  String get minorBodiesAboveHorizonToggle => '僅顯示今晚地平線以上';

  @override
  String get minorBodiesLoadingElements => '正在下載 MPC 軌道資料...';

  @override
  String get minorBodiesComputing => '正在推算今晚位置與亮度...';

  @override
  String get minorBodiesOfflineEmptyTitle => '尚未下載軌道資料';

  @override
  String get minorBodiesOfflineEmptyBody =>
      '連網一次下載小行星中心（MPC）的彗星與亮小行星軌道根數後，即可離線推算位置與亮度。';

  @override
  String get minorBodiesRetry => '重新嘗試';

  @override
  String get minorBodiesEmpty => '今晚沒有符合篩選條件的彗星或小行星，可放寬星等上限或關閉「僅顯示今晚地平線以上」。';

  @override
  String get minorBodiesAddToList => '加入清單';

  @override
  String get minorBodiesInList => '已在清單';

  @override
  String get minorBodiesBelowHorizonBadge => '地平線以下';

  @override
  String minorBodiesNearSunWarning(int deg) {
    return '距太陽僅 $deg°，切勿在無合格太陽濾鏡下以望遠鏡或雙筒在太陽附近搜尋。';
  }

  @override
  String minorBodiesPeakSummary(int alt, String dir, String time) {
    return '最高 $alt° $dir · $time';
  }

  @override
  String minorBodiesVisibleHours(String hours) {
    return '高於 10° 約 $hours 小時';
  }

  @override
  String get minorBodiesDetailRaDec => 'J2000 赤經／赤緯';

  @override
  String get minorBodiesDetailHelio => '日心距 (r)';

  @override
  String get minorBodiesDetailGeo => '地心距 (Δ)';

  @override
  String get minorBodiesDetailElongation => '距角';

  @override
  String get minorBodiesDetailPhase => '相位角';

  @override
  String get minorBodiesDetailEccentricity => '離心率 (e)';

  @override
  String minorBodiesDetailAu(String au) {
    return '$au AU';
  }

  @override
  String minorBodiesDetailDeg(String deg) {
    return '$deg°';
  }

  @override
  String get bestNightsTitle => '最佳夜晚';

  @override
  String get bestNightsOpenAction => '最佳夜晚日曆';

  @override
  String get bestNightsRange7 => '7 晚';

  @override
  String get bestNightsRange14 => '14 晚';

  @override
  String get bestNightsTopPick => '近期最佳夜晚';

  @override
  String get bestNightsWeightsNote =>
      '綜合評分結合天氣與月相暗夜；越遠的日子預報越不準，天氣比重從 65% 逐步降到 35%。尚未涵蓋預報的日期僅依月相評分。';

  @override
  String get bestNightsMoonOnlyNote => '目前沒有天氣預報，僅依月相與暗夜時段評分。';

  @override
  String get bestNightsMoonOnlyBadge => '僅月相';

  @override
  String get bestNightsRatingExcellent => '極佳';

  @override
  String get bestNightsRatingGood => '良好';

  @override
  String get bestNightsRatingFair => '普通';

  @override
  String get bestNightsRatingPoor => '偏弱';

  @override
  String get bestNightsRatingPolarDay => '永晝';

  @override
  String get bestNightsScoreLabel => '綜合評分';

  @override
  String get bestNightsMoonScoreLabel => '月相暗夜';

  @override
  String get bestNightsWeatherScoreLabel => '天氣條件';

  @override
  String get bestNightsMoonUpLabel => '暗夜月出比例';

  @override
  String get bestNightsMoonIllumLabel => '月面照度';

  @override
  String get bestNightsDarkWindowLabel => '暗夜時段';

  @override
  String bestNightsClearHoursValue(String hours) {
    return '晴朗約 $hours 小時';
  }

  @override
  String bestNightsCloudValue(int pct) {
    return '雲量 $pct%';
  }

  @override
  String get bestNightsOpenTonight => '查看這一晚的清單';

  @override
  String get bestNightsAllPolarDay => '此期間內目前地點沒有可用的暗夜時段。';

  @override
  String get bestNightsWeekdayMon => '一';

  @override
  String get bestNightsWeekdayTue => '二';

  @override
  String get bestNightsWeekdayWed => '三';

  @override
  String get bestNightsWeekdayThu => '四';

  @override
  String get bestNightsWeekdayFri => '五';

  @override
  String get bestNightsWeekdaySat => '六';

  @override
  String get bestNightsWeekdaySun => '日';

  @override
  String get bestNightsWeatherWeightLabel => '天氣比重';

  @override
  String bestNightsCellSemantics(String date, int score, String rating) {
    return '$date，綜合評分 $score，$rating';
  }

  @override
  String get fovSimOpenButton => '視野模擬';

  @override
  String get fovSimTitle => '視野模擬';

  @override
  String get fovSimModeCamera => '相機';

  @override
  String get fovSimModeEyepiece => '目鏡';

  @override
  String get fovSimNoOpticsHint =>
      '目前設備尚未填寫焦距或口徑，缺少的部分暫以焦距 400 mm、口徑 80 mm 代入。';

  @override
  String get fovSimNoCameraHint => '目前設備尚未設定相機感光元件，暫以全片幅（36×24 mm、5.9 µm）參考。';

  @override
  String get fovSimEyepieceLabel => '目鏡焦距';

  @override
  String get fovSimAfovLabel => '視場角 (AFOV)';

  @override
  String get fovSimRotationLabel => '旋轉角度';

  @override
  String get fovSimRotateReset => '0°';

  @override
  String get fovSimRotate90 => '+90°';

  @override
  String get fovSimDragHint => '在圖面上左右拖曳或拉動滑桿，可旋轉構圖框。';

  @override
  String get fovSimFovSizeLabel => '視野範圍';

  @override
  String get fovSimMagnificationLabel => '倍率';

  @override
  String get fovSimImageScaleLabel => '取樣率';

  @override
  String get fovSimSamplingLabel => '取樣評估';

  @override
  String get fovSimSamplingOptimal => '適中';

  @override
  String get fovSimSamplingOversampled => '過採樣';

  @override
  String get fovSimSamplingUndersampled => '欠採樣';

  @override
  String get fovSimFitsLabel => '目標構圖';

  @override
  String get fovSimFitsYes => '可完整容納';

  @override
  String get fovSimFitsTight => '超出視野框';

  @override
  String get fovSimStarCountLabel => '目錄星數';

  @override
  String get fovSimLoadError => '無法載入星表資料，僅顯示構圖框與參考刻度。';

  @override
  String fovSimCanvasSemantics(String target, String deg, int stars) {
    return '以 $target 為中心的視野模擬圖，旋轉 $deg 度，顯示 $stars 顆星點';
  }

  @override
  String get fovSimNorth => '北';

  @override
  String get fovSimEast => '東';

  @override
  String get starHopOpenButton => '尋星路線';

  @override
  String get starHopTitle => '尋星路線';

  @override
  String get starHopFinderLabel => '尋星鏡視野';

  @override
  String get starHopPresetEyepiece => '1.5° 低倍目鏡';

  @override
  String get starHopPresetFinder => '5° 尋星鏡';

  @override
  String get starHopPresetBinocular => '7° 雙筒';

  @override
  String get starHopShowCircles => '顯示視野圈';

  @override
  String get starHopAnchorLabel => '起點亮星';

  @override
  String get starHopStepsLabel => '跳星步數';

  @override
  String starHopStepsValue(int count, String total, String direct) {
    return '$count 步 · 共 $total°（直線 $direct°）';
  }

  @override
  String get starHopStepsHeading => '逐步跳星';

  @override
  String get starHopStepHint =>
      '點選任一步驟可在星圖上標示該段路線與視野圈。方向以天球座標為準：北是朝北極星的方向，東是星星升起的那一側。';

  @override
  String starHopLegDetail(
    String direction,
    String pa,
    String dist,
    String fields,
  ) {
    return '往天球$direction（位置角 $pa°）移動 $dist° · 約 $fields 個視野';
  }

  @override
  String starHopAnchorRelaxedNotice(String star, String mag) {
    return '目標附近沒有 3.5 等以上的亮星，已改以較暗的 $star（$mag 等）作為起點。';
  }

  @override
  String starHopAnchorRelaxedAltitudeNotice(String star, String mag) {
    return '附近較亮的星這個時間都太低，已改以較暗但夠高的 $star（$mag 等）作為起點。';
  }

  @override
  String starHopAnchorLowNotice(String star, String alt) {
    return '這個時間附近沒有夠高的亮星可當起點，$star 只有 $alt° 高，可能被地景擋住。';
  }

  @override
  String get starHopLoadError => '無法載入星表資料，請稍後再試。';

  @override
  String get starHopNoRoute => '這片天區缺少可用的目錄參考星，無法規劃跳星路線。';

  @override
  String get starHopLoading => '正在規劃尋星路線…';

  @override
  String starHopCanvasSemantics(
    String anchor,
    String target,
    int steps,
    String total,
  ) {
    return '從 $anchor 到 $target 的尋星路線圖，共 $steps 步，總計 $total 度';
  }

  @override
  String get starHopCardinalN => '北';

  @override
  String get starHopCardinalNE => '東北';

  @override
  String get starHopCardinalE => '東';

  @override
  String get starHopCardinalSE => '東南';

  @override
  String get starHopCardinalS => '南';

  @override
  String get starHopCardinalSW => '西南';

  @override
  String get starHopCardinalW => '西';

  @override
  String get starHopCardinalNW => '西北';

  @override
  String get milkyWayEntryTitle => '銀河指南';

  @override
  String get milkyWayEntrySubtitle => '銀河核心升落、中天、銀河拱橋最佳時段與年度季候';

  @override
  String get milkyWayPageTitle => '銀河指南';

  @override
  String get milkyWayLoading => '正在計算銀河核心與拱橋時段…';

  @override
  String get milkyWayPrevNight => '前一晚';

  @override
  String get milkyWayNextNight => '下一晚';

  @override
  String get milkyWayRatingExcellent => '極佳';

  @override
  String get milkyWayRatingGood => '良好';

  @override
  String get milkyWayRatingFair => '普通';

  @override
  String get milkyWayRatingPoor => '偏弱';

  @override
  String get milkyWayRatingNotVisible => '不可見';

  @override
  String get milkyWayPolarDayNotice => '這一天為極晝，太陽不會落下，無法觀測銀河。';

  @override
  String get milkyWayNeverRisesNotice => '這個緯度的銀河核心終年都在地平線以下。';

  @override
  String get milkyWayCoreHeading => '銀河核心（人馬座 A*）';

  @override
  String get milkyWayCoreRiseLabel => '核心升起';

  @override
  String get milkyWayCoreTransitLabel => '核心中天';

  @override
  String get milkyWayCoreSetLabel => '核心落下';

  @override
  String get milkyWayCoreWindowLabel => '暗夜可用時段';

  @override
  String get milkyWayCoreNoWindow => '暗夜時段內核心未高於可用仰角門檻';

  @override
  String milkyWayCoreDuration(int hours, int minutes) {
    return '$hours 小時 $minutes 分';
  }

  @override
  String get milkyWayMoonLabel => '午夜月相';

  @override
  String get milkyWayMoonDownAllWindow => '整段時段月亮都在地平線下';

  @override
  String milkyWayMoonUpDetail(int pct, int sep) {
    return '時段內 $pct% 無月光 · 最近距核心 $sep°';
  }

  @override
  String milkyWayBortleWarning(int bortle) {
    return '當地光害約為 Bortle $bortle，銀河核心對比會明顯下降，建議往較暗空處移動。';
  }

  @override
  String get milkyWayChartHeading => '核心高度曲線';

  @override
  String get milkyWayChartSemantics => '整晚銀河核心高度變化曲線';

  @override
  String get milkyWayChartLegendCore => '核心高度';

  @override
  String get milkyWayChartLegendThreshold => '10° 可用線';

  @override
  String get milkyWayArchHeading => '銀河拱橋全景';

  @override
  String get milkyWayArchBestWindow => '最佳時段';

  @override
  String get milkyWayArchPeakLabel => '最佳時刻';

  @override
  String get milkyWayArchBandAltLabel => '銀河帶最高仰角';

  @override
  String get milkyWayArchCoreAltLabel => '核心高度與方位';

  @override
  String get milkyWayArchDirectionRising => '東昇拱橋（偏東）';

  @override
  String get milkyWayArchDirectionSetting => '西落拱橋（偏西）';

  @override
  String get milkyWayArchScoreLabel => '適合度';

  @override
  String get milkyWayArchNone => '今晚沒有適合的銀河拱橋時段，可能太高直切天頂、太低、受月光影響或被地平線遮蔽。';

  @override
  String get milkyWaySeasonHeading => '12 個月季候總覽';

  @override
  String get milkyWaySeasonHint => '每個月以接近新月的那一晚試算，點選列可直接跳到該晚。';

  @override
  String milkyWayMonthCoreHours(String hours) {
    return '$hours 時';
  }

  @override
  String milkyWayAzFormat(String az, String dir) {
    return '$az°（$dir）';
  }

  @override
  String milkyWayAltFormat(String alt) {
    return '$alt°';
  }

  @override
  String get accountTitle => '帳號';

  @override
  String get accountSettingsEntryDesc => '選用的帳號登入設定。不登入也能離線使用全部核心功能。';

  @override
  String accountSettingsEntrySignedIn(String email) {
    return '已登入：$email';
  }

  @override
  String get accountSettingsEntryOffline => '離線模式（尚未設定 Firebase）';

  @override
  String get accountStatusHeading => '帳號狀態';

  @override
  String get accountStatusOfflineTitle => '離線模式';

  @override
  String get accountStatusOfflineBody =>
      '帳號與同步是選用功能，需要你自己的免費 Firebase 專案。不設定也沒關係，夜空清單、太陽觀測、光譜、觀測日誌與匯出功能都可以離線使用。';

  @override
  String get accountStatusInvalidConfigTitle => '無法讀取 Firebase 設定';

  @override
  String get accountStatusInvalidConfigBody =>
      'Firebase 設定內容有誤，帳號功能暫時停用；其他功能照常離線使用。';

  @override
  String get accountStatusSignedOut => '尚未登入。登入為選用功能，可繼續離線使用。';

  @override
  String get accountStatusSignedIn => '已登入';

  @override
  String get accountOfflineRefreshPending => '離線中，連上網路後會自動更新登入狀態。';

  @override
  String get accountSessionOnlyNotice => '本次啟動無法寫入本機設定，關閉程式後登入狀態將不會保留。';

  @override
  String get accountModeSignIn => '登入';

  @override
  String get accountModeSignUp => '建立帳號';

  @override
  String get accountEmailLabel => '電子郵件';

  @override
  String get accountEmailHint => 'observer@example.com';

  @override
  String get accountPasswordLabel => '密碼';

  @override
  String get accountPasswordHint => '至少 6 個字元';

  @override
  String get accountDisplayNameLabel => '顯示名稱（選填）';

  @override
  String get accountDisplayNameHint => '顯示於個人帳號資訊';

  @override
  String get accountShowPasswordTooltip => '顯示密碼';

  @override
  String get accountHidePasswordTooltip => '隱藏密碼';

  @override
  String get accountSignInButton => '登入';

  @override
  String get accountSignUpButton => '建立帳號';

  @override
  String get accountForgotPasswordButton => '重設密碼';

  @override
  String get accountGoogleSignInButton => '使用 Google 登入';

  @override
  String get accountGoogleHint => '將開啟系統瀏覽器完成安全驗證。';

  @override
  String get accountGoogleWaiting => '已在瀏覽器開啟登入頁，完成後回到這裡。';

  @override
  String get accountGoogleCancelButton => '取消';

  @override
  String get accountProfileHeading => '帳號資訊';

  @override
  String get accountProfileEmailLabel => '電子郵件';

  @override
  String get accountProfileNameLabel => '顯示名稱';

  @override
  String get accountProfileProviderLabel => '登入方式';

  @override
  String get accountProviderPassword => '電子郵件與密碼';

  @override
  String get accountProviderGoogle => 'Google';

  @override
  String get accountSignOutButton => '登出';

  @override
  String get accountSignOutDialogTitle => '確定登出？';

  @override
  String get accountSignOutDialogBody =>
      '本機安全儲存區中的登入權杖將被清除；你已儲存的觀測地點、設備與觀測日誌會完整保留在這台裝置上。';

  @override
  String get accountSignOutConfirm => '登出';

  @override
  String get accountResetDialogTitle => '重設密碼';

  @override
  String get accountResetDialogBody => '輸入你的帳號電子郵件，系統將寄出密碼重設連結。';

  @override
  String get accountResetSendButton => '寄送重設信';

  @override
  String get accountSecurityNoteHeading => '憑證保存方式';

  @override
  String get accountSecurityNoteBody =>
      '本機不會儲存你的密碼。登入權杖只存放在作業系統安全儲存區（Windows 認證管理員或 Android Keystore），登出時會一併清除。登入與重設密碼會把電子郵件（與密碼）透過 HTTPS 送到 Google Firebase 驗證服務；Star Note 本身不保存密碼。';

  @override
  String get accountFeedbackSignedIn => '已完成登入。';

  @override
  String get accountFeedbackSignedUp => '帳號已建立並登入。';

  @override
  String get accountFeedbackSignedOut => '已登出，本機資料仍保留於裝置上。';

  @override
  String accountFeedbackResetSent(String email) {
    return '已寄出密碼重設信至 $email。';
  }

  @override
  String get accountErrorNotConfigured => '尚未設定 Firebase，無法使用帳號功能。';

  @override
  String get accountErrorInvalidEmail => '請輸入有效的電子郵件地址。';

  @override
  String get accountErrorWeakPassword => '密碼至少需要 6 個字元。';

  @override
  String get accountErrorEmailInUse => '這個電子郵件已註冊過帳號。';

  @override
  String get accountErrorInvalidCredentials => '電子郵件或密碼不正確。';

  @override
  String get accountErrorUserDisabled => '此帳號目前已被停用。';

  @override
  String get accountErrorTooManyRequests => '嘗試次數過多，請稍候再試。';

  @override
  String get accountErrorSessionExpired => '登入工作階段已失效，請重新登入。';

  @override
  String get accountErrorNetwork => '無法連線或逾時，請檢查網路後再試。';

  @override
  String get accountErrorCancelled => '已取消登入。';

  @override
  String get accountErrorOAuthNotConfigured => '尚未設定 Google 登入。';

  @override
  String get accountErrorOAuthFailed => '無法完成 Google 登入驗證，請再試一次。';

  @override
  String get accountErrorStorage => '無法存取此裝置的系統安全儲存區。';

  @override
  String get accountErrorService => '驗證服務回傳異常，請稍後再試。';

  @override
  String get accountOAuthPageReceived => '已收到登入結果，你可以關閉此分頁並返回 Star Note。';

  @override
  String get accountOAuthPageCancelled => '已取消登入，你可以關閉此分頁並返回 Star Note。';

  @override
  String get accountOAuthPageFailed => '無法完成登入，你可以關閉此分頁並返回 Star Note。';

  @override
  String get accountOAuthPageVerificationFailed => '登入驗證失敗，請回到 Star Note 重新嘗試。';

  @override
  String get accountOAuthPageAlreadyCompleted => '登入已完成，你可以關閉此分頁。';

  @override
  String get accountSyncHeading => '雲端同步';

  @override
  String get accountSyncStatusLabel => '同步狀態';

  @override
  String get accountSyncStatusSynced => '已同步';

  @override
  String get accountSyncStatusSyncing => '同步中…';

  @override
  String get accountSyncStatusPending => '有變更等待同步';

  @override
  String get accountSyncStatusOfflineQueued => '離線中 · 變更已暫存於本機佇列';

  @override
  String get accountSyncStatusBackoff => '暫時延後 · 請稍候再試';

  @override
  String get accountSyncStatusNeedsMergeConfirmation => '同步前需要確認資料歸屬';

  @override
  String get accountSyncStatusUnauthorized => '登入狀態已失效 · 請重新登入以繼續同步';

  @override
  String get accountSyncStatusError => '無法完成同步';

  @override
  String get accountSyncStatusLocalOnly => '本次啟動僅使用本機儲存，無法同步';

  @override
  String get accountSyncSignedOutNotice =>
      '未登入時不會進行雲端同步。你儲存的觀測地點、設備與觀測日誌皆完整保留在這台裝置上。';

  @override
  String get accountSyncLastSyncedLabel => '上次同步';

  @override
  String get accountSyncLastSyncedNever => '尚未同步';

  @override
  String get accountSyncPendingLabel => '待同步筆數';

  @override
  String get accountSyncPendingNone => '無';

  @override
  String accountSyncPendingCount(int count) {
    return '$count 筆待同步';
  }

  @override
  String get accountSyncAutoHint => '登入期間會自動同步：App 啟動、回到 App，以及資料變更約 30 秒後。';

  @override
  String get accountSyncOfflineQueueHint => '變更已安全寫入本機資料庫，待連上網路並同步後即會上傳。';

  @override
  String accountSyncRetryHint(String time) {
    return '約 $time 後會自動重試，也可以手動按立即同步。';
  }

  @override
  String get accountSyncMergeWarning =>
      '這台裝置上有另一個帳號留下的地點、設備與日誌。同步後它們會上傳到目前登入的帳號。';

  @override
  String get accountSyncMergeConfirmButton => '合併並同步';

  @override
  String get accountSyncMergeCancelButton => '先不要';

  @override
  String accountSyncSummaryResult(int pulled, int pushed) {
    return '已拉取 $pulled 筆 · 已推送 $pushed 筆';
  }

  @override
  String get accountSyncSummaryUpToDate => '已完成檢查 · 與雲端一致';

  @override
  String get accountSyncNowButton => '立即同步';

  @override
  String get accountSyncNowBusyButton => '同步中…';

  @override
  String get accountSyncErrorOffline => '無法連線至同步伺服器，本機變更已安全排入離線佇列。';

  @override
  String get accountSyncErrorRateLimited => '已達伺服器請求速率上限，請稍候再試。';

  @override
  String get accountSyncErrorUnauthorized => '無法驗證登入工作階段，請重新登入以恢復同步。';

  @override
  String get accountSyncErrorServer => '同步服務暫時異常，請稍後再試。';

  @override
  String get accountSyncErrorInvalidData => '部分雲端資料格式無法辨識，本機資料未受影響。';

  @override
  String get accountSyncPrivacyLabel => '地點座標精度';

  @override
  String accountSyncPrivacyFuzzed(String precision) {
    return '上傳前模糊至 $precision';
  }

  @override
  String get accountSyncPrivacyExact => '上傳精確座標';

  @override
  String get accountSyncPrivacyManageButton => '隱私設定';

  @override
  String get accountSyncThumbnailsTitle => '同步日誌照片縮圖';

  @override
  String get accountSyncThumbnailsDesc =>
      '預設關閉。原始照片只留在這台裝置；開啟後會另外產生 64 KiB 以內、去除拍攝資訊（含 GPS）的縮圖上傳。';

  @override
  String get accountSyncQuotaHeading => '免費額度用量提醒';

  @override
  String get accountSyncQuotaBody =>
      'Firebase Spark 免費方案每日提供 50,000 次讀取、20,000 次寫入與 1 GiB 儲存空間。一般個人觀測清單與日誌只會用掉極小比例；開啟照片縮圖會增加讀取與空間用量。若達每日上限，同步會暫停直到額度重置，本機資料不受影響。';

  @override
  String get firebaseSettingsEntryAction => 'Firebase 設定';

  @override
  String get firebaseSettingsTitle => 'Firebase 設定';

  @override
  String get firebaseSettingsIntro =>
      '登入與同步使用你自己的 Firebase 專案。個人使用免費方案就夠，不需要信用卡。';

  @override
  String get firebaseSettingsStatusNotSet => '尚未儲存專案。';

  @override
  String firebaseSettingsStatusSaved(String projectId) {
    return '已儲存的專案：$projectId';
  }

  @override
  String get firebaseSettingsProjectIdLabel => '專案 ID';

  @override
  String get firebaseSettingsWebApiKeyLabel => '網路 API 金鑰';

  @override
  String get firebaseSettingsGoogleOptional =>
      '選填：只有要用 Google 登入時才需要。留空就用電子郵件登入。';

  @override
  String get firebaseSettingsClientIdLabel => 'Google 用戶端 ID';

  @override
  String get firebaseSettingsClientSecretLabel => 'Google 用戶端密鑰';

  @override
  String get firebaseSettingsSaveAction => '儲存設定';

  @override
  String get firebaseSettingsDeleteAction => '刪除設定';

  @override
  String get firebaseSettingsDeleteDialogTitle => '刪除 Firebase 設定？';

  @override
  String get firebaseSettingsDeleteDialogBody =>
      '會登出帳號並停止同步。這台裝置與你 Firebase 專案裡的觀測資料都會保留。';

  @override
  String get firebaseSettingsFeedbackSaved => '已儲存。重新開啟 Star Note 後就能登入。';

  @override
  String get firebaseSettingsFeedbackDeleted => '已刪除。重新開啟 Star Note 後生效。';

  @override
  String get firebaseSettingsFeedbackInvalidProjectId =>
      '請檢查專案 ID：只能有小寫英文、數字與連字號，例如 star-note-12345。';

  @override
  String get firebaseSettingsFeedbackInvalidWebApiKey =>
      '請填入網路 API 金鑰，中間不能有空白。';

  @override
  String get firebaseSettingsFeedbackInvalidGoogleClient =>
      'Google 用戶端 ID 與密鑰中間不能有空白。';

  @override
  String get firebaseSettingsFeedbackStorageError =>
      '系統安全儲存區拒絕這次變更。設定沒有寫進任何一般檔案。';

  @override
  String get firebaseSettingsFeedbackRulesCopied => '已複製安全規則。';

  @override
  String firebaseSettingsFeedbackLinkFailed(String url) {
    return '無法開啟瀏覽器，請自行前往 $url';
  }

  @override
  String get firebaseSettingsStepsHeading => '建立專案的步驟';

  @override
  String get firebaseSettingsStepsBody =>
      '1. 開啟 Firebase 主控台並建立專案，不需要 Google Analytics。\n2. 在 Authentication 啟用「電子郵件/密碼」。\n3. 以正式版模式建立 Firestore 資料庫，把安全規則貼到「規則」分頁並發布。\n4. 在專案設定找到專案 ID 與網路 API 金鑰，填到上面的欄位。';

  @override
  String get firebaseSettingsOpenConsoleAction => '開啟 Firebase 主控台';

  @override
  String get firebaseSettingsCopyRulesAction => '複製安全規則';

  @override
  String get firebaseSettingsStorageNote => '這些設定只存在這台裝置的系統安全儲存區，每台裝置都要各填一次。';

  @override
  String get tonightCategoryDoubleStar => '雙星';

  @override
  String get tonightCategoryVariableStar => '變星';

  @override
  String get targetTypeDoubleStar => '雙星';

  @override
  String get targetTypeVariableStar => '變星';

  @override
  String get targetTypeVariableEstimated => '變星（亮度為估計）';

  @override
  String get targetTypeDoubleEstimated => '雙星（亮度為估計）';

  @override
  String targetCardSeparation(String value) {
    return '角距 $value″';
  }

  @override
  String get targetExpectDouble => '兩顆星緊鄰在一起，可以比比看亮度和顏色。';

  @override
  String get targetExpectDoubleUnsplit => '這套器材在一般視寧度下分不開，只會看到一顆星。';

  @override
  String get targetExpectVariable => '和附近亮度已知的星比一比，隔幾晚再看一次。';

  @override
  String variableEstimateValue(String magnitude) {
    return '約 $magnitude（估計）';
  }

  @override
  String variableRangeValue(String brightest, String faintest) {
    return '$brightest 到 $faintest 等';
  }

  @override
  String get targetDetailDoubleHeading => '雙星資料';

  @override
  String get targetDetailVariableHeading => '變星資料';

  @override
  String get targetDetailSeparation => '角距';

  @override
  String get targetDetailPositionAngle => '位置角（北往東）';

  @override
  String get targetDetailPairMagnitudes => '兩星亮度';

  @override
  String get targetDetailMeasured => '量測年份';

  @override
  String get targetDetailOtherPairs => '其他成分';

  @override
  String get targetDetailSplit => '用這套器材';

  @override
  String get targetDetailSplitYes => '可以分開';

  @override
  String get targetDetailSplitNo => '太近，分不開';

  @override
  String get targetDetailSplitFaint => '角距夠寬，但今晚看不到伴星';

  @override
  String get targetDetailVariableType => '光變類型（VSX）';

  @override
  String get targetDetailPeriod => '週期';

  @override
  String targetDetailPeriodDays(String days) {
    return '$days 天';
  }

  @override
  String get targetDetailRange => '光變範圍';

  @override
  String get targetDetailTonight => '今晚亮度';

  @override
  String get variableNoEstimate => '依星表資料無法估計';

  @override
  String get variableEstimateCaveat => '依星表週期推算，實際亮度和食甚時間可能差很多，請不要當作預報。';

  @override
  String get doubleStarSource =>
      '資料：Washington Double Star Catalog（美國海軍天文台），經 CDS VizieR。';

  @override
  String get variableStarSource =>
      '資料：AAVSO International Variable Star Index (VSX)，經 CDS VizieR。';

  @override
  String get privacySettingsEntryDescLocal => '分享時的地點隱私、白話隱私說明與已匯入清單。';

  @override
  String get privacyNoticeSitesBodyLocal => '分享清單預設不包含地點名稱與座標，除非你自己選擇加入。';

  @override
  String get privacyNoticePhotosBodyLocal => '附加的照片與草圖會複製到 App 私有資料夾，不會上傳。';

  @override
  String get privacyNoticeKeysTitleLocal => 'API 金鑰';

  @override
  String get privacyNoticeKeysBodyLocal =>
      '若你啟用 AI 觀測導覽，你的 Anthropic API 金鑰只存在系統安全儲存區（Windows 認證管理員、Android Keystore），不會寫進設定檔與紀錄檔，只在使用導覽或整理筆記時傳給 api.anthropic.com。';

  @override
  String get privacyNoticeNetworkBodyLocal =>
      'Star Note 不含分析追蹤、廣告或第三方統計 SDK。只有在使用對應功能時才會連線：Open-Meteo 天氣預報（可於設定關閉，座標會取整至 0.01°）、手動地名搜尋（Nominatim）、開啟地圖點選時的 OpenStreetMap 圖磚、太陽頁的 NOAA／SDO／GONG 資料、開啟衛星過境頁時的 CelesTrak 軌道資料、開啟彗星與小行星頁時的 Minor Planet Center 軌道資料、可選的版本檢查，以及你自行輸入金鑰後才會使用的 Claude AI 導覽（api.anthropic.com，送出你的提問與今晚觀測摘要，座標取整至 0.01°，不含地點名稱；請它整理日誌筆記時只送筆記全文、目標名稱與觀測條件，不含地點、座標、照片和草圖）。開啟系統通知後，提醒也會在 App 執行中（Android 含背景）自行檢查：依相同的天氣設定下載預報；若曾用過衛星過境頁，也會更新 CelesTrak 軌道資料。';

  @override
  String get mapSkyGlowToggle => '光害圖層';

  @override
  String get mapSkyGlowLegendTitle => 'Bortle 等級：數字越大，天空越亮';

  @override
  String get mapSkyGlowNoData => '無資料';

  @override
  String get mapSkyGlowCredit => '光害資料：Falchi 等人（2016），CC BY-NC 4.0';

  @override
  String get mapSkyGlowFailed => '無法讀取光害資料。';

  @override
  String get aboutTitle => '關於與授權';

  @override
  String aboutVersion(String version) {
    return '版本 $version';
  }

  @override
  String get aboutIntro => 'Star Note 完全免費，不作商業用途。以下是它用到的資料與程式。';

  @override
  String get aboutPackageLicences => '套件與字型的授權全文';

  @override
  String get aboutDataHeading => 'App 內附的資料';

  @override
  String get aboutOnlineHeading => '連線服務';

  @override
  String get aboutSoftwareHeading => '程式與字型';

  @override
  String aboutLicence(String licence) {
    return '授權：$licence';
  }

  @override
  String get aboutLicenceNotStated => '授權：沒有查到明確條款，在此註明出處；使用條件以提供者為準。';

  @override
  String aboutLinkFailed(String url) {
    return '無法開啟瀏覽器，請自行前往 $url';
  }

  @override
  String get creditOpenNgc => '深空天體目錄（梅西耶、NGC、IC）。經轉換格式、篩選並加上中文名稱，成果以相同授權釋出。';

  @override
  String get creditHyg => '亮星與光譜型。經轉換格式、篩選並加上中文名稱，以相同授權釋出。';

  @override
  String get creditStellarium => '部分恆星的中國星官名，取自中國星空文化並轉為繁體。';

  @override
  String get creditBsc => '更正 24 顆恆星的光譜型。';

  @override
  String get creditWds => '雙星資料，篩選自美國海軍天文台維護的目錄。僅供非商業使用。';

  @override
  String get creditVsx => '變星資料，篩選自 AAVSO 營運的資料庫。僅供非商業使用。';

  @override
  String get creditVizier => '雙星與變星資料經由 VizieR 目錄查詢服務取得。';

  @override
  String get creditSkyGlow => '光害格網，由 30 角秒縮減為 3 角分。僅限非商業使用。';

  @override
  String get creditTimeZoneBoundaries =>
      '由座標判斷時區。邊界資料衍生自 OpenStreetMap，© OpenStreetMap 貢獻者。';

  @override
  String get creditIana => '時區與夏令時間規則。';

  @override
  String get creditImo => '流星雨的參數。';

  @override
  String get creditHerschel => 'Herschel 400 進度所用的天體清單，取自維基百科表格與聯盟的紙本手冊。';

  @override
  String get creditOsm => '地圖選點的圖磚。© OpenStreetMap 貢獻者。';

  @override
  String get creditNominatim => '地名搜尋。地點資料 © OpenStreetMap 貢獻者。';

  @override
  String get creditOpenMeteo => '天氣預報。天氣資料來自 Open-Meteo.com。';

  @override
  String get creditNoaa => '太陽黑子活動區與 X 射線閃焰。';

  @override
  String get creditSdo => '太陽參考影像。';

  @override
  String get creditGong => '太陽 H-alpha 參考影像。';

  @override
  String get creditCelesTrak => '衛星過境所用的軌道根數。';

  @override
  String get creditMpc => '彗星與小行星的軌道根數。';

  @override
  String get creditClaude => '選用的 AI 導覽，使用你自己的金鑰。';

  @override
  String get creditAstronomyEngine => '太陽、月亮與行星的位置，升落時間。';

  @override
  String get creditSgp4 => '推算衛星位置的方法，在本 App 內重新實作。';

  @override
  String get creditFontFraunces => '英文標題字型。';

  @override
  String get creditFontPlex => '內文與數字字型。';

  @override
  String get creditFontNotoSerif => '中文標題字型。';

  @override
  String get jupiterMoonsHeading => '木星的衛星';

  @override
  String get jupiterTimeLabel => '顯示時間';

  @override
  String get jupiterDiagramLabel => '木星與四大衛星示意圖';

  @override
  String get jupiterOrientation => '北在上、東在左，是肉眼看天空的方向。望遠鏡裡可能上下顛倒或左右相反。';

  @override
  String get jupiterMoonIo => '木衛一';

  @override
  String get jupiterMoonEuropa => '木衛二';

  @override
  String get jupiterMoonGanymede => '木衛三';

  @override
  String get jupiterMoonCallisto => '木衛四';

  @override
  String jupiterMoonEast(String radii) {
    return '東 $radii';
  }

  @override
  String jupiterMoonWest(String radii) {
    return '西 $radii';
  }

  @override
  String get jupiterMoonTransit => '在木星盤面前方';

  @override
  String get jupiterMoonOcculted => '在木星後方，看不到';

  @override
  String get jupiterMoonEclipsed => '在木星影子裡，看不到';

  @override
  String get jupiterRadiiNote => '數字是離木星中心的距離，以木星半徑為單位。';

  @override
  String get redSpotHeading => '大紅斑經過盤面中央';

  @override
  String redSpotTransit(int altitude) {
    return '木星高度 $altitude°';
  }

  @override
  String get redSpotNone => '今晚日落到日出之間，木星在地平線上時大紅斑沒有經過中央。';

  @override
  String redSpotCaveat(int longitude, String date, String drift) {
    return '時間是估計值，可能差 10 分鐘以上，因為大紅斑會漂移。依 $date 量到的系統 II 經度 $longitude°、每 30 天漂移 $drift° 推算。前後約 50 分鐘內都看得到。';
  }

  @override
  String redSpotStale(String date) {
    return '不列出時間：這個版本使用的大紅斑經度是 $date 量的，離這一晚太久，推算不可靠。';
  }

  @override
  String get saturnRingsHeading => '土星環';

  @override
  String get saturnTiltLabel => '傾角';

  @override
  String get saturnFaceLabel => '看到的面';

  @override
  String get saturnFaceNorth => '北面';

  @override
  String get saturnFaceSouth => '南面';

  @override
  String get saturnEdgeOn => '幾乎是側面對著我們，土星環只剩一條細線，甚至看不到。';

  @override
  String get moonFeaturesHeading => '晨昏線附近的月面地標';

  @override
  String moonFeaturesTime(String time) {
    return '以 $time 計算，是今晚天黑後月亮最高的時候。';
  }

  @override
  String get moonFeaturesMoonDown => '今晚天黑時，月亮沒有升到 10° 以上。';

  @override
  String get moonFeaturesNone => '今晚清單裡的地標都不在晨昏線附近。';

  @override
  String moonFeatureSunrise(int altitude) {
    return '當地剛日出，太陽高度 $altitude°';
  }

  @override
  String moonFeatureSunset(int altitude) {
    return '當地快日落，太陽高度 $altitude°';
  }

  @override
  String moonFeaturePlace(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'n': '盤面北側',
      's': '盤面南側',
      'e': '盤面東側',
      'w': '盤面西側',
      'ne': '盤面東北',
      'nw': '盤面西北',
      'se': '盤面東南',
      'sw': '盤面西南',
      'other': '盤面中央',
    });
    return '$_temp0';
  }

  @override
  String get moonFeaturesOrientation =>
      '方向以肉眼看天空為準：北在上、東在左。望遠鏡裡可能上下顛倒或左右相反。太陽越低，影子越長，越好辨認。';

  @override
  String get moonFeaturesSource => '名稱與座標：IAU/USGS 行星地名辭典。';

  @override
  String get journalLogObservation => '記到觀測日誌';

  @override
  String get journalOpenLogged => '打開已記的日誌';

  @override
  String get journalSketchesHeading => '草圖';

  @override
  String get journalSketchesLocalNote => '草圖只存在這台裝置，不會上傳。';

  @override
  String get journalDrawSketch => '畫一張';

  @override
  String get journalAddSketchImage => '附加圖片檔';

  @override
  String get journalRemoveSketch => '移除草圖';

  @override
  String get journalSketchPickerTitle => '選一張草圖圖片';

  @override
  String get journalSketchTitle => '目鏡草圖';

  @override
  String get journalSketchPen => '畫筆';

  @override
  String get journalSketchEraser => '橡皮擦';

  @override
  String get journalSketchUndo => '復原';

  @override
  String get journalSketchDone => '收下草圖';

  @override
  String get journalSketchDiscardTitle => '丟掉這張草圖？';

  @override
  String get journalSketchDiscardBody => '這張圖還沒加到紀錄裡。';

  @override
  String journalSketchCount(int count) {
    return '$count 張草圖';
  }

  @override
  String get journalTidyAction => '用 AI 整理筆記';

  @override
  String get journalTidyNoKeyTitle => '先加入你的 Claude API 金鑰';

  @override
  String get journalTidyNoKeyBody =>
      '整理筆記用的是你自己的 Anthropic 帳號。到 console.anthropic.com 建立一把 API 金鑰，貼進 AI 設定頁即可。金鑰只存在這台裝置的安全儲存區，費用由你的帳號計費。';

  @override
  String get journalTidyOpenSettings => '打開 AI 設定';

  @override
  String get journalTidyDisclosureTitle => '會送出的內容';

  @override
  String get journalTidyDisclosureBody =>
      '下面這些會用你的 API 金鑰送給 Anthropic（api.anthropic.com）：筆記全文、目標名稱和觀測條件，並要求只整理、不添加內容。地點名稱、座標、設備、照片和草圖不會送出。筆記裡寫了什麼就照原樣送出。';

  @override
  String get journalTidySend => '送出';

  @override
  String get journalTidyTitle => '整理後的筆記';

  @override
  String get journalTidyWorking => '等 Claude 回覆中……';

  @override
  String get journalTidyOriginal => '原文';

  @override
  String get journalTidyResult => '整理後';

  @override
  String get journalTidyReview => '請對照原文。按下採用之前什麼都不會改，採用後紀錄還要儲存。';

  @override
  String get journalTidyAccept => '採用整理後的文字';

  @override
  String get journalTidyKeep => '保留原文';

  @override
  String get journalTidyRetry => '再試一次';

  @override
  String journalTidyNewNumbers(String numbers) {
    return '這些數字原文沒有：$numbers';
  }

  @override
  String get targetStoryHeading => '故事';

  @override
  String get targetPhotoLabel => '參考照片';

  @override
  String get targetPhotoDeepSkyCaveat => '這是相機長時間曝光拍的；眼睛在目鏡裡看到的少得多，多半沒有顏色。';

  @override
  String get targetPhotoSolarCaveat => '由太空探測器或望遠鏡上的相機拍攝；目鏡裡看到的小得多，細節也少很多。';

  @override
  String targetPhotoCredit(String author, String licence) {
    return '照片：$author · $licence（已縮小）';
  }

  @override
  String get photoCreditsTitle => '參考照片出處';

  @override
  String get photoCreditsIntro =>
      '每張照片的作者、授權與原始頁面。所有照片都經過縮小與重新壓縮。標示 CC BY-SA 的照片（含縮小後的版本）以相同方式分享：轉傳或改作時須標示作者，並使用同一授權。';

  @override
  String get creditTargetPhotos =>
      '月球、行星與深空天體的參考照片。各張作者與授權列在「參考照片出處」；CC BY-SA 照片以相同授權分享。';

  @override
  String get tonightPickDate => '選日期';

  @override
  String get tonightRangeButton => '觀測時段';

  @override
  String tonightRangeActive(String range) {
    return '觀測時段 $range';
  }

  @override
  String get tonightRangeClear => '改回整晚';

  @override
  String get rangeDialogHelp => '只在這段時間內評分和排行程，可以跨過午夜。';

  @override
  String get rangeDialogStart => '開始時間（時:分）';

  @override
  String get rangeDialogEnd => '結束時間（時:分）';

  @override
  String get rangeDialogInvalid => '請輸入像 20:00 的時間。結束要比開始晚至少 30 分鐘，而且不能跨過中午。';

  @override
  String get rangeDialogApply => '套用';

  @override
  String get rangeStatusDaylight =>
      '這段時間太陽一直在地平線上，所以不列夜空目標。請改選晚一點的時間；白天觀測請用「太陽」頁。';

  @override
  String get rangeStatusTwilight => '這段時間天還沒全黑，只適合看比較亮的目標。';

  @override
  String get rangeStatusSkipped => '那一晚時鐘調整，沒有這段時間，以下顯示整晚。';

  @override
  String get tonightListLimit => '清單長度';

  @override
  String get tonightListLimitAll => '全部';

  @override
  String tonightTargetCountLimited(int shown, int total) {
    return '顯示 $shown／共 $total 個目標';
  }

  @override
  String get tonightSkyManual => '手動設定';

  @override
  String get siteSkyTitle => '光害';

  @override
  String get siteSkyHelp => '自動會用光害地圖。如果你更清楚這裡的天空，可以自己設定。';

  @override
  String get siteSkyAuto => '使用自動值';

  @override
  String get siteSkyBortle => '波特爾等級';

  @override
  String get siteSkySqm => '亮度讀值';

  @override
  String get siteSkySqmField => 'mag/arcsec²（數字越大越暗）';

  @override
  String get siteSkySqmError => '請輸入 10 到 23 之間的數字，例如 21.3。';

  @override
  String nlpTargetNoSite(String target) {
    return '先設定觀測地點，才能打開 $target。';
  }

  @override
  String nlpTargetNotListed(String target) {
    return '清單裡沒有 $target。Star Note 收錄 12 等以內的深空天體、亮星、行星、雙星與變星。';
  }

  @override
  String nlpTargetBelowHorizon(String target) {
    return '清單裡沒有 $target：在這個地點、這段觀測時間它都在地平線下。';
  }

  @override
  String get wizardSkip => '略過';

  @override
  String get scoreWeightPreference => '偏好的天體類型';

  @override
  String get scoreWeightPreferenceHelp => '看得到的前提下，讓勾選的類型排前面一點。0 是不使用。';

  @override
  String get siteDiscardBody => '這次填的地點資料還沒儲存。';

  @override
  String get exposureHeading => '曝光起始值';

  @override
  String get exposureSingle => '單張曝光';

  @override
  String get exposureFrames => '張數';

  @override
  String get exposureTotal => '總時間';

  @override
  String get exposureUntracked => '不追蹤最長曝光';

  @override
  String exposureSeconds(String seconds) {
    return '$seconds 秒';
  }

  @override
  String exposureCount(int count) {
    return '$count 張';
  }

  @override
  String exposureMinutes(int minutes) {
    return '約 $minutes 分鐘';
  }

  @override
  String exposureBasis(String equipment, int bortle, String tracking) {
    return '依 $equipment・波特爾 $bortle 級・$tracking';
  }

  @override
  String get exposureTrackingNone => '無追蹤';

  @override
  String get exposureTrackingEq => '赤道儀追蹤（未導星）';

  @override
  String get exposureTrackingGuided => '赤道儀追蹤＋自動導星';

  @override
  String get exposureLimitTrails => '再長，星星就會拖成線。';

  @override
  String get exposureLimitDrift => '沒有導星時，再長追蹤誤差可能會顯現。';

  @override
  String get exposureLimitSky => '再長主要只會讓天空背景變亮。';

  @override
  String get exposureLimitFilter => '窄頻濾鏡壓暗了天空，所以單張可以拉長。';

  @override
  String get exposureSmartNote =>
      '望遠鏡如果會自動追蹤（例如智慧望遠鏡），請照它內建的曝光設定；有赤道儀的話，到「設備」勾選。';

  @override
  String get exposureStartingNote => '這些只是起始值，不是標準答案。先試拍一張，看星點和直方圖再調整。';

  @override
  String get exposureAddCamera => '要看曝光建議，請到「設備」加入望遠鏡或鏡頭，填上焦距和相機。';

  @override
  String get exposureVideoNote => '行星和月亮是用很短的影格錄影來拍，不用長曝光。做法請看下面的教學。';

  @override
  String get exposureStarNote => '亮星很容易過曝。從遠低於上限的秒數開始，縮短到星點不是一片死白為止。';

  @override
  String get exposureMilkyWayHeading => '廣角銀河曝光起始值';

  @override
  String exposureMilkyWayExample(String focal, String ratio) {
    return '$focal mm f/$ratio（示範鏡頭）';
  }

  @override
  String get targetDetailApparentDiameter => '視直徑';

  @override
  String get targetDetailPhaseLit => '相位（受光）';

  @override
  String get targetDetailMoonSeparation => '與月亮角距';

  @override
  String get targetDetailColour => '顏色';

  @override
  String get targetDetailColourIndex => '色指數 B−V';

  @override
  String get targetDetailColourContrast => '顏色對比';

  @override
  String get starColourBlue => '藍色';

  @override
  String get starColourBlueWhite => '藍白色';

  @override
  String get starColourWhite => '白色';

  @override
  String get starColourYellowWhite => '黃白色';

  @override
  String get starColourYellow => '黃色';

  @override
  String get starColourOrange => '橙色';

  @override
  String get starColourRed => '橙紅色';

  @override
  String starColourPair(String primary, String companion) {
    return '$primary配$companion';
  }

  @override
  String starColourPrimaryOnly(String colour) {
    return '主星$colour；星表沒有伴星顏色';
  }

  @override
  String get glossaryExplainHint => '查看名詞解釋';

  @override
  String get eventsDetailPartial => '只遮住一部分';

  @override
  String get eventsDetailDisappears => '掩入';

  @override
  String get eventsDetailReappears => '復出';

  @override
  String get eventsDetailPlanetAltitude => '行星仰角（開始／結束）';

  @override
  String get eventsDaytimeOccultationWarning =>
      '這次掩星有一部分發生在白天。不要把雙筒或望遠鏡指向太陽附近；要找行星時，先站到建築物的陰影裡、讓太陽完全被擋住，沒有把握就不要看。';

  @override
  String get marathonOrderTitle => '觀測順序';

  @override
  String get marathonOrderPreviousDay => '前一晚';

  @override
  String get marathonOrderNextDay => '後一晚';

  @override
  String marathonOrderUseWindow(String date) {
    return '改排馬拉松季節（$date）';
  }

  @override
  String marathonOrderDark(String start, String end) {
    return '天黑時段 $start 到 $end';
  }

  @override
  String get marathonOrderNoDark => '這一晚天空不會真正變黑。';

  @override
  String marathonOrderCounts(int visible, int total, int logged) {
    return '$total 個中可看到 $visible 個 · 這一晚已記錄 $logged 個';
  }

  @override
  String get marathonOrderHow =>
      '最先看不到的排最前面。時間是建議值，以高出地平線 5° 以上估算；打勾來自觀測日誌中這一晚的紀錄。';

  @override
  String marathonOrderWindow(String start, String end) {
    return '$start–$end';
  }

  @override
  String get marathonOrderTwilight => '只能在微亮天色中找，很難';

  @override
  String get marathonOrderShort => '時間很短';

  @override
  String get marathonOrderLatitude => '這個緯度看不到';

  @override
  String get marathonOrderNotTonight => '這一晚天黑時看不到';

  @override
  String get marathonOrderSeenBefore => '以前看過';

  @override
  String get marathonOrderLogged => '這一晚已記錄';

  @override
  String get marathonOrderHidden => '這一晚看不到';

  @override
  String get remindersClearTomorrowTitle => '明晚天晴又沒什麼月光';

  @override
  String remindersClearTomorrowSummary(
    String cloud,
    String moon,
    String hours,
  ) {
    return '預報：雲量 $cloud% · 月面照度 $moon% · 約 $hours 小時可看。這是一天以後的預報，雲常常跟預報不一樣，明天出門前再看一次。';
  }

  @override
  String get displayKeepAwakeTitle => '紅光模式時螢幕不熄滅';

  @override
  String get displayKeepAwakeNote =>
      '紅光模式開著、而且 Star Note 在畫面上時，手機螢幕不會自己關掉。這樣比較耗電，不看的時候請按電源鍵鎖定，或離開紅光模式。';

  @override
  String get journalStreakMilestoneReached => '已達成';

  @override
  String get keyboardHelpHeading => '鍵盤操作';

  @override
  String get keyboardHelpMoveKeys => 'Tab、Shift+Tab';

  @override
  String get keyboardHelpMove => '移到下一個或上一個按鈕';

  @override
  String get keyboardHelpActivateKeys => 'Enter、空白鍵';

  @override
  String get keyboardHelpActivate => '按下外框標示的按鈕';

  @override
  String get keyboardHelpBack => '關閉小視窗，或回上一頁';

  @override
  String get keyboardHelpRedLight => '開關紅光模式';

  @override
  String get keyboardHelpNote => 'Ctrl+1 到 Ctrl+4 在主畫面使用。在輸入框打字時，Ctrl 快速鍵不會作用。';
}
