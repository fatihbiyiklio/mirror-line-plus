# MirrorLine+

> **iPhone geliştirme dalı** · Bu dalda SIM kartlı Android, iPhone’a doğrudan yerel ağ üzerinden bağlanır. Aşağıdaki 0.9.6 indirmeleri kararlı Android ve Windows sürümüne aittir. iPhone bağlantısı için bu daldaki Android kaynak kodu gerekir. Henüz TestFlight paketi yayımlanmadı.

### iPhone prototipi

1. Android’de SIM kartlı telefon rolünü seçin. İkinci bir Android veya bilgisayar gerekmez. Aynı Wi-Fi ağına bağlanın veya Android’in mobil erişim noktasını kullanın.
2. Android’de **Ayarlar → iPhone bağlantısı** bölümünden izinleri seçin. SMS izni doğrulama kodlarını da açar. Uygulama bildirimleri başlangıçta kapalıdır.
3. **QR kodu oluştur** seçeneğine dokunun. iPhone’da **QR Tara** ile kodu okutun. Altı karakter iki ekranda aynıysa Android’den onaylayın. Eşleşme bilgisi iPhone’un Anahtar Zinciri’nde tutulur.
4. Çağrıları denemek için Android’de Shizuku’yu yetkilendirin. iPhone’da mikrofon izni verin ve uygulamayı açık tutun. Paylaşımlı ses modunda Android’in mikrofonu ve ahizesi açık kalabilir.
5. Kilit ekranı denemesi için her iki uygulamada **Bluetooth ile uyandır** seçeneğini açın. Android’de **Yakındaki cihazlar**, iPhone’da Bluetooth ve bildirim erişimine izin verin. Android’de **iPhone bağlı** yazınca iPhone’u kilitleyin ve **Test uyarısı gönder** seçeneğine dokunun.
6. Ödünç iPhone’u geri vermeden önce eşleşmeyi iki cihazdan da kaldırın. Yanıt yetkileri ve görüşme sesi saklanmaz. Şifreli önbellek temizlendiğinde geçmiş Android’den tekrar alınır.

