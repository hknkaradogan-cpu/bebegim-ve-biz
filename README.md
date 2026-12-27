# Bebeğim ve Biz

*Birlikte büyüyoruz, her anı saklıyoruz.* Anne ve baba için Türkçe bebek takip, aile ve anı uygulaması (Android ve iPhone).

**Telefona kurmak için:** [son sürümdeki BebegimVeBiz.apk](https://github.com/hknkaradogan-cpu/bebegim-ve-biz/releases/latest) dosyasını indirin. Sonraki sürümler uygulamanın içinden kurulur.

**iPhone:** [hknkaradogan-cpu.github.io/bebegim-ve-biz](https://hknkaradogan-cpu.github.io/bebegim-ve-biz/) adresini Safari’de açıp *Paylaş → Ana Ekrana Ekle*’ye dokunun. Yeni sürümler kendiliğinden gelir.

| Klasör | İçerik |
|---|---|
| `app/` | Flutter uygulaması (Riverpod, GoRouter, SQLite, Firebase) |
| `firebase/` | Firestore güvenlik kuralları ve testleri |
| `icerik/` | Yayındaki ninni, video ve rehber kataloğu. `katalog.json` değişince uygulamalar yeni içeriği kendiliğinden alır (`icerik/olustur.py` ile üretilir; `surum` numarası uygulamadakinden küçük olmamalıdır). |
| `medya` dalı | Uzun videolar. Uygulama bunları doğrudan bu daldan indirir. |
| `medya_uretim/` | Ninni ve videoları üreten kod. Bütün görüntü ve sesler özgündür; klasik ezgiler kamu malıdır. |
| `web_test/` | iPhone görünümünde ve Chrome’da uçtan uca web testi |
| `gh-pages` dalı | Yayındaki web sürümü. Testler geçince kendiliğinden güncellenir. |
| `.github/workflows/` | Her değişiklikte test, APK ve iOS derlemesi |

## Yeni sürüm yayımlamak
`main` dalına gönderilen her değişiklik testlerden geçerse yeni APK yayımlanır ve kullanıcılara uygulama içinde güncelleme önerilir. Bunun için depoda `IMZA` adlı bir gizli anahtar (Settings → Secrets and variables → Actions) tanımlı olmalıdır. İmza anahtarı depoya yüklenmez.

## Yönetici olmak
Firestore'da `admins/{e-posta}` belgesi bulunan ve e-postasını doğrulamış kullanıcı, uygulamada Videolar ekranında **İçerik yönetimi** düğmesini görür.

## Yazı tipleri
Baloo 2 ve Nunito, SIL Open Font License 1.1 ile dağıtılır.
