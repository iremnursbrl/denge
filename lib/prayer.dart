// Namaz vakitlerini internetten (Aladhan servisi, Diyanet yöntemi) getirir.
import 'dart:convert';

import 'package:http/http.dart' as http;

Future<Map<String, String>> fetchPrayerTimes(String city, DateTime d) async {
  String two(int n) => n.toString().padLeft(2, '0');
  final uri = Uri.https(
    'api.aladhan.com',
    '/v1/timingsByCity/${two(d.day)}-${two(d.month)}-${d.year}',
    {'city': city, 'country': 'Turkey', 'method': '13'}, // 13 = Diyanet
  );
  final http.Response r;
  try {
    r = await http.get(uri).timeout(const Duration(seconds: 12));
  } catch (_) {
    throw 'Namaz vakitleri alınamadı. İnternet bağlantını kontrol et.';
  }
  final j = jsonDecode(r.body);
  if (r.statusCode != 200 || j['code'] != 200) {
    throw '"$city" için vakit bulunamadı. Şehir adını kontrol et.';
  }
  final t = j['data']['timings'] as Map;
  String c(String k) => (t[k] as String).substring(0, 5);
  return {
    'Sabah': c('Fajr'),
    'Güneş': c('Sunrise'),
    'Öğle': c('Dhuhr'),
    'İkindi': c('Asr'),
    'Akşam': c('Maghrib'),
    'Yatsı': c('Isha'),
  };
}

/// Demo modunda kullanılan sabit örnek vakitler.
Future<Map<String, String>> samplePrayerTimes(String city, DateTime d) async => {
      'Sabah': '06:49', 'Güneş': '08:21', 'Öğle': '13:10',
      'İkindi': '15:28', 'Akşam': '17:49', 'Yatsı': '19:16',
    };
