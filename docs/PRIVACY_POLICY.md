# Navilo Gizlilik Politikası (taslak)

Son güncelleme: 2 Ocak 2027

Navilo, gıda ve kozmetik etiketlerini incelemene yardım eden bir uygulamadır. Hesap açman gerekmez. Uygulamada reklam veya Navilo'nun kendi kullanım takibi yoktur.

## Alerji ve cilt bilgilerin

- Seçtiğin alerjiler, beslenme tercihleri (ör. vegan, glutensiz, laktozsuz, düşük FODMAP) ve cilt testi sonucun (cilt eğilimi, puanlar, hassasiyet, test tarihi) sağlıkla ilgili bilgi sayılabilir.
- Bu bilgiler yalnızca telefonunda saklanır ve sonuçları sana göre göstermek için telefonda işlenir. Navilo bunları hiçbir sunucuya göndermez.
- Cilt testinde verdiğin tek tek cevaplar kaydedilmez; yalnızca sonuç saklanır.

## Telefonunda saklananlar

- Kaydettiğin ürünler: ad, barkod, içindekiler, besin değerleri, tarih, görsel adresi
- Eklediğin ürün fotoğrafları
- Ortak kataloğa gönderilmeyi bekleyen ürünler
- Tercihler: dil, tanıtımın görülüp görülmediği, cilt tipi, alerji ve beslenme seçimleri
- Cilt testi sonucu
- Ortak kataloğa katkı gönderdiysen, anonim oturum anahtarı (cihazın güvenli deposunda)
- Fotoğraf seçerken ve kırparken oluşan geçici dosyalar

Etiket fotoğraflarındaki yazı ve barkodlar telefonda okunur; fotoğrafların hiçbir yere yüklenmez.

## Dışarı gönderilenler

Her internet isteğinde, karşı taraf IP adresini ve istekle ilgili teknik bilgileri görür.

- **Navilo ortak kataloğu (Supabase):** barkod okutulduğunda ve ürün telefondaki katalogda bulunmadığında barkod ve ürün kategorisi gönderilir.
- **Ortak kataloğa katkı (Supabase):** yalnızca kaydederken "Ortak kataloğa gönder" kutusunu işaretlersen. Barkod, ürün adı, kategori, kontrol ettiğin içindekiler metni ve dil gönderilir. İlk gönderimde Supabase adınla bağlantılı olmayan anonim bir kullanıcı oluşturur. Fotoğrafların, alerjilerin, tercihlerin ve cilt sonucun gönderilmez. İnternet yoksa gönderim telefonda bekler ve sonra kendiliğinden yapılır.
- **Open Food Facts, Open Beauty Facts, Open Products Facts, Open Pet Food Facts:** barkod veya ürün adıyla arama yapılır. Uygulama adı ve sürümü de gönderilir.
- **UPCitemdb:** barkod hiçbir katalogda bulunamazsa ve ürün adı bilinmiyorsa, adı öğrenmek için barkod kendiliğinden gönderilir.
- **Ürün görselleri:** katalogdaki görseller Open Food Facts'ten veya marka ve mağaza sitelerinden yüklenir; bu siteler IP adresini görür.
- **Web'de araştır:** bu düğmeye basarsan ürün adı ve barkodla tarayıcında Google araması açılır.
- **Google ML Kit:** yazı ve barkod okuma telefonda çalışır. Google'ın bu kütüphanesi, cihaz ve kullanım hakkında teşhis ve performans verilerini Google'a gönderebilir. Ayrıntı: https://developers.google.com/ml-kit/terms

Bu hizmetlerin kendi gizlilik politikaları geçerlidir.

## Yedekleme

Android'de uygulamanın verileri bulut yedeğine ve cihazdan cihaza aktarıma dahil edilmez. iPhone'da uygulama verileri, ayarlarına göre iCloud veya bilgisayar yedeğine girebilir.

## Verilerini silme

Profil ekranındaki "Cihazdaki tüm verilerimi sil" düğmesi ürünleri, fotoğrafları, bekleyen gönderimleri, tercihleri, cilt sonucunu, saklanan oturumu ve geçici dosyaları siler. Uygulamayı kaldırmak da uygulama dosyalarını siler.

Bu düğme, daha önce ortak kataloğa gönderdiğin bilgileri sunucudan silmez. Bunun için aşağıdaki adresten bize ulaş ve gönderdiğin ürünün barkodunu yaz.

## İletişim

E-posta: budgetbuddy.main.info@gmail.com

<!-- en -->

# Navilo Privacy Policy (draft)

Last updated: 2 January 2027

Navilo is an app that helps you check food and cosmetic labels. You do not need an account. The app has no ads and no usage tracking of its own.

## Your allergy and skin information

- The allergies and dietary preferences you select (such as vegan, gluten-free, lactose-free or low FODMAP) and your skin test result (skin tendency, scores, sensitivity and test date) may count as health information.
- This information is stored only on your phone and is processed there to tailor results to you. Navilo does not send it to any server.
- Your individual answers to the skin test are not saved; only the result is.

## What is stored on your phone

- Products you save: name, barcode, ingredients, nutrition values, date and image address
- Product photos you add
- Products waiting to be sent to the shared catalogue
- Preferences: language, whether you have seen the introduction, skin type, allergy and dietary choices
- Your skin test result
- If you have contributed to the shared catalogue, an anonymous session token (in the device's secure storage)
- Temporary files created while you pick and crop photos

Text on label photos and barcodes are read on the phone; your photos are not uploaded anywhere.

## What is sent out

With every internet request, the receiving service sees your IP address and technical details of the request.

- **Navilo shared catalogue (Supabase):** when you scan a barcode that is not in the catalogue on your phone, the barcode and product category are sent.
- **Contributions to the shared catalogue (Supabase):** only if you tick "Submit to the shared catalogue" when saving. The barcode, product name, category, the ingredient text you reviewed and the language are sent. On your first contribution, Supabase creates an anonymous user that is not linked to your name. Your photos, allergies, preferences and skin result are not sent. If you are offline, the contribution waits on the phone and is sent later automatically.
- **Open Food Facts, Open Beauty Facts, Open Products Facts, Open Pet Food Facts:** searched by barcode or product name. The app name and version are sent too.
- **UPCitemdb:** if a barcode is not found in any catalogue and the product name is unknown, the barcode is sent automatically to look up the name.
- **Product images:** catalogue images are loaded from Open Food Facts or from brand and shop websites, which see your IP address.
- **Research on the web:** if you tap it, a Google search for the product name and barcode opens in your browser.
- **Google ML Kit:** text and barcode reading run on the phone. This Google library may send diagnostic and performance data about the device and its use to Google. Details: https://developers.google.com/ml-kit/terms

These services have their own privacy policies.

## Backups

On Android, the app's data is excluded from cloud backup and device-to-device transfer. On iPhone, app data may be included in iCloud or computer backups, depending on your settings.

## Deleting your data

"Delete all my data on this device" on the Profile screen deletes products, photos, pending contributions, preferences, the skin result, the stored session and temporary files. Uninstalling the app also deletes its files.

This button does not remove information you have already sent to the shared catalogue from the server. To ask for that, contact us at the address below and include the barcode of the product you sent.

## Contact

Email: budgetbuddy.main.info@gmail.com
