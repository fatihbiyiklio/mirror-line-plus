// Flutter 3.50 still generates GlobalMaterialLocalizations for the SDK delegates.
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get historyDeleteError => 'Kayıtlar silinemedi. Lütfen tekrar dene.';

  @override
  String get sharedTitle => 'Doğrudan paylaşımlı sesi kullan';

  @override
  String get sharedHint =>
      'Özel yönlendirmede ses kesiliyorsa aç. Sonraki aramalarda bu telefonun mikrofonu ve ahizesi de açık kalabilir. Kapalıyken önce özel yönlendirme denenir.';

  @override
  String get setupHeader => 'İzinler ve kurulum rehberi';

  @override
  String get setupCheck => 'İzinleri kontrol et';

  @override
  String get setupHint =>
      'Eksik bir izne dokunarak Android’den izin iste. Ayarlardan döndüğünde liste yenilenir.';

  @override
  String get setupGuide => 'Rehbere devam et';

  @override
  String get setupFinish => 'Bitir';

  @override
  String get setupOptional => 'Diğer özellikler';

  @override
  String get setupAlerts => 'Arama ve hizmet bildirimleri';

  @override
  String get setupPhone => 'Telefon, arama kaydı ve yanıtlama';

  @override
  String get setupLan => 'Yerel ağ ve yakındaki cihazlar';

  @override
  String get setupSms => 'SMS alma, okuma ve gönderme';

  @override
  String get setupMic => 'Görüşme mikrofonu';

  @override
  String get setupCamera => 'QR taramak için kamera';

  @override
  String get setupContacts => 'Kişi adları için rehber erişimi';

  @override
  String get setupListener => 'Diğer uygulamaların bildirimlerine erişim';

  @override
  String get setupBattery => 'Arka planda çalışmak için pil istisnası';

  @override
  String get setupAlarms => 'Yeniden bağlantı için kesin alarmlar';

  @override
  String get setupMiuiConfirm =>
      'Xiaomi izinlerini sistem ayarlarında kontrol ettim';

  @override
  String get setupBootManualTitle =>
      'Android 12’de yeniden başlatınca Shizuku’yu aç';

  @override
  String get setupBootManual =>
      'Android 12’de bir yeniden başlatma sonrasında Shizuku’yu güvenilir Wi-Fi ağında yeniden başlatmak gerekebilir. Kablosuz hata ayıklamayı yalnızca kendi güvendiğin ağda kullan.';

  @override
  String get setupSourceAudioGranted =>
      'Shizuku hizmetinin sistem ses izni mevcut; gerçek RX ve TX yolları görüşme sırasında doğrulanacak.';

  @override
  String get setupSourceAudioDenied =>
      'Shizuku hizmetinin sistem ses izni doğrulanamadı. Android izin vermedikçe ses aktarımı başlamaz; arama bildirimi ve diğer işlevler kullanılabilir.';

  @override
  String get setupLegacyAudio =>
      'Android 12: çift yönlü ses için cihazın eski telefon hattı ses yolu ve Shizuku hizmetinin sistem izni gerekir. Bu deneysel paylaşımlı modda SIM telefonunun mikrofonu ve ahizesi açık kalabilir. İki ses yolu doğrulanamazsa aktarım başlamaz.';

  @override
  String get setupVoiceUnsupported =>
      'Bu cihazın Android sistemi SIM görüşme sesini aktarmak için gereken sistem API’sini sunmuyor. Aramalar, SMS ve bildirimler çalışmaya devam edebilir; çift yönlü görüşme sesi aktarılamaz.';

  @override
  String get setupReviewMissing => 'Eksik izinleri tamamla';

  @override
  String get setupMiuiTitle => 'Xiaomi / Redmi / POCO arama ekranı izinleri';

  @override
  String get setupMiuiHint =>
      'Uygulama bilgileri → Diğer izinler: Kilit ekranında göster, arka planda yeni pencere aç ve açılır pencereleri göster seçeneklerini aç. Bildirimler → Aramalar kanalında kilit ekranı ve açılır bildirimleri aç. Otomatik başlatmayı aç, pil tasarrufunda Kısıtlama yok seç. MIUI bu izinleri ayrı yönetir; MirrorLine+ bunları otomatik veremez.';

  @override
  String get setupRing => 'Arama kanalında açılır bildirimler';

  @override
  String get setupInfo => 'Uygulama bilgilerini aç';

  @override
  String get setupError =>
      'İşlem tamamlanamadı. Android ayarlarından izinleri kontrol et.';

  @override
  String get setupMissing => 'Eksik';

  @override
  String get setupReady => 'Hazır';

  @override
  String get setupRefresh => 'Tekrar kontrol et';

  @override
  String get setupWireless => 'Bilgisayarsız Shizuku kurulumu';

  @override
  String get setupInstalled => 'Shizuku kurulu';

  @override
  String get setupRunning => 'Shizuku çalışıyor';

  @override
  String get setupGrant => 'MirrorLine+ için Shizuku izni';

  @override
  String get setupInstall => 'Shizuku’yu indir';

  @override
  String get setupOpen => 'Shizuku’yu aç';

  @override
  String get setupAbout => 'Telefon hakkında';

  @override
  String get setupDev => 'Geliştirici seçeneklerini aç';

  @override
  String get setupAuth => 'Shizuku’dan izin iste';

  @override
  String get setupWifiTitle => 'Güvendiğin bir Wi-Fi ağına bağlan';

  @override
  String get setupWifi =>
      'Yalnızca SIM kartlı telefonda Shizuku’yu kur ve bildirimlerine izin ver. Çalışıyorsa doğrudan izin adımına geç.';

  @override
  String get setupDebugTitle => 'Kablosuz hata ayıklamayı aç';

  @override
  String get setupDebug =>
      'Samsung’da Ayarlar → Telefon hakkında → Yazılım bilgileri → Yapım numarası’na 7 kez dokun. Ayarlar’a dönüp Geliştirici seçenekleri → Kablosuz hata ayıklama’yı aç. Shizuku isterse USB hata ayıklamayı da etkinleştir. Kablo gerekmez.';

  @override
  String get setupCodeTitle => 'Shizuku’yu bu telefonla eşleştir';

  @override
  String get setupCode =>
      'Shizuku’da Kablosuz hata ayıklama ile başlat → Eşleştirme’ye dokun. Android’de Kablosuz hata ayıklama satırına, ardından Eşleştirme koduyla cihaz eşleştir’e dokun. Altı haneli kodu yalnızca Shizuku bildirimine yaz. Bu kod iki telefonu eşleştirmez.';

  @override
  String get setupStartTitle => 'Hizmeti başlat ve izin ver';

  @override
  String get setupStart =>
      'Shizuku’da kablosuz hata ayıklama bölümünden Başlat’a dokun. Çalıştığını gördüğünde buraya dönüp MirrorLine+’a izin ver. Kodla eşleştirmeyi genellikle bir kez yaparsın.';

  @override
  String get setupBoot => 'Shizuku açılış ayarı ve sistem izni';

  @override
  String get setupBootHint =>
      'Bu ayar tek başına ses bağlantısı kurmaz. Açılıştan sonra “Shizuku çalışıyor” ve erişim iznini kontrol et. Hazır değilse aynı güvenilir Wi-Fi’da önce Shizuku → Başlat’ı dene. Android’de Kablosuz hata ayıklama → Eşleştirilen cihazlar listesinde Shizuku yoksa yeni kodla eşleştir.';

  @override
  String get setupBootTitle => 'Yeniden başlatınca otomatik bağlan';

  @override
  String get setupBootGuide =>
      'Android 13 ve üstünde Shizuku 13.6 veya yenisini kullan. Android sorarsa yalnızca kendi özel ağında “Bu ağda her zaman izin ver”i seç. Shizuku’da kablosuz yöntemle bir kez başlat. Shizuku → Ayarlar → Başlangıç → Açılışta başlat seçeneğini kontrol et. Bazı sürümlerde adında “root” yazar. Telefon açılınca kilidi aç ve aynı Wi-Fi’a bağlan. MirrorLine+ hizmeti bekler, hazır olunca kendiliğinden bağlanır. Uyarı kalırsa bildirime dokunup Shizuku’da Başlat’ı seç. Bu özellik kablosuz hata ayıklamayı yeniden açabilir ve hata ayıklama yetkilerinin süresini uzatabilir.';

  @override
  String get setupSourcePair =>
      'İki telefonu aynı Wi-Fi ağına bağla. QR Göster’i seç, diğer telefonda QR Tara ile eşleşmeyi onayla. Ayarlar → Sesler ve telefon kontrolü → Eşleşen telefondan yanıtla ve konuş’u aç. Dışarı çıkmadan Shizuku’nun çalıştığını kontrol et. Bu telefonda Mobil Erişim Noktası’nı açıp diğer telefonu o ağa bağla. Yeniden QR okutman gerekmez.';

  @override
  String get setupHandsetPair =>
      'Shizuku yalnızca SIM kartlı telefonda gerekir. Aynı Wi-Fi ağında QR Tara ile SIM kartlı telefondaki kodu bir kez okut. Eşleşmeyi onayla ve SIM kartlı telefonda ses aktarımını aç. Dışarıda bu telefonu SIM kartlı telefonun Mobil Erişim Noktası’na bağla. Otomatik yeniden bağlanmayı açabilirsin.';

  @override
  String get setupPaired =>
      'Telefonlar zaten eşleştirilmiş. Yeniden QR okutman gerekmiyor.';

  @override
  String get setupControls =>
      'Kilit ekranında Yanıtla veya Reddet’e dokun. Kilit açıkken Android üstte bir bildirim gösterebilir. Yanıtladıktan sonra mikrofonu susturabilir, hoparlöre geçebilir ve aramayı bitirebilirsin.';

  @override
  String get setupControlsTitle => 'Kilit ekranından yanıtla';

  @override
  String get setupLast => 'Görüşme aktarımını etkinleştir';

  @override
  String get setupExisting =>
      'Ayarlar → Sesler ve telefon kontrolü altında Eşleşen telefondan yanıtla ve konuş seçeneğini kontrol et. Aktarım yalnızca eşleşen cihazdan yanıtladığın SIM aramalarında başlar.';

  @override
  String get setupBack => 'İzinlere dön';

  @override
  String get setupLater => 'Daha sonra';

  @override
  String get setupRemaining =>
      'Bazı izinler eksik. İlgili özellikler izin verilene kadar çalışmayabilir.';

  @override
  String get liveTitle => 'Sesler ve telefon kontrolü';

  @override
  String get liveCallSound => 'Arama zil sesi';

  @override
  String get liveSmsSound => 'SMS sesi';

  @override
  String get liveAppSound => 'Uygulama bildirim sesi';

  @override
  String get liveSoundHint =>
      'Android ayarlarında Ses seçeneğine dokunun. Bu ayarlar yalnızca bu telefondaki MirrorLine+ bildirimlerini etkiler.';

  @override
  String get liveAllowAnswer => 'Eşleşen telefondan yanıtla ve konuş';

  @override
  String get voicePrepare => 'Mikrofonu ve bildirimleri hazırla';

  @override
  String get voiceReady => 'Kilit ekranından yanıtlamak için izinler hazır.';

  @override
  String get liveAllowReply => 'Eşleşen telefondan mesaj yanıtlama';

  @override
  String get liveReplyInfo =>
      'Yalnızca izlenen uygulamaların Yanıtla seçeneği olan etkin bildirimleri için.';

  @override
  String get liveAudioInfo =>
      'Yanıtladığında bu telefonun ahizesini ve mikrofonunu kullanırsın. Görüşme ekranından mikrofonu kapatabilir veya hoparlöre geçebilirsin.';

  @override
  String get liveSourceInfo =>
      'Özel ses yönlendirmesi kurulamazsa çift yönlü paylaşımlı ses devreye girer. Bu telefonun ahizesi ve mikrofonu açık kalabilir. Diğer telefonu sessize almak bu mikrofonu kapatmaz. Aktarım durursa arama bu telefonda sürebilir.';

  @override
  String get voiceFullScreen => 'Tam ekran arama izni';

  @override
  String get voiceFullScreenHint =>
      'Kilit ekranında gelen aramaları tam ekran görmek için Android ayarlarında MirrorLine+’a izin ver.';

  @override
  String get liveAnswer => 'Yanıtla ve konuş';

  @override
  String get liveReply => 'Yanıtla';

  @override
  String get liveSend => 'Gönder';

  @override
  String get liveSubmitted => 'Yanıt kaynak uygulamaya iletildi.';

  @override
  String get liveAnswerSent => 'Şifreli ses bağlantısı kuruluyor…';

  @override
  String get liveFailed =>
      'İşlem kullanılamıyor. Kaynak telefonda aramanın veya bildirimin hâlâ etkin olduğunu ve izinleri kontrol edin.';

  @override
  String get liveDisabled =>
      'SIM kartlı telefonda Ayarlar → Sesler ve telefon kontrolü bölümünden bu işleme izin verin.';

  @override
  String get liveOffline => 'Telefonlar bağlı değil. İşlem sıraya alınmadı.';

  @override
  String get liveUnknown =>
      'Sonuç doğrulanamadı. Tekrar denemeden önce kaynak telefondan kontrol edin.';

  @override
  String get liveWa => 'WhatsApp aramaları';

  @override
  String get liveWaGuide =>
      'SIM’siz telefonda WhatsApp’ı açın. Kurulumda ⋮ menüsünden yardımcı cihaz olarak bağlanmayı seçin. WhatsApp hesabınızın olduğu telefonda Bağlı cihazlar → Cihaz bağla ile WhatsApp’ın QR kodunu okutun. Aramayı SIM’siz telefonda doğrudan WhatsApp’ta yanıtlayın.';

  @override
  String get liveSettingsError =>
      'Ayar açılamadı. Android uygulama ayarlarını kontrol edin.';

  @override
  String get liveOkay => 'Tamam';

  @override
  String get appTitle => 'MirrorLine+';

  @override
  String get splashTagline => 'İki telefon, uçtan uca şifreli bağlantı';

  @override
  String get navHome => 'Akış';

  @override
  String get navCalls => 'Aramalar';

  @override
  String get navSms => 'SMS';

  @override
  String get navNotifications => 'Bildirimler';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get homeFeedEmpty => 'Henüz etkinlik yok';

  @override
  String get roleTitle => 'Rol Seçimi';

  @override
  String get rolePrompt => 'Bu telefon hangi rolde çalışsın?';

  @override
  String get roleHint => 'Rolü daha sonra Ayarlar’dan değiştirebilirsin.';

  @override
  String get roleMain => 'SIM’siz telefon';

  @override
  String get roleMainDesc =>
      'Bu telefonda gelen aramaları yanıtlayıp konuşabilir, SMS ve bildirimlere yanıt verebilirsin.';

  @override
  String get roleSource => 'SIM kartlı telefon';

  @override
  String get roleSourceDesc =>
      'SIM kart bu telefonda. Aramaları, mesajları ve seçtiğin bildirimleri eşleşen telefona iletir.';

  @override
  String get roleMainSelected => 'SIM’siz telefon seçildi';

  @override
  String get roleSourceSelected => 'SIM kartlı telefon seçildi';

  @override
  String get batteryDialogTitle => 'Arka planda güvenilir çalışma';

  @override
  String get batteryDialogBody =>
      'Bu cihaz \"Diğer Telefon\" olduğu için arama/SMS eventlerini yakalayabilmesi adına ekran kapalıyken de sürekli çalışmalı. Bunun için Android\'in pil optimizasyonundan bu uygulamayı hariç tutmanız gerekiyor.\n\nNot: bu, normalden biraz daha fazla pil tüketimi anlamına gelir -- bağlantıyı canlı tutmanın bilinçli bir bedeli. İstemezseniz daha sonra Ayarlar\'dan da açabilirsiniz.';

  @override
  String get later => 'Daha Sonra';

  @override
  String get setupNow => 'Şimdi Ayarla';

  @override
  String get pairingTitle => 'Cihaz Eşleştir';

  @override
  String get pairingShowQr => 'QR Göster';

  @override
  String get pairingScanQr => 'QR Tara';

  @override
  String get pairingSelectRoleFirst => 'Önce rol seçimi yapmalısınız.';

  @override
  String get pairingSelectRoleButton => 'Rol Seç';

  @override
  String get pairingOtherScanHint => 'Diğer telefon bu QR kodu taratsın.';

  @override
  String get pairingRequestReceived => 'Eşleşme isteği alındı!';

  @override
  String get verificationCodeLabel => 'DOĞRULAMA KODU';

  @override
  String get pairingCodeMatch => 'Kod her iki cihazda aynı olmalı.';

  @override
  String pairingWaiting(String device) {
    return '$device ile eşleşme bekleniyor...';
  }

  @override
  String get pairingCancel => 'İptal';

  @override
  String get pairingRetry => 'Tekrar Dene';

  @override
  String get pairingScanPrompt => 'Diğer cihazın QR kodunu tarayın';

  @override
  String get pairingStartScan => 'Taramayı Başlat';

  @override
  String get pairingRequestTitle => 'Eşleşme İsteği';

  @override
  String pairingRequestFrom(String device) {
    return '$device cihazı ile eşleşmek istiyor.';
  }

  @override
  String get pairingReject => 'Reddet';

  @override
  String get pairingConfirm => 'Onayla';

  @override
  String get pairingConfirmTitle => 'Eşleşmeyi Onayla';

  @override
  String pairingConfirmBody(String device) {
    return '$device cihazı ile eşleşeceksiniz.';
  }

  @override
  String pairingPairedWith(String device) {
    return '$device ile eşleştirildi!';
  }

  @override
  String get pairingInvalidQr => 'Geçersiz QR kod formatı';

  @override
  String get pairingUnknownDevice => 'Bilinmeyen Cihaz';

  @override
  String get pairingErrorConnectionFailed =>
      'Diğer telefona ulaşılamadı. İki telefonu aynı Wi-Fi ağına bağlayın. VPN ve misafir ağı ayarlarını kontrol edin. Diğer telefonda QR ekranını açık tutup güncel kodu tekrar okutun.';

  @override
  String get pairingLanPermission =>
      'İki telefonun da yerel ağa erişmesi gerekiyor. MirrorLine+ için Yakındaki cihazlar iznini açıp tekrar deneyin.';

  @override
  String get pairingLanUnavailable =>
      'Yerel ağ adresi bulunamadı. Wi-Fi ağına bağlanıp tekrar deneyin.';

  @override
  String get pairingListenerUnavailable =>
      'Bu telefon eşleşme isteklerini dinlemiyor. Tekrar deneyin veya diğer telefondaki kodu okutun.';

  @override
  String get pairingErrorRejectedOrTimedOut =>
      'Eşleşme reddedildi veya zaman aşımına uğradı.';

  @override
  String get pairingErrorHandshake => 'Eşleşme hatası';

  @override
  String get pairingErrorRejected => 'Eşleşme reddedildi.';

  @override
  String get pairingErrorAckTimeout =>
      'Eşleşme tamamlanamadı (karşı taraftan onay gelmedi). Tekrar deneyin.';

  @override
  String get settingsThisDevice => 'Bu Cihaz';

  @override
  String get settingsNoDeviceInfo =>
      'Henüz cihaz bilgisi oluşturulmadı. Rol seçin.';

  @override
  String get settingsPairedDevice => 'Bağlı Cihaz';

  @override
  String get settingsNotPairedHint =>
      'Henüz eşleşmediniz. Karşı cihaza taratmak için:';

  @override
  String get settingsConnectionDiag => 'Bağlantı Teşhisi';

  @override
  String get settingsLocalIp => 'Bu cihaz IP';

  @override
  String get settingsPeerIp => 'Eş cihaz IP';

  @override
  String get settingsServer => 'Sunucu';

  @override
  String settingsServerRunning(int port) {
    return 'çalışıyor (port $port)';
  }

  @override
  String get settingsServerStopped => 'kapalı';

  @override
  String get settingsLastBeacon => 'Son beacon';

  @override
  String get settingsNoBeacon => 'henüz yok';

  @override
  String get settingsConnectAttempts => 'Deneme sayısı';

  @override
  String get settingsPairedDevices => 'Eşleşmiş Cihazlar';

  @override
  String get settingsNoPairedDevices => 'Henüz eşleşmiş cihaz yok.';

  @override
  String get settingsPort => 'Port';

  @override
  String get settingsIpLabel => 'IP';

  @override
  String get settingsPublicKeyLabel => 'Public Key';

  @override
  String get settingsRoleLabel => 'Rol';

  @override
  String get settingsCounterpartSuffix => ' (karşı)';

  @override
  String get settingsIpUnknown => 'belirlenemedi';

  @override
  String get settingsForceReconnect => 'Yeniden Bağlan';

  @override
  String get settingsForceConnectTitle => 'Bağlanıyor...';

  @override
  String get settingsForceConnectNoPeer => 'Eşleştirilmiş cihaz yok';

  @override
  String get settingsForceConnectDone => 'Bağlandı';

  @override
  String get settingsForceConnectFailed => 'Bağlanamadı';

  @override
  String get settingsForceConnectClose => 'Kapat';

  @override
  String get settingsPairDevice => 'Cihaz Eşleştir';

  @override
  String get settingsChangeRole => 'Rol Değiştir';

  @override
  String get settingsSystem => 'Sistem';

  @override
  String get settingsRemoveBatteryOpt => 'Pil optimizasyonunu kaldır';

  @override
  String get settingsRemoveBatteryOptDesc =>
      'Uygulamanın arka planda güvenilir çalışması için';

  @override
  String get settingsBatteryOpened => 'Pil ayarları açıldı';

  @override
  String get settingsNotifAccess => 'Bildirim erişimi';

  @override
  String get settingsNotifAccessDesc =>
      'Diğer telefondan bildirimleri yansıtmak için gerekli';

  @override
  String get settingsWatchedApps => 'İzlenen uygulamalar';

  @override
  String get settingsWatchedAppsDesc =>
      'Bildirimleri yansıtılacak uygulamaları seç';

  @override
  String get watchedAppsTitle => 'İzlenen uygulamalar';

  @override
  String get watchedAppsSearchHint => 'Uygulama ara...';

  @override
  String get settingsRunTests => 'Testleri çalıştır';

  @override
  String get settingsRunTestsDesc =>
      'Eşleşen cihaza sahte arama, SMS ve bildirim gönder';

  @override
  String get runTestsTitle => 'Testleri çalıştır';

  @override
  String get runTestsButton => 'Testleri çalıştır';

  @override
  String get runTestsEmpty => 'Henüz test çalıştırılmadı';

  @override
  String get runTestsSent => 'Gönderildi';

  @override
  String get runTestsQueued => 'Sıraya alındı';

  @override
  String get runTestsCallType => 'Test araması';

  @override
  String get runTestsSmsType => 'Test SMS\'i';

  @override
  String get runTestsNotificationType => 'Test bildirimi';

  @override
  String get runTestsNotConnected =>
      'Testleri çalıştırmak için eşleşmiş bir cihaza bağlı olmalısınız';

  @override
  String get settingsKeepPermissions => 'Kullanılmıyorsa izinleri kaldırma';

  @override
  String get settingsKeepPermissionsDesc =>
      'Uygulama Bilgisi\'nde \"Kullanılmıyorsa izinleri kaldır\" (HyperOS\'ta \"Uygulama kullanılmıyorsa\") seçeneğini kapatın — açık kalırsa Android birkaç ay sonra SMS/arama izinlerini geri alabilir';

  @override
  String get settingsAutoStart => 'Arka planda otomatik başlatma izni';

  @override
  String get settingsAutoStartKnown =>
      'Bu cihazın üreticisi (Xiaomi/Huawei/OPPO/Vivo/Samsung vb.) kendi ek arka plan kısıtlamasını uygulayabilir — uygulamayı buradan izinli listesine ekleyin';

  @override
  String get settingsAutoStartFallback =>
      'Üretici ayarları bulunamadıysa Uygulama Bilgisi açılır';

  @override
  String get settingsBatterySaver => 'Pil tasarrufu istisnası';

  @override
  String get settingsBatterySaverDesc =>
      'Bu cihazın üreticisi (HyperOS/MIUI) ayrı bir pil tasarrufu listesi kullanır — bağlantının ekran kapalıyken kopmaması için burada da \"Kısıtlama yok\" seçin';

  @override
  String get settingsResetDevice => 'Cihazı sıfırla';

  @override
  String get settingsResetDesc => 'Tüm verileri sil ve yeni QR oluştur';

  @override
  String get settingsResetConfirmTitle => 'Cihazı sıfırla';

  @override
  String get settingsResetConfirmBody =>
      'Tüm eşleştirme bilgileri, arama ve SMS geçmişi silinecek. Yeni QR oluşturulacak.';

  @override
  String get settingsResetDone => 'Cihaz sıfırlandı';

  @override
  String get settingsDangerZone => 'Tehlikeli Bölge';

  @override
  String get settingsLanguage => 'Dil';

  @override
  String get settingsLanguageSystem => 'Sistem dili';

  @override
  String get connStatusConnected => 'Bağlı';

  @override
  String get connStatusDisconnected => 'Bağlı değil';

  @override
  String get connStatusConnecting => 'Bağlanıyor...';

  @override
  String get connBannerOffline =>
      'Eşleşen telefon aranıyor. Aynı Wi-Fi ağını veya SIM kartlı telefonun Mobil Erişim Noktası’nı kullan.';

  @override
  String get connErrorServerStartFailed => 'Sunucu başlatılamadı';

  @override
  String get connErrorPeerIpUnknown =>
      'Eş cihaz IP bilinmiyor (beacon bekleniyor)';

  @override
  String get connErrorConnectFailed =>
      'Bağlantı başarısız (sunucu kapalı veya ulaşılamıyor)';

  @override
  String get callStatusRinging => 'Çalıyor';

  @override
  String get callStatusAnswered => 'Cevaplandı';

  @override
  String get callStatusMissed => 'Cevapsız';

  @override
  String get callStatusRejected => 'Reddedildi';

  @override
  String get callStatusEnded => 'Sonlandı';

  @override
  String get callStatusFailed => 'Gönderilemedi';

  @override
  String get callUnknownNumber => 'Bilinmeyen numara';

  @override
  String get callsEmpty => 'Henüz gelen arama yok';

  @override
  String callsSelectedCount(int count) {
    return '$count seçili';
  }

  @override
  String get callsDeleteSelected => 'Seçilen aramaları sil';

  @override
  String callsDeleteConfirmBody(int groups, int count) {
    return '$groups kişiye ait $count arama kalıcı olarak silinecek.';
  }

  @override
  String get callsDeleted => 'Seçilen aramalar silindi';

  @override
  String callsCallCount(int count) {
    return '$count arama';
  }

  @override
  String get callsRejected => 'Arama reddedildi';

  @override
  String get callsSelectMode => 'Aramaları seç';

  @override
  String callsDeleteOne(int count) {
    return '$count arama kalıcı olarak silinecek.';
  }

  @override
  String get smsStatusReceived => 'Alındı';

  @override
  String get smsStatusSent => 'Gönderildi';

  @override
  String get smsStatusDelivered => 'İletildi';

  @override
  String get smsStatusSending => 'Gönderiliyor';

  @override
  String get smsStatusFailed => 'Gönderilemedi';

  @override
  String get smsUnknownSender => 'Bilinmeyen gönderen';

  @override
  String get smsEmpty => 'Henüz mesaj yok';

  @override
  String smsSelectedCount(int count) {
    return '$count seçili';
  }

  @override
  String get smsDeleteSelected => 'Seçilen konuşmaları sil';

  @override
  String smsDeleteConfirmBody(int count) {
    return '$count konuşma ve tüm mesajları kalıcı olarak silinecek.';
  }

  @override
  String get smsDeleted => 'Seçilen konuşmalar silindi';

  @override
  String get smsSelectMode => 'Mesajları seç';

  @override
  String get smsReplyHint => 'Yanıtınızı yazın...';

  @override
  String get runTestsCallLabel => 'MirrorLine+ Test Araması';

  @override
  String get runTestsSmsBody =>
      'Bu, MirrorLine+ tanılamasından gelen bir test SMS\'idir.';

  @override
  String get runTestsNotificationApp => 'MirrorLine+ Testi';

  @override
  String get runTestsNotificationTitle => 'Test Bildirimi';

  @override
  String get runTestsNotificationBody =>
      'Bu, MirrorLine+ tanılamasından gelen bir test bildirimidir.';

  @override
  String get notificationsEmpty => 'Henüz bildirim yok';

  @override
  String notificationsSelectedCount(int count) {
    return '$count seçili';
  }

  @override
  String get notificationsClearAll => 'Tümünü temizle';

  @override
  String historyClearCalls(int count) {
    return '$count arama kaydı silinecek. Devam eden aramalar korunur.';
  }

  @override
  String historyClearSms(int count) {
    return '$count SMS silinecek. Gönderilmekte olan mesajlar korunur.';
  }

  @override
  String get historySourceScope =>
      'Bu işlem bağlı cihazlardaki MirrorLine+ kopyalarını da siler. Telefonun kendi kayıtları korunur.';

  @override
  String get historyLocalScope =>
      'Yalnızca bu cihazdaki MirrorLine+ geçmişi temizlenir.';

  @override
  String get notificationsSourceScope =>
      'Bu kayıtlar bağlı cihazlardaki MirrorLine+ listelerinden de silinir.';

  @override
  String get notificationsLocalScope =>
      'Yalnızca bu cihazdaki MirrorLine+ kayıtları silinir.';

  @override
  String get notificationsDeleteSelected => 'Seçilen bildirimleri sil';

  @override
  String notificationsDeleteConfirmBody(int count) {
    return '$count bildirim kalıcı olarak silinecek.';
  }

  @override
  String get notificationsDeleted => 'Seçilen bildirimler silindi';

  @override
  String notificationsEventCount(int count) {
    return '$count bildirim';
  }

  @override
  String get notificationsSelectMode => 'Bildirimleri seç';

  @override
  String notificationsDeleteOne(int count) {
    return '$count bildirim kalıcı olarak silinecek.';
  }

  @override
  String get commonDelete => 'Sil';

  @override
  String get commonReset => 'Sıfırla';

  @override
  String get commonCancel => 'İptal';

  @override
  String commonError(String error) {
    return 'Hata: $error';
  }

  @override
  String get commonSelect => 'Seç';

  @override
  String get commonDeleteSelected => 'Seçilenleri sil';

  @override
  String get commonToday => 'Bugün';

  @override
  String get commonYesterday => 'Dün';
}
