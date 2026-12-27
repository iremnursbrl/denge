// Auth ve Backend arayüzlerinin iki uygulaması:
// 1) Firebase (gerçek kullanım)  2) Bellek içi (demo modu)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fa;

import 'core.dart';

// ---------------- Firebase ----------------
class FirebaseAuthService extends Auth {
  FirebaseAuthService() {
    fa.FirebaseAuth.instance.authStateChanges().listen((_) => notifyListeners());
  }
  final _auth = fa.FirebaseAuth.instance;

  @override
  String? get uid => _auth.currentUser?.uid;
  @override
  String? get email => _auth.currentUser?.email;

  @override
  Future<void> signIn(String email, String password) => _wrap(() =>
      _auth.signInWithEmailAndPassword(email: email, password: password));

  @override
  Future<void> signUp(String email, String password) => _wrap(() =>
      _auth.createUserWithEmailAndPassword(email: email, password: password));

  @override
  Future<void> signOut() => _auth.signOut();

  /// Firebase hata kodlarını Türkçe mesaja çevirir.
  Future<void> _wrap(Future<Object?> Function() f) async {
    try {
      await f();
    } on fa.FirebaseAuthException catch (e) {
      const tr = {
        'invalid-email': 'E-posta adresi geçersiz.',
        'user-not-found': 'Bu e-posta ile kayıtlı hesap yok.',
        'wrong-password': 'Şifre hatalı.',
        'invalid-credential': 'E-posta veya şifre hatalı.',
        'email-already-in-use': 'Bu e-posta zaten kayıtlı.',
        'weak-password': 'Şifre en az 6 karakter olmalı.',
        'network-request-failed': 'İnternet bağlantısı yok.',
        'too-many-requests': 'Çok fazla deneme yapıldı, biraz sonra tekrar dene.',
      };
      throw tr[e.code] ?? 'Bir hata oluştu (${e.code}).';
    }
  }
}

/// Firestore yapısı:
/// users/{uid}                 -> ayarlar (tek doküman)
/// users/{uid}/items/{id}      -> görev, kitap, zikir, kelime... (kind alanı ile ayrılır)
/// users/{uid}/days/{yyyy-MM-dd} -> o günün kayıtları (namaz, su, sayfa...)
class FirestoreBackend implements Backend {
  FirestoreBackend(String uid)
      : root = FirebaseFirestore.instance.collection('users').doc(uid);
  final DocumentReference<Map<String, dynamic>> root;

  @override
  Future<Map<String, dynamic>> loadSettings() async =>
      (await root.get()).data() ?? {};

  @override
  Future<List<Map<String, dynamic>>> loadItems() async =>
      (await root.collection('items').get())
          .docs
          .map((d) => {...d.data(), 'id': d.id})
          .toList();

  @override
  Future<Map<String, Map<String, dynamic>>> loadDays() async => {
        for (final d in (await root.collection('days').get()).docs)
          d.id: d.data()
      };

  @override
  Future<void> saveSettings(Map<String, dynamic> s) => root.set(s);
  @override
  Future<void> saveItem(Map<String, dynamic> item) =>
      root.collection('items').doc(item['id'] as String).set(item);
  @override
  Future<void> deleteItem(String id) => root.collection('items').doc(id).delete();
  @override
  Future<void> saveDay(String key, Map<String, dynamic> day) =>
      root.collection('days').doc(key).set(day);
}

// ---------------- Demo (bellek içi) ----------------
class DemoAuth extends Auth {
  String? _email;
  @override
  String? get uid => _email == null ? null : 'demo';
  @override
  String? get email => _email;

  @override
  Future<void> signIn(String email, String password) async {
    if (!email.contains('@')) throw 'E-posta adresi geçersiz.';
    if (password.length < 6) throw 'Şifre en az 6 karakter olmalı.';
    _email = email;
    notifyListeners();
  }

  @override
  Future<void> signUp(String email, String password) => signIn(email, password);

  @override
  Future<void> signOut() async {
    _email = null;
    notifyListeners();
  }
}

/// Veriyi yalnızca bellekte tutar; örnek verilerle başlar.
class MemoryBackend implements Backend {
  MemoryBackend() {
    _seed();
  }
  Map<String, dynamic> settings = {};
  final items = <String, Map<String, dynamic>>{};
  final days = <String, Map<String, dynamic>>{};

  void _add(Map<String, dynamic> m) {
    m['id'] = 'd${items.length}';
    m['created'] = dk(addDays(today, -3));
    items[m['id']] = m;
  }