Bluetooth özelliği varsayılan olarak kapalıdır. BLE üzerinden yalnızca kimliği doğrulanan bir sinyal gider. iPhone sinyali eşleşmiş Android telefona Wi-Fi üzerinden sorar ve yalnızca hâlâ çalan aramalar için CallKit’i açar. Mesaj ve bildirimlerin kilit ekranı uyarıları içerik göstermez. Telefonlar yakın olmalı ve yerel ağ bağlantısı sürmelidir. Uygulamayı zorla kapatmayın. [iOS arka plan kısıtları](https://developer.apple.com/documentation/technotes/tn3115-bluetooth-state-restoration-app-relaunch-rules) nedeniyle kilitliyken teslim garantisi yoktur. Prototip APNs veya harici sunucu kullanmaz. Gerçek cihazda çift yönlü ses, hotspot ve kilit ekranı denemeleri henüz yapılmadı. Windows ve iPhone ayrı oturumlar kullanır.

**Windows üzerinden deneme** · GitHub Actions cihaz derlemesindeki `iphone-device-unsigned` arşivi bir gün saklanır. İçindeki arm64 IPA kurulmadan önce kişisel bir Apple hesabıyla imzalanmalıdır. Windows’ta [Sideloadly](https://sideloadly.io/) gibi bir üçüncü taraf aracı kullanabilirsiniz. Hesap bilgilerinizi proje ekibiyle veya GitHub’la paylaşmayın. [Ücretsiz profil](https://developer.apple.com/help/account/basics/about-your-developer-account/) yedi gün geçerlidir. Kurulum ve imza yenileme internet gerektirir.

**Android deneme paketi** · Android klasöründe Gradle ile `:app:assembleRelease -PmirrorLineTrial=true -Ptarget-platform=android-arm64` çalıştırıldığında `io.github.fatihbiyiklio.mirrorlineplus` uygulama kimliğine sahip, yerel test anahtarıyla imzalı **MirrorLine+** üretilir. Eski `-PiphoneTrial=true` seçeneği aynı deneme paketini üretmeye devam eder. Aynı telefonda iki kaynak hizmetini eşzamanlı kullanmayın. Aktif sürümü kaldırmadan deneme boyunca geçici olarak durdurun.

**Geliştiriciler için** · `flutter pub get`, `flutter test test/iphone_test.dart` ve macOS’ta `flutter build ios --simulator --debug` komutlarıyla deneyebilirsiniz. CI’da kullanılan `ML_SIM_CHECK` yalnızca simülatörde örnek bir Anahtar Zinciri kaydı oluşturur, okur ve siler.

## Kararlı sürüm

**Tek SIM kartla iki Android telefon ve bir Windows bilgisayar.** SIM kartlı telefona gelen aramaları ikinci telefonunuzdan veya bilgisayarınızdan yanıtlayın. SMS gönderin, seçtiğiniz uygulamaların bildirimlerini görün ve desteklenen mesajlara cevap verin.

Cihazlar aynı Wi-Fi ağı veya SIM kartlı telefonun mobil erişim noktası üzerinden doğrudan haberleşir. MirrorLine için hesap ya da ayrı bir sunucu gerekmez.

[**0.9.6 kararlı sürümünü indir**](https://github.com/fatihbiyiklio/mirror-line-plus/releases/tag/0.9.6) · [Android ekranları](#android-ekranları) · [Windows ekranları](#windows-ekranları) · [Kurulum](#kurulum) · [Görüşme sesi](#görüşme-sesi) · [Sorun giderme](#sorun-giderme) · [Kaynak kod](#kaynak-kod)

## İndir

| Dosya | Kullanım |
| --- | --- |
| [Android 9+ · ARM64 APK](https://github.com/fatihbiyiklio/mirror-line-plus/releases/download/0.9.6/MirrorLine-Plus-0.9.6-android-arm64.apk) | Aynı APK’yı iki telefona da kurun. İlk açılışta her telefona ayrı rol verin. |
| [Windows x64 · ZIP](https://github.com/fatihbiyiklio/mirror-line-plus/releases/download/0.9.6/MirrorLine-Plus-0.9.6-windows-x64.zip) | Java 17 pakete dahildir. ZIP’in **tamamını** yazabildiğiniz bir klasöre çıkarın ve **MirrorLine Plus.cmd** dosyasını açın. |
| [SHA256SUMS.txt](https://github.com/fatihbiyiklio/mirror-line-plus/releases/download/0.9.6/SHA256SUMS.txt) | İndirdiğiniz dosyanın özetini PowerShell’de `Get-FileHash .\dosya-adı -Algorithm SHA256` ile karşılaştırabilirsiniz. |

> [!IMPORTANT]
> Android’de arama sesinin aktarılması cihazın ses altyapısına bağlıdır. Yalnızca kendi kontrolünüzdeki cihazlarla ve güvendiğiniz ağlarda kullanın. SMS paylaşımı tek kullanımlık doğrulama kodlarını da kapsar.

### Mevcut eşleşmeyi koruyarak güncelleme

**Uygulamayı kaldırmayın ve verileri temizlemeyin.** 0.9.6 sürümü MirrorLine Plus’a özel yayın anahtarıyla imzalanmıştır. Bu depodaki 0.9.4 ile aynı test sertifikasını kullanan önceki Plus kurulumlarından geçiş için Android’in [imza geçmişi desteği](https://source.android.com/docs/security/features/apksigning/v3) kullanılır.

1. Önce SIM kartlı telefonda, ardından ikinci telefonda APK’yı açıp **Güncelle**’yi seçin. Android imza uyuşmazlığı bildirirse kurulumu durdurun. Kaldırıp yeniden yüklemek yerel verileri siler.
2. Uygulamayı açıp bağlantıyı ve Shizuku durumunu kontrol edin. Mevcut eşleşmeyi kaldırmanız veya yeni QR kodu oluşturmanız gerekmez.
3. Windows uygulamasından sistem tepsisindeki **Çıkış** ile çıkın. Yeni ZIP’i ayrı klasöre çıkarıp **MirrorLine Plus.cmd** dosyasını açın. Windows eşleşmesi ve geçmişi uygulama klasörünün dışında saklanır.

APK, ARM64 işlemcili Android 9 ve üstünü hedefler. Android 13 ve üzeri önerilir. Sürümün imzası ve veri devri izni paket üzerinde doğrulandı. Fiziksel cihazda yerinde güncelleme henüz denenmedi. Geçişten sonra eski test imzalı APK’yı mevcut kurulumun üzerine yükleyemezsiniz.

### Xiaomi / Redmi / POCO (MIUI 14 ve HyperOS) gelen arama ekranı

SIM'siz Android 12 (API 31/32) telefonlarda yerel arama ekranı ve eşleşme arka plan hizmeti desteklenir. SIM kartlı cihazdaki görüşme **sesi aktarımı** Android 13'te eklenen sistem API'lerini kullanır. Android 12/12L için deneysel paylaşımlı ses yolu, yalnızca Shizuku hizmetine Android tarafından verilen gerekli sistem izni ve donanımın hem RX hem TX telefon hattı yönleri mevcutsa denenir. Gerçek iki yön doğrulanmadan ses aktarımı başlamaz; SIM telefonunun yerel mikrofonu ve ahizesi açık kalabilir. Android 12'de bu özellik cihazın ROM ve ses donanımına bağlıdır; tüm cihazlarla uyumlu olduğu henüz doğrulanmadı. WhatsApp gibi uygulamalardan iletilen bildirimler normal uygulama bildirimleri olarak kalır; SIM araması değildir.

- Her iki telefonda açılışta veya uygulamaya dönüldüğünde rolün gerekli izinleri yeniden denetlenir. Eksik izin varsa kurulum rehberi açılır; kullanıcı izni onaylamadan hazır sayılmaz. SIM'siz telefonda **Ayarlar → İzinler ve kurulum rehberi** üzerinden arama kanalı kontrolünü de açabilirsiniz.
- Xiaomi sistem ayarları → MirrorLine+ → Diğer izinler bölümünde kilit ekranında gösterme, arka planda yeni pencere açma ve açılır pencere izinlerini açın. Aramalar bildirim kanalında kilit ekranı ve açılır bildirimleri etkinleştirin.
- Android 14+ cihazlarda ayrıca sistemin tam ekran bildirim izni gerekir. Bu izinler sistem tarafından denetlenir; uygulama otomatik veremez veya cihaz kilidini kaldıramaz.
- İki cihazı kendi ağınızda eşleştirip normal bir SIM araması başlatın: SIM'siz telefon ekranı açıkken, kilitliyken ve ekran kapalıyken ayrı ayrı deneyin. Arama bitince arama ekranı kapanmalı; arama geçmişinde tek kayıt olmalı.

Android 12 / MIUI 14 üzerinde kullanıcı, 1 Ocak 2027’deki deneme paketinde tam ekran aramayı, ekran uyandırmayı ve iki yönlü görüşme sesini başarıyla doğruladı. Diğer cihazların ses donanımı ve izinleri farklı olabilir.

## Android ekranları

| Akış | Gelen arama | Canlı görüşme |
| :---: | :---: | :---: |
| [![SMS, çağrı ve bildirim akışı](docs/android-feed.png)](docs/android-feed.png) | [![Gelen SIM aramasını yanıtla veya reddet](docs/android-ringing.png)](docs/android-ringing.png) | [![Görüşme süresi, sessize alma, hoparlör ve aramayı bitirme](docs/android-live.png)](docs/android-live.png) |

| SMS yazışması | Telefonun rolü | Windows eşleştirme |
| :---: | :---: | :---: |
| [![İki yönlü SMS yazışması](docs/android-sms.png)](docs/android-sms.png) | [![SIM kartlı ve SIM’siz telefon rolleri](docs/android-roles.png)](docs/android-roles.png) | [![Süreli bağlantı kodu ve paylaşım izinleri](docs/android-pairing.png)](docs/android-pairing.png) |

## Windows ekranları

**Renkli emoji desteği** · Arayanın adı, arama geçmişi, SMS, bildirim başlıkları ve mesaj içeriklerindeki emojiler çevrimdışı gösterilir. Yanıt yazarken **Windows + .** ile emoji panelini açabilirsiniz. Özgün metin arama, kopyalama ve gönderme sırasında korunur.

![Windows’ta devam eden görüşme, mikrofon ve kapatma düğmeleri ile son etkinlikler](docs/windows-live.png)

[Genel bakış](docs/Windows-11.png) · [SMS yanıtlama](docs/windows-sms.png) · [Gelen arama](docs/windows-ringing.png)

*Görseller uygulamanın arayüz testlerinde örnek verilerle oluşturuldu. Adlar, mesajlar, görüşme ve eşleştirme kodu temsilidir. Görselleri büyütmek için üzerlerine tıklayın.*

## Kurulum

### 1. İki Android telefonu eşleştirin

1. Her iki telefonu aynı Wi-Fi ağına bağlayın. Dışarıda SIM kartlı telefonun **Mobil Erişim Noktası** özelliğini açıp diğer cihazları bu ağa bağlayabilirsiniz.
2. Birinde **SIM kartlı telefon**, diğerinde **SIM’siz telefon** rolünü seçin. İlk açılışta kullanacağınız özelliklerin izinlerini verin. Bu ekrana **Ayarlar → İzinler ve kurulum rehberi** üzerinden dönebilirsiniz.
3. SIM kartlı telefonda **QR Göster**’e, diğerinde **QR Tara**’ya dokunun. Kodu okutun ve eşleşmeyi onaylayın. Ağ değiştiğinde yeniden QR okutmanız gerekmez.
4. Uygulama bildirimleri için SIM kartlı telefonda bildirim erişimini açın ve izlenecek uygulamaları seçin. Kilitliyken gelen arama ekranı için ikinci telefonda bildirim ve tam ekran izinlerini kontrol edin.

### 2. Windows bilgisayarı ekleyin

Önce Android telefonları eşleştirin. Windows erişimi bu eşleşmeye bağlıdır.

1. Bilgisayarı da aynı ağa bağlayın. **MirrorLine Plus.cmd** ilk çalıştırmada aynı klasörde bir kısayol oluşturur.
2. SIM kartlı telefonda **Ayarlar → Windows bağlantısı → Bilgisayarı eşleştir veya yönet** yolunu izleyin.
3. Bilgisayara vereceğiniz erişimleri seçin. **Aramaları yanıtla ve reddet**, **SMS oku ve gönder** ve **Bildirimleri gör ve yanıtla** bağımsızdır. Bildirimler için üçüncü kutuyu ayrıca açın.
4. **Kod oluştur**’a dokunun. Ekranı açık tutup sekiz karakterli kodu yalnızca kendi bilgisayarınıza girin. Kod 60 saniyede bir yenilenir. Ekranı kapatınca kullanılmamış kod geçersiz olur.
5. Sonraki bağlantılar otomatik kurulur. Paylaşım izinlerini değiştirmek için eşleşmeyi kaldırmanız gerekmez.

Windows’ta **Ayarlar** üzerinden mikrofon, ses çıkışı ve oturum açıldığında çalıştırma seçeneklerini düzenleyin. **Ctrl + F** ile geçmişte arayın. Pencereyi kapattığınızda uygulama sistem tepsisinde çalışmaya devam edebilir. Tamamen kapatmak için tepsi simgesine sağ tıklayıp **Çıkış**’ı seçin.

## Görüşme sesi

Normal SIM aramalarında ilk yanıtlayan cihaz görüşmeyi alır. **İki yönlü ses** için SIM kartlı telefonda [Shizuku](https://shizuku.rikka.app/) çalışmalı ve MirrorLine Plus yetkilendirilmiş olmalıdır. SMS ve bildirim aktarımı için Shizuku gerekmez.

- **SIM kartlı telefonda** kurulum rehberindeki kablosuz hata ayıklama adımlarını izleyin. Shizuku’yu başlatıp uygulamaya izin verin. **Ayarlar → Sesler ve telefon kontrolü → Eşleşen telefondan yanıtla ve konuş** seçeneğini açın. Telefon yeniden başladığında Shizuku’yu tekrar başlatmanız gerekebilir.
- **SIM’siz telefonda** mikrofonu ve bildirimleri hazırlayın. Çağrı ekranından yanıtlayabilir, reddedebilir, mikrofonu kapatabilir, hoparlörü açabilir veya görüşmeyi sonlandırabilirsiniz.
- **Windows’ta** gelen aramayı yanıtlamadan önce kullanılacak mikrofonu ve ses çıkışını kontrol edin.

> [!WARNING]
> **Paylaşımlı ses** uyarısı görünüyorsa SIM kartlı telefonun mikrofonu ve ahizesi açık kalabilir. Özel bir görüşmeden önce karşı tarafın onayıyla iki telefonu ayrı odalarda deneyin. İkinci cihazda mikrofonu kapatmanın ana telefonu da susturacağını varsaymayın.

Geliştirme sırasında Galaxy A57 (Android 17) ve Galaxy A23 (Android 14) ile telefonlar arası ses ve Windows üzerinden iki yönlü ses denendi. Bu sonuç her modelde aynı ses yönlendirmesinin kullanılabileceğini garanti etmez. Windows’tan yeni bir hücresel arama başlatma, devam eden görüşmeyi başka cihaza devretme ve WhatsApp arama sesini aktarma bu sürümün kapsamı dışındadır.

## Geçmiş ve silme

Windows uygulaması kapatılıp açıldığında geçmiş ve telefon adı korunur. Bağlantı kurulunca telefonun MirrorLine geçmişinde bulunan ve paylaşımına izin verilen kayıtlar özgün tarihleriyle birleştirilir. Bilgisayar kapalıyken gelen kayıtlar yeniden zil çaldırmaz. Telefonda tutulmayan eski mesajlar ve aramalar sistem uygulamalarından içe aktarılmaz.

| İşlem | Sonuç |
| --- | --- |
| SIM kartlı telefonda SMS, Aramalar veya Bildirimler → **Tümünü temizle** | İlgili MirrorLine kayıtları bağlı cihazlardan da kaldırılır. Devam eden aramalar, gönderilmekte olan SMS’ler ve onay ekranı açıldıktan sonra gelen kayıtlar korunur. |
| SIM kartlı telefonda tek bir bildirimi silme | Aynı bildirim bağlı cihazlardan da kaldırılır. Tekil SMS ve arama silme işlemleri yereldir. |
| Windows’ta veya SIM’siz telefonda temizleme | Yalnızca o cihazdaki kopyalar silinir. Windows’ta **Genel bakış** tüm kategorileri kapsar. Temizlenen kayıtlar aynı eşleşme sırasında yeniden gösterilmez. |
| Windows’ta **Eşleşmeyi kaldır** | Bilgisayardaki eşleşme, geçmiş ve silme bilgileri kaldırılır. Yeni bir eşleşme telefonda kalan kayıtları tekrar getirebilir. |

Bu işlemler telefonun kendi Mesajlar ve Telefon uygulamalarındaki geçmişi silmez. Android bildirim panelinden bir bildirimi kaydırmak da MirrorLine geçmişini silmez. **Yanıtla** yalnızca uygulamanın hızlı yanıt sunduğu etkin bildirimlerde çalışır.

## Gizlilik

- Windows kodu, TLS oturumu içinde J-PAKE ile doğrulanır. Sonraki bağlantılarda kayıtlı telefon sertifikası kontrol edilir. Hata raporlarına eşleşme kodu, QR görüntüsü veya mesaj içeriği eklemeyin.
- Windows geçmişi, eşleşmeye bağlı bir anahtarla AES-GCM kullanılarak şifrelenir. Geçmiş ve eşleşme verileri `%LOCALAPPDATA%\MirrorLinePlus` altında tutulur. Aynı kullanıcı hesabıyla çalışan yazılımlar eşleşme bilgilerine erişebilir. Görüşme sesi ve bildirim yanıt yetkileri geçmişe kaydedilmez.
- İzinleri kapatmak daha önce bilgisayara aktarılmış kayıtları silmeyebilir. Erişimi sonlandırırken önce telefondan bilgisayarı kaldırın, sonra Windows’ta **Eşleşmeyi kaldır**’ı seçin.
- Aramalar ve SMS’ler SIM kartlı telefonun hattını kullanır. Operatörünüzün ücretleri geçerli olabilir.

## Sorun giderme

| Belirti | Kontrol |
| --- | --- |
| Kod kabul edilmiyor veya cihaz bulunamıyor | Aynı yerel ağda olduğunuzu doğrulayın. Misafir ağı cihazları birbirinden ayırabilir. Yerel ağ iznini ve güncel kodu kontrol edin. |
| SMS geliyor ama uygulama bildirimleri gelmiyor | Telefonda bildirim erişimi ve izlenen uygulamalar ile Windows bağlantısındaki **Bildirimleri gör ve yanıtla** iznini kontrol edin. |
| Çağrı yanıtlanıyor ama ses telefonda kalıyor | Shizuku’nun çalıştığını, ses aktarımının açık olduğunu ve yanıtlayan cihazda mikrofon iznini kontrol edin. |
| Bilgisayar kapalıyken gelen bir kayıt görünmüyor | Kaydın SIM kartlı telefondaki MirrorLine listesinde durduğunu ve o kategorinin paylaşıldığını doğrulayın. |

Yerel ağda Android bağlantısı TCP 45678 ve UDP 45679, Windows bağlantısı TCP 45679 ve UDP 45683 kullanır. Yönlendiricide internete port açmanız gerekmez.

## Kaynak kod

Android uygulaması Flutter ve yerel Android bileşenlerini kullanır. Windows istemcisi Java 17 ve Swing ile [desktop](desktop) dizinindedir. Depodaki standart Flutter `windows/` klasörü bu istemciyi derlemez.

Android için bu sürümde Flutter 3.50.4, JDK 17 ve Android SDK 37 kullanıldı. Windows’ta Flutter eklentileri için sembolik bağlantı desteği gerekebilir.

```sh
flutter pub get
dart analyze --fatal-infos
flutter test
flutter build apk --release --target-platform android-arm64 --no-tree-shake-icons
```

Android uygulama kimliği mevcut Plus kurulumlarıyla uyumluluk için `io.github.yildizib.mirrorline.qrtest` olarak korunur. Release derlemesi imzasız APK üretir. Debug anahtarı otomatik olarak kullanılmaz. Kendi dağıtımınızı [apksigner](https://developer.android.com/tools/apksigner) ile kendi anahtarınızla imzalayın. Farklı bir imzayla derlenen APK bu depodaki sürümün üzerine yüklenemez.

Yayımlanan APK’nın **imza sertifikası** için SHA-256 parmak izi aşağıdadır. Dosyanın SHA-256 özeti ayrıca sürümdeki `SHA256SUMS.txt` dosyasında bulunur.

```text
2890ED2C0BB5E173C7F13EA5A156D0A12F42EA0AB00AB926D5791413D3EA61AE
```

Android SDK Build Tools ile APK’yı ve sertifika geçmişini denetleyebilirsiniz.

```sh
apksigner verify --verbose --print-certs MirrorLine-Plus-0.9.6-android-arm64.apk
apksigner lineage --in MirrorLine-Plus-0.9.6-android-arm64.apk --print-certs -v
```

Windows x64 JDK 17 kurulu ve `JAVA_HOME` tanımlıysa proje kökünde PowerShell ile çalıştırın.

```powershell
.\desktop\build.ps1 -Package
```

Betiğin derleme ve test adımları başarılıysa ZIP dosyası `desktop/dist` içinde oluşur. Yalnızca derleyip test etmek için `-Package` seçeneğini çıkarın. Örnek ekranlar sentetik verilerle üretilir.

## Lisans ve katkılar

MirrorLine Plus, [yildizib/mirror-line](https://github.com/yildizib/mirror-line) projesinin 0.4.0 sürümü temel alınarak geliştirildi. Özgün proje ve Plus değişiklikleri [Apache Lisansı 2.0](LICENSE) kapsamındadır. [Değişiklik ve atıf bilgileri](NOTICE) · [Shizuku API](android/app/libs/Shizuku-LICENSE.txt) · [Windows bağımlılıkları](desktop/NOTICE.txt)

Windows uygulaması, Twitter ve katkıda bulunanların [Twemoji 17.0.3](https://github.com/jdecked/twemoji/tree/v17.0.3/assets/72x72) görsellerini [CC BY 4.0](desktop/Twemoji-LICENSE.txt) lisansıyla kullanır. Özgün PNG dosyaları `desktop/twemoji.zip` içinde yer alır. Emoji göstermek için harici bir hizmete metin gönderilmez.
