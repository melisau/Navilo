# Android yayın derlemesi

Uygulama kimliği `com.melisau.navilo`. Google Play'e ilk yüklemeden sonra değiştirilemez.

## 1. Yükleme anahtarını oluştur (bir kez)

Windows PowerShell:

```powershell
keytool -genkeypair -v -keystore "$env:USERPROFILE\navilo-upload.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Komut parolayı sorar. `keytool` bulunamazsa Android Studio ile gelen sürümü kullan:
`& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"` (aynı parametrelerle).

## 2. `android/key.properties` dosyasını yaz

```properties
storeFile=C:/Users/KULLANICI_ADIN/navilo-upload.jks
storePassword=PAROLAN
keyAlias=upload
keyPassword=PAROLAN
```

Yolda ters eğik çizgi (`\`) değil `/` kullan. Parolada `\` varsa `\\` diye yaz.
Bu dosya ve `.jks` git'e eklenmez. İkisini ve parolayı bilgisayar dışında da yedekle.

## 3. Derle

```powershell
flutter build appbundle --release --dart-define-from-file=config/supabase.local.json
```

Çıktı: `build/app/outputs/bundle/release/app-release.aab`. Telefonda denemek için aynı
komutu `appbundle` yerine `apk` ile çalıştır.

`key.properties` yoksa veya eksikse release derlemesi hata verip durur; debug anahtarıyla
imzalanmaz.