  void _seed() {
    final t = today, ws = weekStart(today);
    String d(int n) => dk(addDays(t, n));
    settings = {
      ...Store.defaults,
      'name': 'İrem',
      'quranPage': 212,
      'kaza': 3,
      'lastRollover': dk(t),
      'startDate': dk(ws),
    };
    for (final z in ['Sübhanallah', 'Elhamdülillah', 'Allahu Ekber']) {
      _add({'kind': 'zikir', 'name': z, 'target': 33});
    }
    _add({'kind': 'task', 'cat': 'is', 'title': 'Haftalık üretim raporunu hazırla', 'desc': 'Vardiya verileri eklenecek', 'priority': 2, 'due': d(0), 'status': 1});
    _add({'kind': 'task', 'cat': 'is', 'title': 'Tedarikçi toplantısı notlarını paylaş', 'priority': 1, 'due': d(-1), 'status': 2});
    _add({'kind': 'task', 'cat': 'is', 'title': 'Stok sayım planını güncelle', 'priority': 0, 'due': d(2), 'status': 0});
    _add({'kind': 'course', 'name': 'Mobil Programlama'});
    _add({'kind': 'course', 'name': 'Derin Öğrenme'});
    _add({'kind': 'task', 'cat': 'okul', 'title': 'Final projesi sunumu', 'course': 'Mobil Programlama', 'type': 'Sunum', 'due': d(2), 'status': 0});
    _add({'kind': 'task', 'cat': 'okul', 'title': 'Dönem projesi raporu', 'course': 'Derin Öğrenme', 'type': 'Proje', 'due': d(0), 'status': 0});
    _add({'kind': 'exercise', 'type': 'Yürüyüş', 'minutes': 40, 'date': dk(ws)});
    _add({'kind': 'book', 'title': 'Şeker Portakalı', 'author': 'J. M. de Vasconcelos', 'pages': 182, 'page': 96, 'status': 1});
    _add({'kind': 'book', 'title': 'Atomik Alışkanlıklar', 'author': 'James Clear', 'pages': 352, 'page': 352, 'status': 2, 'rating': 5, 'note': 'Küçük adımlar fikri çok işe yaradı.', 'finished': d(-20)});
    _add({'kind': 'book', 'title': 'Suç ve Ceza', 'author': 'Dostoyevski', 'pages': 687, 'page': 0, 'status': 0});
    _add({'kind': 'film', 'title': 'Ayla', 'genre': 'Dram', 'status': 1, 'rating': 5});
    _add({'kind': 'film', 'title': 'Interstellar', 'genre': 'Bilim kurgu', 'status': 0});
    _add({'kind': 'event', 'title': 'İstanbul Modern', 'type': 'Müze', 'place': 'Karaköy', 'date': d(3), 'status': 1});
    _add({'kind': 'event', 'title': 'Kapadokya', 'type': 'Gezi', 'place': 'Nevşehir', 'status': 0});
    _add({'kind': 'idea', 'title': 'Temel fotoğrafçılık'});
    _add({'kind': 'idea', 'title': 'Git ve GitHub kullanımı'});
    _add({
      'kind': 'topic', 'title': 'Flutter ile mobil uygulama', 'week': dk(ws),
      'goal': 'Hafta sonunda çalışan bir uygulama yapabilmek',
      'resources': [
        {'name': 'Flutter resmi başlangıç rehberi', 'type': 'Makale', 'link': 'https://docs.flutter.dev', 'done': true},
        {'name': 'Firebase kurulum videosu', 'type': 'Video', 'link': '', 'done': true},
        {'name': 'Widget kataloğu', 'type': 'Makale', 'link': '', 'done': false},
      ],
    });
    _add({'kind': 'word', 'word': 'balance', 'meaning': 'denge', 'example': 'Work-life balance is important.', 'known': true});
    _add({'kind': 'word', 'word': 'neglect', 'meaning': 'ihmal etmek', 'example': 'Don\'t neglect your health.', 'known': false});
    _add({'kind': 'word', 'word': 'reminder', 'meaning': 'hatırlatıcı', 'example': 'Set a reminder for the meeting.', 'known': false});
    for (final i in items.values.where((e) => e['kind'] == 'word')) {
      i['created'] = dk(t);
    }
    // Haftanın önceki günleri
    for (var day = ws; day.isBefore(t); day = addDays(day, 1)) {
      days[dk(day)] = {
        'prayers': {for (final n in namazlar) n: true},
        'zikir': {'d0': 33, 'd1': 33, 'd2': 20},
        'quran': 2, 'hadis': true, 'water': 6, 'lang': 20, 'culture': day == ws,
      };
    }
    days[dk(t)] = {
      'prayers': {'Sabah': true, 'Öğle': true},
      'zikir': {'d0': 33, 'd1': 12},
      'quran': 1, 'water': 3, 'lang': 5,
    };
  }

  @override
  Future<Map<String, dynamic>> loadSettings() async => Map.of(settings);
  @override
  Future<List<Map<String, dynamic>>> loadItems() async =>
      items.values.map((e) => Map<String, dynamic>.of(e)).toList();
  @override
  Future<Map<String, Map<String, dynamic>>> loadDays() async =>
      {for (final e in days.entries) e.key: Map.of(e.value)};
  @override
  Future<void> saveSettings(Map<String, dynamic> s) async => settings = Map.of(s);
  @override
  Future<void> saveItem(Map<String, dynamic> item) async =>
      items[item['id']] = Map.of(item);
  @override
  Future<void> deleteItem(String id) async => items.remove(id);
  @override
  Future<void> saveDay(String key, Map<String, dynamic> day) async =>
      days[key] = Map.of(day);
}
