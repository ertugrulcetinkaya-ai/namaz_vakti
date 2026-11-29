# Namaz Vakti iOS

SwiftUI deneme uygulaması iOS 17 ve üzerini hedefler. Swift 6 kullanır; harici Swift bağımlılığı yoktur.

## Kurulum ve çalıştırma

1. Xcode ve iOS Simulator kurulu olsun. XcodeGen Homebrew ile kurulabilir: `brew install xcodegen`.
2. Depo kökünden `python3 tools/ios/export_districts.py` çalıştırın. Android'deki il, ilçe veya koordinat listesi değiştiğinde bu komutla `NamazVakti/Resources/districts.json` dosyasını yeniden üretin; listeyi elle düzenlemeyin.
3. `ios/scripts/generate.sh` ile Xcode projesini üretin.
4. Simülatör testlerini `ios/scripts/test.sh` ile çalıştırın. Betik, kullanılabilir ilk iPhone simülatörünü seçer.

`ios/NamazVakti.xcodeproj`, `ios/build/` ve `ios/Local.xcconfig` yerel dosyalardır ve Git'e eklenmez. Cihaz imzalama için `Local.xcconfig` dosyasına kendi Personal Team kimliğinizi şu biçimde yazın:

```xcconfig
DEVELOPMENT_TEAM = ABCDE12345
```

Team kimliği Xcode → Settings → Accounts bölümünde görünür. Apple ID parolanızı veya başka bir sırrı depoya yazmayın.

## Widget

WidgetKit uzantısı ana ekran için küçük ve orta boyutları, kilit ekranı için dikdörtgen boyutu sunar. Widget, `group.io.github.ertugrulcetinkaya.namazvakti` App Group kapsayıcısındaki ayarları ve `PrayerCalendars` önbelleğini uygulamayla paylaşır. İlk açılışta eski ilçe ve bildirim tercihleri ile önbellek dosyaları bir kez ortak kapsayıcıya kopyalanır. Uygulama ilçe seçimini veya ağ verisini yenilediğinde widget zaman çizelgeleri yeniden yüklenir.

Zaman çizelgesi İstanbul saat dilimindeki vakit geçişlerini ve gece yarısını iki gün ileriye kadar içerir; yenileme politikası `.atEnd`'dir. Widget eklemek için iPhone ana ekranında boş alana basılı tutup **Düzenle → Widget Ekle → Namaz Vakti**'ni seçin. Kilit ekranında kilit ekranını basılı tutup **Özelleştir → Kilit Ekranı → Widget Ekle** yolunu kullanın.

App Group, uygulama ve uzantı hedefinde işaretlidir; simülatörde iki hedef aynı ayar ve önbellek kapsayıcısını kullandı. Fiziksel cihazda imzalı derleme denendi ancak Xcode, geliştirici hesabını ve uygulama/uzantı provisioning profillerini bulamadığı için App Group yetkisi doğrulanamadı. Şu an `StaticConfiguration` ve ortak kapsayıcı yolu kullanılıyor; App Group yetkisinin reddedildiğine dair hata görülmediğinden App Intent yedeği etkin değil. Profil açıkça `application-groups` yetkisini reddederse widget başına ilçe seçimi ve uzantı önbelleği sağlayan AppIntentConfiguration yedeğine geçin.

## iPhone'a yükleme

`ios/scripts/install-device.sh` USB ile bağlı iPhone'u bulur, Release derlemesi alır ve uygulamayı yükler. iPhone bulunmazsa betik Türkçe bağlantı adımlarını yazar ve derlemeyi başlatmaz.

iPhone sahibinin yapması gerekenler:

1. iPhone'u kabloyla Mac'e bağlayın ve ekranda **Bu bilgisayara güven** seçeneğine dokunun.
2. **Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu → Aç** yoluyla Geliştirici Modu'nu etkinleştirin; iPhone yeniden başlar.
3. İlk açılışta **Ayarlar → Genel → VPN ve Cihaz Yönetimi** bölümünde geliştirici profilini seçip **Güven**'e dokunun.
4. Ücretsiz Apple hesabı ile imzalanan uygulama, 7 gün içinde yeniden imzalanıp yüklenmezse açılmaz. `install-device.sh` betiğini tekrar çalıştırın. Ücretsiz hesap en fazla 3 cihazda kullanılabilir ve bu yolla cihaz başına en fazla 3 uygulama yüklenebilir.

## Veri ve bildirimler

Veri sırası doğrulanan Diyanet yansıması, ardından AlAdhan yedeğidir. AlAdhan isteğinde seçili ilçenin Android tablosundan üretilen koordinatları, yöntem 13, Şafii seçimi, HJCoSA takvimi ve Android'deki dakika ayarları kullanılır. İstek zaman aşımı 15 saniyedir ve tek bir yeniden deneme yapılır. Çevrimdışı durumda ilçe başına Application Support JSON önbelleği kullanılır; ekranda önbelleğin son başarılı ağ güncellemesi gösterilir.

Uygulama bildirim iznini ilk bildirim anahtarı açıldığında ister. Planlayıcı en fazla 60 bekleyen bildirim üretir; son planlı günün akşamına vakitleri yenileme hatırlatıcısı da bu sınıra dahildir. Arka plan yenilemesi iOS'un en iyi çaba zamanlamasına bağlıdır.

## Atıflar

Uygulama kodu [MIT lisanslıdır](../LICENSE). Diyanet, AlAdhan, OCHA COD-AB CC BY-IGO ve yazı tipi atıfları için depodaki [NOTICE.md](../NOTICE.md) dosyasına bakın. Bu veriler ve servisler MIT lisansına dahil değildir.
