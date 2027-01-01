// Flutter 3.50 still generates GlobalMaterialLocalizations for the SDK delegates.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @historyDeleteError.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlar silinemedi. Lütfen tekrar dene.'**
  String get historyDeleteError;

  /// No description provided for @sharedTitle.
  ///
  /// In tr, this message translates to:
  /// **'Doğrudan paylaşımlı sesi kullan'**
  String get sharedTitle;

  /// No description provided for @sharedHint.
  ///
  /// In tr, this message translates to:
  /// **'Özel yönlendirmede ses kesiliyorsa aç. Sonraki aramalarda bu telefonun mikrofonu ve ahizesi de açık kalabilir. Kapalıyken önce özel yönlendirme denenir.'**
  String get sharedHint;

  /// No description provided for @setupHeader.
  ///
  /// In tr, this message translates to:
  /// **'İzinler ve kurulum rehberi'**
  String get setupHeader;

  /// No description provided for @setupCheck.
  ///
  /// In tr, this message translates to:
  /// **'İzinleri kontrol et'**
  String get setupCheck;

  /// No description provided for @setupHint.
  ///
  /// In tr, this message translates to:
  /// **'Eksik bir izne dokunarak Android’den izin iste. Ayarlardan döndüğünde liste yenilenir.'**
  String get setupHint;

  /// No description provided for @setupGuide.
  ///
  /// In tr, this message translates to:
  /// **'Rehbere devam et'**
  String get setupGuide;

  /// No description provided for @setupFinish.
  ///
  /// In tr, this message translates to:
  /// **'Bitir'**
  String get setupFinish;

  /// No description provided for @setupOptional.
  ///
  /// In tr, this message translates to:
  /// **'Diğer özellikler'**
  String get setupOptional;

  /// No description provided for @setupAlerts.
  ///
  /// In tr, this message translates to:
  /// **'Arama ve hizmet bildirimleri'**
  String get setupAlerts;

  /// No description provided for @setupPhone.
  ///
  /// In tr, this message translates to:
  /// **'Telefon, arama kaydı ve yanıtlama'**
  String get setupPhone;

  /// No description provided for @setupLan.
  ///
  /// In tr, this message translates to:
  /// **'Yerel ağ ve yakındaki cihazlar'**
  String get setupLan;

  /// No description provided for @setupSms.
  ///
  /// In tr, this message translates to:
  /// **'SMS alma, okuma ve gönderme'**
  String get setupSms;

  /// No description provided for @setupMic.
  ///
  /// In tr, this message translates to:
  /// **'Görüşme mikrofonu'**
  String get setupMic;

  /// No description provided for @setupCamera.
  ///
  /// In tr, this message translates to:
  /// **'QR taramak için kamera'**
  String get setupCamera;

  /// No description provided for @setupContacts.
  ///
  /// In tr, this message translates to:
  /// **'Kişi adları için rehber erişimi'**
  String get setupContacts;

  /// No description provided for @setupListener.
  ///
  /// In tr, this message translates to:
  /// **'Diğer uygulamaların bildirimlerine erişim'**
  String get setupListener;

  /// No description provided for @setupBattery.
  ///
  /// In tr, this message translates to:
  /// **'Arka planda çalışmak için pil istisnası'**
  String get setupBattery;

  /// No description provided for @setupAlarms.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden bağlantı için kesin alarmlar'**
  String get setupAlarms;

  /// No description provided for @setupMiuiConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Xiaomi izinlerini sistem ayarlarında kontrol ettim'**
  String get setupMiuiConfirm;

  /// No description provided for @setupBootManualTitle.
  ///
  /// In tr, this message translates to:
  /// **'Android 12’de yeniden başlatınca Shizuku’yu aç'**
  String get setupBootManualTitle;

  /// No description provided for @setupBootManual.
  ///
  /// In tr, this message translates to:
  /// **'Android 12’de bir yeniden başlatma sonrasında Shizuku’yu güvenilir Wi-Fi ağında yeniden başlatmak gerekebilir. Kablosuz hata ayıklamayı yalnızca kendi güvendiğin ağda kullan.'**
  String get setupBootManual;

  /// No description provided for @setupSourceAudioGranted.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku hizmetinin sistem ses izni mevcut; gerçek RX ve TX yolları görüşme sırasında doğrulanacak.'**
  String get setupSourceAudioGranted;

  /// No description provided for @setupSourceAudioDenied.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku hizmetinin sistem ses izni doğrulanamadı. Android izin vermedikçe ses aktarımı başlamaz; arama bildirimi ve diğer işlevler kullanılabilir.'**
  String get setupSourceAudioDenied;

  /// No description provided for @setupLegacyAudio.
  ///
  /// In tr, this message translates to:
  /// **'Android 12: çift yönlü ses için cihazın eski telefon hattı ses yolu ve Shizuku hizmetinin sistem izni gerekir. Bu deneysel paylaşımlı modda SIM telefonunun mikrofonu ve ahizesi açık kalabilir. İki ses yolu doğrulanamazsa aktarım başlamaz.'**
  String get setupLegacyAudio;

  /// No description provided for @setupVoiceUnsupported.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihazın Android sistemi SIM görüşme sesini aktarmak için gereken sistem API’sini sunmuyor. Aramalar, SMS ve bildirimler çalışmaya devam edebilir; çift yönlü görüşme sesi aktarılamaz.'**
  String get setupVoiceUnsupported;

  /// No description provided for @setupReviewMissing.
  ///
  /// In tr, this message translates to:
  /// **'Eksik izinleri tamamla'**
  String get setupReviewMissing;

  /// No description provided for @setupMiuiTitle.
  ///
  /// In tr, this message translates to:
  /// **'Xiaomi / Redmi / POCO arama ekranı izinleri'**
  String get setupMiuiTitle;

  /// No description provided for @setupMiuiHint.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama bilgileri → Diğer izinler: Kilit ekranında göster, arka planda yeni pencere aç ve açılır pencereleri göster seçeneklerini aç. Bildirimler → Aramalar kanalında kilit ekranı ve açılır bildirimleri aç. Otomatik başlatmayı aç, pil tasarrufunda Kısıtlama yok seç. MIUI bu izinleri ayrı yönetir; MirrorLine+ bunları otomatik veremez.'**
  String get setupMiuiHint;

  /// No description provided for @setupRing.
  ///
  /// In tr, this message translates to:
  /// **'Arama kanalında açılır bildirimler'**
  String get setupRing;

  /// No description provided for @setupInfo.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama bilgilerini aç'**
  String get setupInfo;

  /// No description provided for @setupError.
  ///
  /// In tr, this message translates to:
  /// **'İşlem tamamlanamadı. Android ayarlarından izinleri kontrol et.'**
  String get setupError;

  /// No description provided for @setupMissing.
  ///
  /// In tr, this message translates to:
  /// **'Eksik'**
  String get setupMissing;

  /// No description provided for @setupReady.
  ///
  /// In tr, this message translates to:
  /// **'Hazır'**
  String get setupReady;

  /// No description provided for @setupRefresh.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar kontrol et'**
  String get setupRefresh;

  /// No description provided for @setupWireless.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayarsız Shizuku kurulumu'**
  String get setupWireless;

  /// No description provided for @setupInstalled.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku kurulu'**
  String get setupInstalled;

  /// No description provided for @setupRunning.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku çalışıyor'**
  String get setupRunning;

  /// No description provided for @setupGrant.
  ///
  /// In tr, this message translates to:
  /// **'MirrorLine+ için Shizuku izni'**
  String get setupGrant;

  /// No description provided for @setupInstall.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku’yu indir'**
  String get setupInstall;

  /// No description provided for @setupOpen.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku’yu aç'**
  String get setupOpen;

  /// No description provided for @setupAbout.
  ///
  /// In tr, this message translates to:
  /// **'Telefon hakkında'**
  String get setupAbout;

  /// No description provided for @setupDev.
  ///
  /// In tr, this message translates to:
  /// **'Geliştirici seçeneklerini aç'**
  String get setupDev;

  /// No description provided for @setupAuth.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku’dan izin iste'**
  String get setupAuth;

  /// No description provided for @setupWifiTitle.
  ///
  /// In tr, this message translates to:
  /// **'Güvendiğin bir Wi-Fi ağına bağlan'**
  String get setupWifiTitle;

  /// No description provided for @setupWifi.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca SIM kartlı telefonda Shizuku’yu kur ve bildirimlerine izin ver. Çalışıyorsa doğrudan izin adımına geç.'**
  String get setupWifi;

  /// No description provided for @setupDebugTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kablosuz hata ayıklamayı aç'**
  String get setupDebugTitle;

  /// No description provided for @setupDebug.
  ///
  /// In tr, this message translates to:
  /// **'Samsung’da Ayarlar → Telefon hakkında → Yazılım bilgileri → Yapım numarası’na 7 kez dokun. Ayarlar’a dönüp Geliştirici seçenekleri → Kablosuz hata ayıklama’yı aç. Shizuku isterse USB hata ayıklamayı da etkinleştir. Kablo gerekmez.'**
  String get setupDebug;

  /// No description provided for @setupCodeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku’yu bu telefonla eşleştir'**
  String get setupCodeTitle;

  /// No description provided for @setupCode.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku’da Kablosuz hata ayıklama ile başlat → Eşleştirme’ye dokun. Android’de Kablosuz hata ayıklama satırına, ardından Eşleştirme koduyla cihaz eşleştir’e dokun. Altı haneli kodu yalnızca Shizuku bildirimine yaz. Bu kod iki telefonu eşleştirmez.'**
  String get setupCode;

  /// No description provided for @setupStartTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hizmeti başlat ve izin ver'**
  String get setupStartTitle;

  /// No description provided for @setupStart.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku’da kablosuz hata ayıklama bölümünden Başlat’a dokun. Çalıştığını gördüğünde buraya dönüp MirrorLine+’a izin ver. Kodla eşleştirmeyi genellikle bir kez yaparsın.'**
  String get setupStart;

  /// No description provided for @setupBoot.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku açılış ayarı ve sistem izni'**
  String get setupBoot;

  /// No description provided for @setupBootHint.
  ///
  /// In tr, this message translates to:
  /// **'Bu ayar tek başına ses bağlantısı kurmaz. Açılıştan sonra “Shizuku çalışıyor” ve erişim iznini kontrol et. Hazır değilse aynı güvenilir Wi-Fi’da önce Shizuku → Başlat’ı dene. Android’de Kablosuz hata ayıklama → Eşleştirilen cihazlar listesinde Shizuku yoksa yeni kodla eşleştir.'**
  String get setupBootHint;

  /// No description provided for @setupBootTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden başlatınca otomatik bağlan'**
  String get setupBootTitle;

  /// No description provided for @setupBootGuide.
  ///
  /// In tr, this message translates to:
  /// **'Android 13 ve üstünde Shizuku 13.6 veya yenisini kullan. Android sorarsa yalnızca kendi özel ağında “Bu ağda her zaman izin ver”i seç. Shizuku’da kablosuz yöntemle bir kez başlat. Shizuku → Ayarlar → Başlangıç → Açılışta başlat seçeneğini kontrol et. Bazı sürümlerde adında “root” yazar. Telefon açılınca kilidi aç ve aynı Wi-Fi’a bağlan. MirrorLine+ hizmeti bekler, hazır olunca kendiliğinden bağlanır. Uyarı kalırsa bildirime dokunup Shizuku’da Başlat’ı seç. Bu özellik kablosuz hata ayıklamayı yeniden açabilir ve hata ayıklama yetkilerinin süresini uzatabilir.'**
  String get setupBootGuide;

  /// No description provided for @setupSourcePair.
  ///
  /// In tr, this message translates to:
  /// **'İki telefonu aynı Wi-Fi ağına bağla. QR Göster’i seç, diğer telefonda QR Tara ile eşleşmeyi onayla. Ayarlar → Sesler ve telefon kontrolü → Eşleşen telefondan yanıtla ve konuş’u aç. Dışarı çıkmadan Shizuku’nun çalıştığını kontrol et. Bu telefonda Mobil Erişim Noktası’nı açıp diğer telefonu o ağa bağla. Yeniden QR okutman gerekmez.'**
  String get setupSourcePair;

  /// No description provided for @setupHandsetPair.
  ///
  /// In tr, this message translates to:
  /// **'Shizuku yalnızca SIM kartlı telefonda gerekir. Aynı Wi-Fi ağında QR Tara ile SIM kartlı telefondaki kodu bir kez okut. Eşleşmeyi onayla ve SIM kartlı telefonda ses aktarımını aç. Dışarıda bu telefonu SIM kartlı telefonun Mobil Erişim Noktası’na bağla. Otomatik yeniden bağlanmayı açabilirsin.'**
  String get setupHandsetPair;

  /// No description provided for @setupPaired.
  ///
  /// In tr, this message translates to:
  /// **'Telefonlar zaten eşleştirilmiş. Yeniden QR okutman gerekmiyor.'**
  String get setupPaired;

  /// No description provided for @setupControls.
  ///
  /// In tr, this message translates to:
  /// **'Kilit ekranında Yanıtla veya Reddet’e dokun. Kilit açıkken Android üstte bir bildirim gösterebilir. Yanıtladıktan sonra mikrofonu susturabilir, hoparlöre geçebilir ve aramayı bitirebilirsin.'**
  String get setupControls;

  /// No description provided for @setupControlsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kilit ekranından yanıtla'**
  String get setupControlsTitle;

  /// No description provided for @setupLast.
  ///
  /// In tr, this message translates to:
  /// **'Görüşme aktarımını etkinleştir'**
  String get setupLast;

  /// No description provided for @setupExisting.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar → Sesler ve telefon kontrolü altında Eşleşen telefondan yanıtla ve konuş seçeneğini kontrol et. Aktarım yalnızca eşleşen cihazdan yanıtladığın SIM aramalarında başlar.'**
  String get setupExisting;

  /// No description provided for @setupBack.
  ///
  /// In tr, this message translates to:
  /// **'İzinlere dön'**
  String get setupBack;

  /// No description provided for @setupLater.
  ///
  /// In tr, this message translates to:
  /// **'Daha sonra'**
  String get setupLater;

  /// No description provided for @setupRemaining.
  ///
  /// In tr, this message translates to:
  /// **'Bazı izinler eksik. İlgili özellikler izin verilene kadar çalışmayabilir.'**
  String get setupRemaining;

  /// No description provided for @liveTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sesler ve telefon kontrolü'**
  String get liveTitle;

  /// No description provided for @liveCallSound.
  ///
  /// In tr, this message translates to:
  /// **'Arama zil sesi'**
  String get liveCallSound;

  /// No description provided for @liveSmsSound.
  ///
  /// In tr, this message translates to:
  /// **'SMS sesi'**
  String get liveSmsSound;

  /// No description provided for @liveAppSound.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama bildirim sesi'**
  String get liveAppSound;

  /// No description provided for @liveSoundHint.
  ///
  /// In tr, this message translates to:
  /// **'Android ayarlarında Ses seçeneğine dokunun. Bu ayarlar yalnızca bu telefondaki MirrorLine+ bildirimlerini etkiler.'**
  String get liveSoundHint;

  /// No description provided for @liveAllowAnswer.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşen telefondan yanıtla ve konuş'**
  String get liveAllowAnswer;

  /// No description provided for @voicePrepare.
  ///
  /// In tr, this message translates to:
  /// **'Mikrofonu ve bildirimleri hazırla'**
  String get voicePrepare;

  /// No description provided for @voiceReady.
  ///
  /// In tr, this message translates to:
  /// **'Kilit ekranından yanıtlamak için izinler hazır.'**
  String get voiceReady;

  /// No description provided for @liveAllowReply.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşen telefondan mesaj yanıtlama'**
  String get liveAllowReply;

  /// No description provided for @liveReplyInfo.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca izlenen uygulamaların Yanıtla seçeneği olan etkin bildirimleri için.'**
  String get liveReplyInfo;

  /// No description provided for @liveAudioInfo.
  ///
  /// In tr, this message translates to:
  /// **'Yanıtladığında bu telefonun ahizesini ve mikrofonunu kullanırsın. Görüşme ekranından mikrofonu kapatabilir veya hoparlöre geçebilirsin.'**
  String get liveAudioInfo;

  /// No description provided for @liveSourceInfo.
  ///
  /// In tr, this message translates to:
  /// **'Özel ses yönlendirmesi kurulamazsa çift yönlü paylaşımlı ses devreye girer. Bu telefonun ahizesi ve mikrofonu açık kalabilir. Diğer telefonu sessize almak bu mikrofonu kapatmaz. Aktarım durursa arama bu telefonda sürebilir.'**
  String get liveSourceInfo;

  /// No description provided for @voiceFullScreen.
  ///
  /// In tr, this message translates to:
  /// **'Tam ekran arama izni'**
  String get voiceFullScreen;

  /// No description provided for @voiceFullScreenHint.
  ///
  /// In tr, this message translates to:
  /// **'Kilit ekranında gelen aramaları tam ekran görmek için Android ayarlarında MirrorLine+’a izin ver.'**
  String get voiceFullScreenHint;

  /// No description provided for @liveAnswer.
  ///
  /// In tr, this message translates to:
  /// **'Yanıtla ve konuş'**
  String get liveAnswer;

  /// No description provided for @liveReply.
  ///
  /// In tr, this message translates to:
  /// **'Yanıtla'**
  String get liveReply;

  /// No description provided for @liveSend.
  ///
  /// In tr, this message translates to:
  /// **'Gönder'**
  String get liveSend;

  /// No description provided for @liveSubmitted.
  ///
  /// In tr, this message translates to:
  /// **'Yanıt kaynak uygulamaya iletildi.'**
  String get liveSubmitted;

  /// No description provided for @liveAnswerSent.
  ///
  /// In tr, this message translates to:
  /// **'Şifreli ses bağlantısı kuruluyor…'**
  String get liveAnswerSent;

  /// No description provided for @liveFailed.
  ///
  /// In tr, this message translates to:
  /// **'İşlem kullanılamıyor. Kaynak telefonda aramanın veya bildirimin hâlâ etkin olduğunu ve izinleri kontrol edin.'**
  String get liveFailed;

  /// No description provided for @liveDisabled.
  ///
  /// In tr, this message translates to:
  /// **'SIM kartlı telefonda Ayarlar → Sesler ve telefon kontrolü bölümünden bu işleme izin verin.'**
  String get liveDisabled;

  /// No description provided for @liveOffline.
  ///
  /// In tr, this message translates to:
  /// **'Telefonlar bağlı değil. İşlem sıraya alınmadı.'**
  String get liveOffline;

  /// No description provided for @liveUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç doğrulanamadı. Tekrar denemeden önce kaynak telefondan kontrol edin.'**
  String get liveUnknown;

  /// No description provided for @liveWa.
  ///
  /// In tr, this message translates to:
  /// **'WhatsApp aramaları'**
  String get liveWa;

  /// No description provided for @liveWaGuide.
  ///
  /// In tr, this message translates to:
  /// **'SIM’siz telefonda WhatsApp’ı açın. Kurulumda ⋮ menüsünden yardımcı cihaz olarak bağlanmayı seçin. WhatsApp hesabınızın olduğu telefonda Bağlı cihazlar → Cihaz bağla ile WhatsApp’ın QR kodunu okutun. Aramayı SIM’siz telefonda doğrudan WhatsApp’ta yanıtlayın.'**
  String get liveWaGuide;

  /// No description provided for @liveSettingsError.
  ///
  /// In tr, this message translates to:
  /// **'Ayar açılamadı. Android uygulama ayarlarını kontrol edin.'**
  String get liveSettingsError;

  /// No description provided for @liveOkay.
  ///
  /// In tr, this message translates to:
  /// **'Tamam'**
  String get liveOkay;

  /// No description provided for @appTitle.
  ///
  /// In tr, this message translates to:
  /// **'MirrorLine+'**
  String get appTitle;

  /// No description provided for @splashTagline.
  ///
  /// In tr, this message translates to:
  /// **'İki telefon, uçtan uca şifreli bağlantı'**
  String get splashTagline;

  /// No description provided for @navHome.
  ///
  /// In tr, this message translates to:
  /// **'Akış'**
  String get navHome;

  /// No description provided for @navCalls.
  ///
  /// In tr, this message translates to:
  /// **'Aramalar'**
  String get navCalls;

  /// No description provided for @navSms.
  ///
  /// In tr, this message translates to:
  /// **'SMS'**
  String get navSms;

  /// No description provided for @navNotifications.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimler'**
  String get navNotifications;

  /// No description provided for @navSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get navSettings;

  /// No description provided for @homeFeedEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz etkinlik yok'**
  String get homeFeedEmpty;

  /// No description provided for @roleTitle.
  ///
  /// In tr, this message translates to:
  /// **'Rol Seçimi'**
  String get roleTitle;

  /// No description provided for @rolePrompt.
  ///
  /// In tr, this message translates to:
  /// **'Bu telefon hangi rolde çalışsın?'**
  String get rolePrompt;

  /// No description provided for @roleHint.
  ///
  /// In tr, this message translates to:
  /// **'Rolü daha sonra Ayarlar’dan değiştirebilirsin.'**
  String get roleHint;

  /// No description provided for @roleMain.
  ///
  /// In tr, this message translates to:
  /// **'SIM’siz telefon'**
  String get roleMain;

  /// No description provided for @roleMainDesc.
  ///
  /// In tr, this message translates to:
  /// **'Bu telefonda gelen aramaları yanıtlayıp konuşabilir, SMS ve bildirimlere yanıt verebilirsin.'**
  String get roleMainDesc;

  /// No description provided for @roleSource.
  ///
  /// In tr, this message translates to:
  /// **'SIM kartlı telefon'**
  String get roleSource;

  /// No description provided for @roleSourceDesc.
  ///
  /// In tr, this message translates to:
  /// **'SIM kart bu telefonda. Aramaları, mesajları ve seçtiğin bildirimleri eşleşen telefona iletir.'**
  String get roleSourceDesc;

  /// No description provided for @roleMainSelected.
  ///
  /// In tr, this message translates to:
  /// **'SIM’siz telefon seçildi'**
  String get roleMainSelected;

  /// No description provided for @roleSourceSelected.
  ///
  /// In tr, this message translates to:
  /// **'SIM kartlı telefon seçildi'**
  String get roleSourceSelected;

  /// No description provided for @batteryDialogTitle.
  ///
  /// In tr, this message translates to:
  /// **'Arka planda güvenilir çalışma'**
  String get batteryDialogTitle;

  /// No description provided for @batteryDialogBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihaz \"Diğer Telefon\" olduğu için arama/SMS eventlerini yakalayabilmesi adına ekran kapalıyken de sürekli çalışmalı. Bunun için Android\'in pil optimizasyonundan bu uygulamayı hariç tutmanız gerekiyor.\n\nNot: bu, normalden biraz daha fazla pil tüketimi anlamına gelir -- bağlantıyı canlı tutmanın bilinçli bir bedeli. İstemezseniz daha sonra Ayarlar\'dan da açabilirsiniz.'**
  String get batteryDialogBody;

  /// No description provided for @later.
  ///
  /// In tr, this message translates to:
  /// **'Daha Sonra'**
  String get later;

  /// No description provided for @setupNow.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi Ayarla'**
  String get setupNow;

  /// No description provided for @pairingTitle.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz Eşleştir'**
  String get pairingTitle;

  /// No description provided for @pairingShowQr.
  ///
  /// In tr, this message translates to:
  /// **'QR Göster'**
  String get pairingShowQr;

  /// No description provided for @pairingScanQr.
  ///
  /// In tr, this message translates to:
  /// **'QR Tara'**
  String get pairingScanQr;

  /// No description provided for @pairingSelectRoleFirst.
  ///
  /// In tr, this message translates to:
  /// **'Önce rol seçimi yapmalısınız.'**
  String get pairingSelectRoleFirst;

  /// No description provided for @pairingSelectRoleButton.
  ///
  /// In tr, this message translates to:
  /// **'Rol Seç'**
  String get pairingSelectRoleButton;

  /// No description provided for @pairingOtherScanHint.
  ///
  /// In tr, this message translates to:
  /// **'Diğer telefon bu QR kodu taratsın.'**
  String get pairingOtherScanHint;

  /// No description provided for @pairingRequestReceived.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme isteği alındı!'**
  String get pairingRequestReceived;

  /// No description provided for @verificationCodeLabel.
  ///
  /// In tr, this message translates to:
  /// **'DOĞRULAMA KODU'**
  String get verificationCodeLabel;

  /// No description provided for @pairingCodeMatch.
  ///
  /// In tr, this message translates to:
  /// **'Kod her iki cihazda aynı olmalı.'**
  String get pairingCodeMatch;

  /// No description provided for @pairingWaiting.
  ///
  /// In tr, this message translates to:
  /// **'{device} ile eşleşme bekleniyor...'**
  String pairingWaiting(String device);

  /// No description provided for @pairingCancel.
  ///
  /// In tr, this message translates to:
  /// **'İptal'**
  String get pairingCancel;

  /// No description provided for @pairingRetry.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar Dene'**
  String get pairingRetry;

  /// No description provided for @pairingScanPrompt.
  ///
  /// In tr, this message translates to:
  /// **'Diğer cihazın QR kodunu tarayın'**
  String get pairingScanPrompt;

  /// No description provided for @pairingStartScan.
  ///
  /// In tr, this message translates to:
  /// **'Taramayı Başlat'**
  String get pairingStartScan;

  /// No description provided for @pairingRequestTitle.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme İsteği'**
  String get pairingRequestTitle;

  /// No description provided for @pairingRequestFrom.
  ///
  /// In tr, this message translates to:
  /// **'{device} cihazı ile eşleşmek istiyor.'**
  String pairingRequestFrom(String device);

  /// No description provided for @pairingReject.
  ///
  /// In tr, this message translates to:
  /// **'Reddet'**
  String get pairingReject;

  /// No description provided for @pairingConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Onayla'**
  String get pairingConfirm;

  /// No description provided for @pairingConfirmTitle.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşmeyi Onayla'**
  String get pairingConfirmTitle;

  /// No description provided for @pairingConfirmBody.
  ///
  /// In tr, this message translates to:
  /// **'{device} cihazı ile eşleşeceksiniz.'**
  String pairingConfirmBody(String device);

  /// No description provided for @pairingPairedWith.
  ///
  /// In tr, this message translates to:
  /// **'{device} ile eşleştirildi!'**
  String pairingPairedWith(String device);

  /// No description provided for @pairingInvalidQr.
  ///
  /// In tr, this message translates to:
  /// **'Geçersiz QR kod formatı'**
  String get pairingInvalidQr;

  /// No description provided for @pairingUnknownDevice.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmeyen Cihaz'**
  String get pairingUnknownDevice;

  /// No description provided for @pairingErrorConnectionFailed.
  ///
  /// In tr, this message translates to:
  /// **'Diğer telefona ulaşılamadı. İki telefonu aynı Wi-Fi ağına bağlayın. VPN ve misafir ağı ayarlarını kontrol edin. Diğer telefonda QR ekranını açık tutup güncel kodu tekrar okutun.'**
  String get pairingErrorConnectionFailed;

  /// No description provided for @pairingLanPermission.
  ///
  /// In tr, this message translates to:
  /// **'İki telefonun da yerel ağa erişmesi gerekiyor. MirrorLine+ için Yakındaki cihazlar iznini açıp tekrar deneyin.'**
  String get pairingLanPermission;

  /// No description provided for @pairingLanUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Yerel ağ adresi bulunamadı. Wi-Fi ağına bağlanıp tekrar deneyin.'**
  String get pairingLanUnavailable;

  /// No description provided for @pairingListenerUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Bu telefon eşleşme isteklerini dinlemiyor. Tekrar deneyin veya diğer telefondaki kodu okutun.'**
  String get pairingListenerUnavailable;

  /// No description provided for @pairingErrorRejectedOrTimedOut.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme reddedildi veya zaman aşımına uğradı.'**
  String get pairingErrorRejectedOrTimedOut;

  /// No description provided for @pairingErrorHandshake.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme hatası'**
  String get pairingErrorHandshake;

  /// No description provided for @pairingErrorRejected.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme reddedildi.'**
  String get pairingErrorRejected;

  /// No description provided for @pairingErrorAckTimeout.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme tamamlanamadı (karşı taraftan onay gelmedi). Tekrar deneyin.'**
  String get pairingErrorAckTimeout;

  /// No description provided for @settingsThisDevice.
  ///
  /// In tr, this message translates to:
  /// **'Bu Cihaz'**
  String get settingsThisDevice;

  /// No description provided for @settingsNoDeviceInfo.
  ///
  /// In tr, this message translates to:
  /// **'Henüz cihaz bilgisi oluşturulmadı. Rol seçin.'**
  String get settingsNoDeviceInfo;

  /// No description provided for @settingsPairedDevice.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı Cihaz'**
  String get settingsPairedDevice;

  /// No description provided for @settingsNotPairedHint.
  ///
  /// In tr, this message translates to:
  /// **'Henüz eşleşmediniz. Karşı cihaza taratmak için:'**
  String get settingsNotPairedHint;

  /// No description provided for @settingsConnectionDiag.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı Teşhisi'**
  String get settingsConnectionDiag;

  /// No description provided for @settingsLocalIp.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihaz IP'**
  String get settingsLocalIp;

  /// No description provided for @settingsPeerIp.
  ///
  /// In tr, this message translates to:
  /// **'Eş cihaz IP'**
  String get settingsPeerIp;

  /// No description provided for @settingsServer.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu'**
  String get settingsServer;

  /// No description provided for @settingsServerRunning.
  ///
  /// In tr, this message translates to:
  /// **'çalışıyor (port {port})'**
  String settingsServerRunning(int port);

  /// No description provided for @settingsServerStopped.
  ///
  /// In tr, this message translates to:
  /// **'kapalı'**
  String get settingsServerStopped;

  /// No description provided for @settingsLastBeacon.
  ///
  /// In tr, this message translates to:
  /// **'Son beacon'**
  String get settingsLastBeacon;

  /// No description provided for @settingsNoBeacon.
  ///
  /// In tr, this message translates to:
  /// **'henüz yok'**
  String get settingsNoBeacon;

  /// No description provided for @settingsConnectAttempts.
  ///
  /// In tr, this message translates to:
  /// **'Deneme sayısı'**
  String get settingsConnectAttempts;

  /// No description provided for @settingsPairedDevices.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşmiş Cihazlar'**
  String get settingsPairedDevices;

  /// No description provided for @settingsNoPairedDevices.
  ///
  /// In tr, this message translates to:
  /// **'Henüz eşleşmiş cihaz yok.'**
  String get settingsNoPairedDevices;

  /// No description provided for @settingsPort.
  ///
  /// In tr, this message translates to:
  /// **'Port'**
  String get settingsPort;

  /// No description provided for @settingsIpLabel.
  ///
  /// In tr, this message translates to:
  /// **'IP'**
  String get settingsIpLabel;

  /// No description provided for @settingsPublicKeyLabel.
  ///
  /// In tr, this message translates to:
  /// **'Public Key'**
  String get settingsPublicKeyLabel;

  /// No description provided for @settingsRoleLabel.
  ///
  /// In tr, this message translates to:
  /// **'Rol'**
  String get settingsRoleLabel;

  /// No description provided for @settingsCounterpartSuffix.
  ///
  /// In tr, this message translates to:
  /// **' (karşı)'**
  String get settingsCounterpartSuffix;

  /// No description provided for @settingsIpUnknown.
  ///
  /// In tr, this message translates to:
  /// **'belirlenemedi'**
  String get settingsIpUnknown;

  /// No description provided for @settingsForceReconnect.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden Bağlan'**
  String get settingsForceReconnect;

  /// No description provided for @settingsForceConnectTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bağlanıyor...'**
  String get settingsForceConnectTitle;

  /// No description provided for @settingsForceConnectNoPeer.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştirilmiş cihaz yok'**
  String get settingsForceConnectNoPeer;

  /// No description provided for @settingsForceConnectDone.
  ///
  /// In tr, this message translates to:
  /// **'Bağlandı'**
  String get settingsForceConnectDone;

  /// No description provided for @settingsForceConnectFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bağlanamadı'**
  String get settingsForceConnectFailed;

  /// No description provided for @settingsForceConnectClose.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get settingsForceConnectClose;

  /// No description provided for @settingsPairDevice.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz Eşleştir'**
  String get settingsPairDevice;

  /// No description provided for @settingsChangeRole.
  ///
  /// In tr, this message translates to:
  /// **'Rol Değiştir'**
  String get settingsChangeRole;

  /// No description provided for @settingsSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get settingsSystem;

  /// No description provided for @settingsRemoveBatteryOpt.
  ///
  /// In tr, this message translates to:
  /// **'Pil optimizasyonunu kaldır'**
  String get settingsRemoveBatteryOpt;

  /// No description provided for @settingsRemoveBatteryOptDesc.
  ///
  /// In tr, this message translates to:
  /// **'Uygulamanın arka planda güvenilir çalışması için'**
  String get settingsRemoveBatteryOptDesc;

  /// No description provided for @settingsBatteryOpened.
  ///
  /// In tr, this message translates to:
  /// **'Pil ayarları açıldı'**
  String get settingsBatteryOpened;

  /// No description provided for @settingsNotifAccess.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim erişimi'**
  String get settingsNotifAccess;

  /// No description provided for @settingsNotifAccessDesc.
  ///
  /// In tr, this message translates to:
  /// **'Diğer telefondan bildirimleri yansıtmak için gerekli'**
  String get settingsNotifAccessDesc;

  /// No description provided for @settingsWatchedApps.
  ///
  /// In tr, this message translates to:
  /// **'İzlenen uygulamalar'**
  String get settingsWatchedApps;

  /// No description provided for @settingsWatchedAppsDesc.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimleri yansıtılacak uygulamaları seç'**
  String get settingsWatchedAppsDesc;

  /// No description provided for @watchedAppsTitle.
  ///
  /// In tr, this message translates to:
  /// **'İzlenen uygulamalar'**
  String get watchedAppsTitle;

  /// No description provided for @watchedAppsSearchHint.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama ara...'**
  String get watchedAppsSearchHint;

  /// No description provided for @settingsRunTests.
  ///
  /// In tr, this message translates to:
  /// **'Testleri çalıştır'**
  String get settingsRunTests;

  /// No description provided for @settingsRunTestsDesc.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşen cihaza sahte arama, SMS ve bildirim gönder'**
  String get settingsRunTestsDesc;

  /// No description provided for @runTestsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Testleri çalıştır'**
  String get runTestsTitle;

  /// No description provided for @runTestsButton.
  ///
  /// In tr, this message translates to:
  /// **'Testleri çalıştır'**
  String get runTestsButton;

  /// No description provided for @runTestsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz test çalıştırılmadı'**
  String get runTestsEmpty;

  /// No description provided for @runTestsSent.
  ///
  /// In tr, this message translates to:
  /// **'Gönderildi'**
  String get runTestsSent;

  /// No description provided for @runTestsQueued.
  ///
  /// In tr, this message translates to:
  /// **'Sıraya alındı'**
  String get runTestsQueued;

  /// No description provided for @runTestsCallType.
  ///
  /// In tr, this message translates to:
  /// **'Test araması'**
  String get runTestsCallType;

  /// No description provided for @runTestsSmsType.
  ///
  /// In tr, this message translates to:
  /// **'Test SMS\'i'**
  String get runTestsSmsType;

  /// No description provided for @runTestsNotificationType.
  ///
  /// In tr, this message translates to:
  /// **'Test bildirimi'**
  String get runTestsNotificationType;

  /// No description provided for @runTestsNotConnected.
  ///
  /// In tr, this message translates to:
  /// **'Testleri çalıştırmak için eşleşmiş bir cihaza bağlı olmalısınız'**
  String get runTestsNotConnected;

  /// No description provided for @settingsKeepPermissions.
  ///
  /// In tr, this message translates to:
  /// **'Kullanılmıyorsa izinleri kaldırma'**
  String get settingsKeepPermissions;

  /// No description provided for @settingsKeepPermissionsDesc.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama Bilgisi\'nde \"Kullanılmıyorsa izinleri kaldır\" (HyperOS\'ta \"Uygulama kullanılmıyorsa\") seçeneğini kapatın — açık kalırsa Android birkaç ay sonra SMS/arama izinlerini geri alabilir'**
  String get settingsKeepPermissionsDesc;

  /// No description provided for @settingsAutoStart.
  ///
  /// In tr, this message translates to:
  /// **'Arka planda otomatik başlatma izni'**
  String get settingsAutoStart;

  /// No description provided for @settingsAutoStartKnown.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihazın üreticisi (Xiaomi/Huawei/OPPO/Vivo/Samsung vb.) kendi ek arka plan kısıtlamasını uygulayabilir — uygulamayı buradan izinli listesine ekleyin'**
  String get settingsAutoStartKnown;

  /// No description provided for @settingsAutoStartFallback.
  ///
  /// In tr, this message translates to:
  /// **'Üretici ayarları bulunamadıysa Uygulama Bilgisi açılır'**
  String get settingsAutoStartFallback;

  /// No description provided for @settingsBatterySaver.
  ///
  /// In tr, this message translates to:
  /// **'Pil tasarrufu istisnası'**
  String get settingsBatterySaver;

  /// No description provided for @settingsBatterySaverDesc.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihazın üreticisi (HyperOS/MIUI) ayrı bir pil tasarrufu listesi kullanır — bağlantının ekran kapalıyken kopmaması için burada da \"Kısıtlama yok\" seçin'**
  String get settingsBatterySaverDesc;

  /// No description provided for @settingsResetDevice.
  ///
  /// In tr, this message translates to:
  /// **'Cihazı sıfırla'**
  String get settingsResetDevice;

  /// No description provided for @settingsResetDesc.
  ///
  /// In tr, this message translates to:
  /// **'Tüm verileri sil ve yeni QR oluştur'**
  String get settingsResetDesc;

  /// No description provided for @settingsResetConfirmTitle.
  ///
  /// In tr, this message translates to:
  /// **'Cihazı sıfırla'**
  String get settingsResetConfirmTitle;

  /// No description provided for @settingsResetConfirmBody.
  ///
  /// In tr, this message translates to:
  /// **'Tüm eşleştirme bilgileri, arama ve SMS geçmişi silinecek. Yeni QR oluşturulacak.'**
  String get settingsResetConfirmBody;

  /// No description provided for @settingsResetDone.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz sıfırlandı'**
  String get settingsResetDone;

  /// No description provided for @settingsDangerZone.
  ///
  /// In tr, this message translates to:
  /// **'Tehlikeli Bölge'**
  String get settingsDangerZone;

  /// No description provided for @settingsLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Dil'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem dili'**
  String get settingsLanguageSystem;

  /// No description provided for @connStatusConnected.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı'**
  String get connStatusConnected;

  /// No description provided for @connStatusDisconnected.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı değil'**
  String get connStatusDisconnected;

  /// No description provided for @connStatusConnecting.
  ///
  /// In tr, this message translates to:
  /// **'Bağlanıyor...'**
  String get connStatusConnecting;

  /// No description provided for @connBannerOffline.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşen telefon aranıyor. Aynı Wi-Fi ağını veya SIM kartlı telefonun Mobil Erişim Noktası’nı kullan.'**
  String get connBannerOffline;

  /// No description provided for @connErrorServerStartFailed.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu başlatılamadı'**
  String get connErrorServerStartFailed;

  /// No description provided for @connErrorPeerIpUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Eş cihaz IP bilinmiyor (beacon bekleniyor)'**
  String get connErrorPeerIpUnknown;

  /// No description provided for @connErrorConnectFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı başarısız (sunucu kapalı veya ulaşılamıyor)'**
  String get connErrorConnectFailed;

  /// No description provided for @callStatusRinging.
  ///
  /// In tr, this message translates to:
  /// **'Çalıyor'**
  String get callStatusRinging;

  /// No description provided for @callStatusAnswered.
  ///
  /// In tr, this message translates to:
  /// **'Cevaplandı'**
  String get callStatusAnswered;

  /// No description provided for @callStatusMissed.
  ///
  /// In tr, this message translates to:
  /// **'Cevapsız'**
  String get callStatusMissed;

  /// No description provided for @callStatusRejected.
  ///
  /// In tr, this message translates to:
  /// **'Reddedildi'**
  String get callStatusRejected;

  /// No description provided for @callStatusEnded.
  ///
  /// In tr, this message translates to:
  /// **'Sonlandı'**
  String get callStatusEnded;

  /// No description provided for @callStatusFailed.
  ///
  /// In tr, this message translates to:
  /// **'Gönderilemedi'**
  String get callStatusFailed;

  /// No description provided for @callUnknownNumber.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmeyen numara'**
  String get callUnknownNumber;

  /// No description provided for @callsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz gelen arama yok'**
  String get callsEmpty;

  /// No description provided for @callsSelectedCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} seçili'**
  String callsSelectedCount(int count);

  /// No description provided for @callsDeleteSelected.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen aramaları sil'**
  String get callsDeleteSelected;

  /// No description provided for @callsDeleteConfirmBody.
  ///
  /// In tr, this message translates to:
  /// **'{groups} kişiye ait {count} arama kalıcı olarak silinecek.'**
  String callsDeleteConfirmBody(int groups, int count);

  /// No description provided for @callsDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen aramalar silindi'**
  String get callsDeleted;

  /// No description provided for @callsCallCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} arama'**
  String callsCallCount(int count);

  /// No description provided for @callsRejected.
  ///
  /// In tr, this message translates to:
  /// **'Arama reddedildi'**
  String get callsRejected;

  /// No description provided for @callsSelectMode.
  ///
  /// In tr, this message translates to:
  /// **'Aramaları seç'**
  String get callsSelectMode;

  /// No description provided for @callsDeleteOne.
  ///
  /// In tr, this message translates to:
  /// **'{count} arama kalıcı olarak silinecek.'**
  String callsDeleteOne(int count);

  /// No description provided for @smsStatusReceived.
  ///
  /// In tr, this message translates to:
  /// **'Alındı'**
  String get smsStatusReceived;

  /// No description provided for @smsStatusSent.
  ///
  /// In tr, this message translates to:
  /// **'Gönderildi'**
  String get smsStatusSent;

  /// No description provided for @smsStatusDelivered.
  ///
  /// In tr, this message translates to:
  /// **'İletildi'**
  String get smsStatusDelivered;

  /// No description provided for @smsStatusSending.
  ///
  /// In tr, this message translates to:
  /// **'Gönderiliyor'**
  String get smsStatusSending;

  /// No description provided for @smsStatusFailed.
  ///
  /// In tr, this message translates to:
  /// **'Gönderilemedi'**
  String get smsStatusFailed;

  /// No description provided for @smsUnknownSender.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmeyen gönderen'**
  String get smsUnknownSender;

  /// No description provided for @smsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz mesaj yok'**
  String get smsEmpty;

  /// No description provided for @smsSelectedCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} seçili'**
  String smsSelectedCount(int count);

  /// No description provided for @smsDeleteSelected.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen konuşmaları sil'**
  String get smsDeleteSelected;

  /// No description provided for @smsDeleteConfirmBody.
  ///
  /// In tr, this message translates to:
  /// **'{count} konuşma ve tüm mesajları kalıcı olarak silinecek.'**
  String smsDeleteConfirmBody(int count);

  /// No description provided for @smsDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen konuşmalar silindi'**
  String get smsDeleted;

  /// No description provided for @smsSelectMode.
  ///
  /// In tr, this message translates to:
  /// **'Mesajları seç'**
  String get smsSelectMode;

  /// No description provided for @smsReplyHint.
  ///
  /// In tr, this message translates to:
  /// **'Yanıtınızı yazın...'**
  String get smsReplyHint;

  /// No description provided for @runTestsCallLabel.
  ///
  /// In tr, this message translates to:
  /// **'MirrorLine+ Test Araması'**
  String get runTestsCallLabel;

  /// No description provided for @runTestsSmsBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu, MirrorLine+ tanılamasından gelen bir test SMS\'idir.'**
  String get runTestsSmsBody;

  /// No description provided for @runTestsNotificationApp.
  ///
  /// In tr, this message translates to:
  /// **'MirrorLine+ Testi'**
  String get runTestsNotificationApp;

  /// No description provided for @runTestsNotificationTitle.
  ///
  /// In tr, this message translates to:
  /// **'Test Bildirimi'**
  String get runTestsNotificationTitle;

  /// No description provided for @runTestsNotificationBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu, MirrorLine+ tanılamasından gelen bir test bildirimidir.'**
  String get runTestsNotificationBody;

  /// No description provided for @notificationsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz bildirim yok'**
  String get notificationsEmpty;

  /// No description provided for @notificationsSelectedCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} seçili'**
  String notificationsSelectedCount(int count);

  /// No description provided for @notificationsClearAll.
  ///
  /// In tr, this message translates to:
  /// **'Tümünü temizle'**
  String get notificationsClearAll;

  /// No description provided for @historyClearCalls.
  ///
  /// In tr, this message translates to:
  /// **'{count} arama kaydı silinecek. Devam eden aramalar korunur.'**
  String historyClearCalls(int count);

  /// No description provided for @historyClearSms.
  ///
  /// In tr, this message translates to:
  /// **'{count} SMS silinecek. Gönderilmekte olan mesajlar korunur.'**
  String historyClearSms(int count);

  /// No description provided for @historySourceScope.
  ///
  /// In tr, this message translates to:
  /// **'Bu işlem bağlı cihazlardaki MirrorLine+ kopyalarını da siler. Telefonun kendi kayıtları korunur.'**
  String get historySourceScope;

  /// No description provided for @historyLocalScope.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca bu cihazdaki MirrorLine+ geçmişi temizlenir.'**
  String get historyLocalScope;

  /// No description provided for @notificationsSourceScope.
  ///
  /// In tr, this message translates to:
  /// **'Bu kayıtlar bağlı cihazlardaki MirrorLine+ listelerinden de silinir.'**
  String get notificationsSourceScope;

  /// No description provided for @notificationsLocalScope.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca bu cihazdaki MirrorLine+ kayıtları silinir.'**
  String get notificationsLocalScope;

  /// No description provided for @notificationsDeleteSelected.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen bildirimleri sil'**
  String get notificationsDeleteSelected;

  /// No description provided for @notificationsDeleteConfirmBody.
  ///
  /// In tr, this message translates to:
  /// **'{count} bildirim kalıcı olarak silinecek.'**
  String notificationsDeleteConfirmBody(int count);

  /// No description provided for @notificationsDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen bildirimler silindi'**
  String get notificationsDeleted;

  /// No description provided for @notificationsEventCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} bildirim'**
  String notificationsEventCount(int count);

  /// No description provided for @notificationsSelectMode.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimleri seç'**
  String get notificationsSelectMode;

  /// No description provided for @notificationsDeleteOne.
  ///
  /// In tr, this message translates to:
  /// **'{count} bildirim kalıcı olarak silinecek.'**
  String notificationsDeleteOne(int count);

  /// No description provided for @commonDelete.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get commonDelete;

  /// No description provided for @commonReset.
  ///
  /// In tr, this message translates to:
  /// **'Sıfırla'**
  String get commonReset;

  /// No description provided for @commonCancel.
  ///
  /// In tr, this message translates to:
  /// **'İptal'**
  String get commonCancel;

  /// No description provided for @commonError.
  ///
  /// In tr, this message translates to:
  /// **'Hata: {error}'**
  String commonError(String error);

  /// No description provided for @commonSelect.
  ///
  /// In tr, this message translates to:
  /// **'Seç'**
  String get commonSelect;

  /// No description provided for @commonDeleteSelected.
  ///
  /// In tr, this message translates to:
  /// **'Seçilenleri sil'**
  String get commonDeleteSelected;

  /// No description provided for @commonToday.
  ///
  /// In tr, this message translates to:
  /// **'Bugün'**
  String get commonToday;

  /// No description provided for @commonYesterday.
  ///
  /// In tr, this message translates to:
  /// **'Dün'**
  String get commonYesterday;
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
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
