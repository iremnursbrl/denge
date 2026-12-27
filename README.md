# Denge

Hayatın farklı alanlarını (ibadet, iş, okul, spor, kültür, öğrenme) tek bir uygulamada takip etmeyi ve aralarındaki dengeyi görmeyi sağlayan mobil uygulama.

İstanbul Medeniyet Üniversitesi, Bilgisayar Mühendisliği Bölümü, Mobil Programlama dersi final projesi.

## Neden

Mağazalardaki takip uygulamaları genellikle tek bir alana odaklanır: biri ödevler, biri iş, biri egzersiz, biri ibadet içindir. Denge bu alanları tek yerde toplar, her kategoriye kendi yapısını verir ve hafta içinde hangi alanın ihmal edildiğini gösterir.

## Özellikler

| Kategori | İçerik |
| --- | --- |
| İbadet | 5 vakit namaz, kaza sayacı, dokunarak sayılan zikirler, Kur'an sayfa ve hatim takibi, hadis |
| İş | Öncelikli ve son tarihli görevler; yapılacak, devam eden, biten sekmeleri |
| Okul | Derslere bağlı ödev, sınav, proje, sunum; yaklaşanlar ve geri sayım |
| Spor ve Sağlık | Egzersiz kayıtları, haftalık gün hedefi, su sayacı |
| Kültür ve Hobi | Kitap (sayfa ilerlemesi, yıllık hedef), film, etkinlik (müze, sergi, tiyatro, konser, gezi) |
| Öğrenme | Haftanın konusu, kaynak listesi, hafta kapanışı, fikir havuzu; yabancı dil süresi, kelime defteri, kartla tekrar |

Ana ekranlar:

- **Bugün:** yana kaydırılan gün kartları (son 7 gün), sıradaki namaz vakti, "bu hafta ihmal ettiklerin" kartı ve günün işleri
- **Kategoriler:** her kategorinin haftalık puanı; kullanıcı kendi kategorisini ekleyebilir
- **Takvim:** aylık görünüm; görev, etkinlik ve egzersizler günlere nokta olarak düşer
- **Denge:** kategori puanları, son 6 haftanın grafiği ve seriler
- **Daha Fazla:** odak zamanlayıcı, namaz vakitleri, hedefler, şehir, açık/koyu tema

Ek özellikler:

- Şehre göre günlük namaz vakitleri (Aladhan servisi, Diyanet yöntemi)
- Tekrarlayan görevler (her gün, her hafta, her ay)
- Odak zamanlayıcı: tutulan süre seçilen kategoriye yazılır
- Özel kategoriler: günlük kontrol, sayaç ve görev eklenebilir
- Ekranlar arası geçiş ve ilerleme animasyonları, yan menü

## Kullanılan teknolojiler

- **Flutter / Dart:** arayüz ve uygulama mantığı
- **Firebase Authentication:** e-posta ve şifre ile giriş
- **Cloud Firestore:** NoSQL bulut veritabanı
- **http paketi ve Aladhan API:** namaz vakitleri

## Kod yapısı

```
lib/
  main.dart             Başlangıç, giriş ekranı, alt gezinme çubuğu ve yan menü
  core.dart             Tarih yardımcıları, kategoriler, Store (uygulama durumu), puan ve seri hesapları
  backends.dart         Firebase ve demo (bellek içi) veri katmanları
  firebase_options.dart Firebase proje ayarları
  prayer.dart           Namaz vakitlerinin internetten alınması
  ui.dart               Tema, animasyonlu bileşenler, ortak form penceresi
  home.dart             Bugün, Kategoriler, Denge ve Daha Fazla sekmeleri
  extras.dart           Takvim, odak zamanlayıcı, namaz vakitleri ekranı
  custom.dart           Kullanıcının oluşturduğu özel kategoriler
  ibadet.dart           İbadet ekranı ve zikir sayacı
  tasks.dart            İş ve Okul ekranları
  spor.dart             Spor ve Sağlık ekranı
  kultur.dart           Kültür ve Hobi ekranı
  ogrenme.dart          Öğrenme ekranı ve kelime kartları
```

## Veritabanı yapısı (Firestore)

```
users/{kullanıcı}                 ayarlar ve hedefler (tek doküman)
users/{kullanıcı}/items/{id}      görev, kitap, zikir, kelime... (kind alanı türü belirtir)
users/{kullanıcı}/days/{tarih}    o günün kayıtları: namazlar, zikir sayıları, su, sayfa, dakika
```

Güvenlik kuralları `firestore.rules` dosyasındadır: her kullanıcı yalnızca kendi verisine erişir.

## Çalıştırma

```
flutter pub get
flutter run                          # Firebase ile
flutter run --dart-define=DEMO=true  # örnek verilerle, Firebase olmadan
```

## Haftalık puan nasıl hesaplanır

Puanlar pazartesiden bugüne kadar olan kayıtlardan hesaplanır.

- **İbadet:** günlük tamamlanan öğe oranlarının ortalaması
- **İş, Okul:** o hafta son tarihi olan görevlerden bitenlerin oranı
- **Spor ve Sağlık:** egzersiz gün hedefi (%70) ve su hedefi (%30)
- **Kültür ve Hobi:** vakit ayrılan gün sayısı / haftalık hedef
- **Öğrenme:** haftanın konusunun ilerlemesi (%50) ve dil hedefinin tutturulduğu günler (%50)
- **Özel kategori:** günlük öğelerin tamamlanma oranı ile o haftaki görevlerin tamamlanma oranının ortalaması
