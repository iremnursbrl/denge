// Uygulamanın çekirdeği: tarih yardımcıları, kategoriler, veri deposu (Store)
// ve haftalık denge puanlarının hesaplanması.
import 'package:material_ui/material_ui.dart';

// ---------- Tarih yardımcıları ----------
String dk(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime get today => dateOnly(DateTime.now());
DateTime parseDk(String s) => DateTime.parse(s);
DateTime weekStart(DateTime d) =>
    dateOnly(d).subtract(Duration(days: d.weekday - 1));
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

const aylar = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
];
const gunler = [
  'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'
];
String trDate(DateTime d) => '${d.day} ${aylar[d.month - 1]} ${d.year}';
String trShort(String key) {
  final d = parseDk(key);
  return '${d.day} ${aylar[d.month - 1]}';
}

/// "3 gün kaldı", "Bugün", "2 gün gecikti" gibi bir metin üretir.
String kalanGun(String key) {
  final n = parseDk(key).difference(today).inDays;
  if (n == 0) return 'Bugün';
  if (n == 1) return 'Yarın';
  if (n > 1) return '$n gün kaldı';
  return '${-n} gün gecikti';
}

// ---------- Kategoriler ----------
class Category {
  final String id, name, subtitle;
  final IconData icon;
  final Color color;
  const Category(this.id, this.name, this.subtitle, this.icon, this.color);
}

const categories = [
  Category('ibadet', 'İbadet', 'Namaz, zikir, Kur\'an, hadis',
      Icons.mosque_outlined, Color(0xFF2E7D6B)),
  Category('is', 'İş', 'Görevler ve son tarihler',
      Icons.work_outline, Color(0xFF3F5BA9)),
  Category('okul', 'Okul', 'Ödev, sınav, proje',
      Icons.school_outlined, Color(0xFF8E5AA8)),
  Category('spor', 'Spor ve Sağlık', 'Egzersiz ve su',
      Icons.fitness_center, Color(0xFFD9703A)),
  Category('kultur', 'Kültür ve Hobi', 'Kitap, film, etkinlik',
      Icons.theater_comedy_outlined, Color(0xFFC0497A)),
  Category('ogrenme', 'Öğrenme', 'Haftalık konu ve yabancı dil',
      Icons.lightbulb_outline, Color(0xFFB8922B)),
];

/// Özel kategorilerde seçilebilen ikonlar ve renkler.
const catIcons = [
  Icons.star_outline, Icons.favorite_border, Icons.home_outlined,
  Icons.family_restroom, Icons.savings_outlined, Icons.pets,
  Icons.brush_outlined, Icons.music_note_outlined, Icons.spa_outlined,
  Icons.volunteer_activism_outlined,
];
const catIconNames = [
  'Yıldız', 'Kalp', 'Ev', 'Aile', 'Birikim', 'Evcil hayvan', 'Sanat', 'Müzik',
  'Bakım', 'Gönüllülük'
];
const catColors = [
  Color(0xFF00897B), Color(0xFF5E60CE), Color(0xFFE5484D), Color(0xFF2B8A3E),
  Color(0xFF1C7ED6), Color(0xFFAE3EC9), Color(0xFFE67700), Color(0xFF495057),
];
const catColorNames = [
  'Turkuaz', 'Mor', 'Kırmızı', 'Yeşil', 'Mavi', 'Eflatun', 'Turuncu', 'Gri'
];

/// Sabit ya da kullanıcının eklediği kategoriyi kimliğinden bulur.
Category catOf(String id) =>
    store.allCats.firstWhere((c) => c.id == id, orElse: () => categories.first);

const namazlar = ['Sabah', 'Öğle', 'İkindi', 'Akşam', 'Yatsı'];
const kuranSayfa = 604;

// ---------- Kimlik doğrulama arayüzü ----------
abstract class Auth extends ChangeNotifier {
  String? get uid;
  String? get email;
  Future<void> signIn(String email, String password);
  Future<void> signUp(String email, String password);
  Future<void> signOut();
}

// ---------- Veri katmanı arayüzü ----------
/// Verinin nerede saklandığını soyutlar. Firestore ve bellek içi (demo)
/// olmak üzere iki uygulaması vardır.
abstract class Backend {
  Future<Map<String, dynamic>> loadSettings();
  Future<List<Map<String, dynamic>>> loadItems();
  Future<Map<String, Map<String, dynamic>>> loadDays();
  Future<void> saveSettings(Map<String, dynamic> s);
  Future<void> saveItem(Map<String, dynamic> item);
  Future<void> deleteItem(String id);
  Future<void> saveDay(String key, Map<String, dynamic> day);
}

// ---------- Store: uygulamanın tüm durumu ----------
class Store extends ChangeNotifier {
  Store(this.backend, {this.firstName});
  final Backend backend;

  /// Kayıt ekranında girilen ad; yalnızca ilk girişte ayarlara yazılır.
  final String? firstName;

  Map<String, dynamic> settings = {};
  List<Map<String, dynamic>> items = [];
  Map<String, Map<String, dynamic>> days = {};
  bool loaded = false;
  int _seq = 0;

  static const defaults = <String, dynamic>{
    'name': '',
    'quranGoal': 2,
    'quranPage': 0,
    'hatim': 0,
    'kaza': 0,
    'waterGoal': 8,
    'exerciseGoal': 3,
    'cultureGoal': 3,
    'eventGoal': 2,
    'bookGoal': 12,
    'lang': 'İngilizce',
    'langGoal': 20,
    'wordGoal': 20,
    'city': 'İstanbul',
    'theme': 0,
  };

  Future<void> load() async {
    // Üç okuma aynı anda yapılır, böylece açılış daha hızlı olur.
    final r = await Future.wait(
        [backend.loadSettings(), backend.loadItems(), backend.loadDays()]);
    final s = r[0] as Map<String, dynamic>;
    items = r[1] as List<Map<String, dynamic>>;
    days = r[2] as Map<String, Map<String, dynamic>>;
    final firstRun = s.isEmpty;
    settings = {...defaults, ...s};
    if (firstRun) {
      // İlk giriş: başlangıç ayarları ve hazır zikirler oluşturulur.
      settings['lastRollover'] = dk(today);
      settings['startDate'] = dk(today);
      if (firstName != null) settings['name'] = firstName;
      await Future.wait([
        for (final z in ['Sübhanallah', 'Elhamdülillah', 'Allahu Ekber'])
          upsert({'kind': 'zikir', 'name': z, 'target': 33}, notify: false),
        backend.saveSettings(settings),
      ]);
    }
    await _rollover();
    loaded = true;
    notifyListeners();
    // Namaz vakitleri arka planda yüklenir; gelince ekran yenilenir.
    loadPrayerTimes().then((_) => notifyListeners());
  }

  /// Geçen günlerde işaretlenmeyen namazları kaza sayacına ekler.
  Future<void> _rollover() async {
    final last = parseDk(settings['lastRollover'] ?? dk(today));
    var kaza = settings['kaza'] as int;
    for (var d = last; d.isBefore(today); d = addDays(d, 1)) {
      kaza += namazlar.length - prayerCount(d);
    }
    if (kaza != settings['kaza'] || settings['lastRollover'] != dk(today)) {
      settings['kaza'] = kaza;
      settings['lastRollover'] = dk(today);
      await backend.saveSettings(settings);
    }
  }

  // ----- Ayarlar -----
  int geti(String k) => (settings[k] ?? defaults[k] ?? 0) as int;
  Future<void> setSetting(String k, dynamic v) async {
    settings[k] = v;
    notifyListeners();
    await backend.saveSettings(settings);
  }

  Future<void> setSettings(Map<String, dynamic> m) async {
    settings.addAll(m);
    notifyListeners();
    await backend.saveSettings(settings);
  }

  // ----- Kayıtlar (görev, kitap, zikir...) -----
  List<Map<String, dynamic>> of(String kind) =>
      items.where((i) => i['kind'] == kind).toList();

  Future<void> upsert(Map<String, dynamic> item, {bool notify = true}) async {
    if (item['id'] == null) {
      item['id'] = '${DateTime.now().microsecondsSinceEpoch}${_seq++}';
      item['created'] = dk(today);
      items.add(item);
    } else {
      final i = items.indexWhere((e) => e['id'] == item['id']);
      if (i >= 0) items[i] = item;
    }
    if (notify) notifyListeners();
    await backend.saveItem(item);
  }

  Future<void> remove(String id) async {
    items.removeWhere((e) => e['id'] == id);
    notifyListeners();
    await backend.deleteItem(id);
  }

  // ----- Günlük kayıtlar -----
  Map<String, dynamic> day(DateTime d) => days[dk(d)] ?? const {};

  Future<void> _setDay(DateTime d, String k, dynamic v) async {
    final key = dk(d);
    final m = Map<String, dynamic>.from(days[key] ?? {});
    m[k] = v;
    days[key] = m;
    notifyListeners();
    await backend.saveDay(key, m);
  }

  bool prayed(DateTime d, String n) =>
      (day(d)['prayers'] as Map?)?[n] == true;
  int prayerCount(DateTime d) => namazlar.where((n) => prayed(d, n)).length;

  Future<void> togglePrayer(DateTime d, String n) async {
    final was = prayed(d, n);
    final m = Map<String, dynamic>.from(day(d)['prayers'] as Map? ?? {});
    m[n] = !was;
    await _setDay(d, 'prayers', m);
    // Geçmiş bir gün düzeltilirse kaza sayacı da güncellenir.
    if (d.isBefore(today)) {
      final k = geti('kaza') + (was ? 1 : -1);
      await setSetting('kaza', k < 0 ? 0 : k);
    }
  }

  int zikirCount(String id) => ((day(today)['zikir'] as Map?)?[id] ?? 0) as int;
  Future<void> setZikir(String id, int n) async {
    final m = Map<String, dynamic>.from(day(today)['zikir'] as Map? ?? {});
    m[id] = n;
    await _setDay(today, 'zikir', m);
  }

  int dayInt(DateTime d, String k) => (day(d)[k] ?? 0) as int;

  Future<void> addQuran(int n) async {
    final now = dayInt(today, 'quran') + n;
    if (now < 0) return;
    await _setDay(today, 'quran', now);
    var page = geti('quranPage') + n;
    var hatim = geti('hatim');
    if (page >= kuranSayfa) {
      page = 0;
      hatim++;
    }
    if (page < 0) page = 0;
    await setSettings({'quranPage': page, 'hatim': hatim});
  }

  bool get hadisToday => day(today)['hadis'] == true;
  Future<void> toggleHadis() => _setDay(today, 'hadis', !hadisToday);
  Future<void> setHadisNote(String s) => _setDay(today, 'hadisNote', s);

  Future<void> addWater(int n) async {
    final v = dayInt(today, 'water') + n;
    await _setDay(today, 'water', v < 0 ? 0 : v);
  }

  Future<void> addLang(int minutes) =>
      _setDay(today, 'lang', dayInt(today, 'lang') + minutes);

  /// Kültür ve hobi kategorisinde bugün bir şey yapıldığını işaretler.
  Future<void> markCulture() => _setDay(today, 'culture', true);

  // ----- İbadet günlük oranı -----
  double ibadetRatio(DateTime d) {
    final zikirler = of('zikir');
    final zm = day(d)['zikir'] as Map? ?? {};
    var done = prayerCount(d);
    for (final z in zikirler) {
      if (((zm[z['id']] ?? 0) as int) >= (z['target'] as int)) done++;
    }
    if (dayInt(d, 'quran') >= geti('quranGoal')) done++;
    if (day(d)['hadis'] == true) done++;
    return done / (namazlar.length + zikirler.length + 2);
  }

  // ----- Yabancı dil serisi -----
  int get langStreak {
    var n = 0;
    var d = today;
    if (dayInt(d, 'lang') < geti('langGoal')) d = addDays(d, -1);
    while (dayInt(d, 'lang') >= geti('langGoal') && n < 3650) {
      n++;
      d = addDays(d, -1);
    }
    return n;
  }

  // ----- Haftanın öğrenme konusu -----
  Map<String, dynamic>? get currentTopic {
    final open = of('topic').where((t) => t['closed'] != true).toList();
    if (open.isEmpty) return null;
    open.sort((a, b) => (b['week'] as String).compareTo(a['week'] as String));
    return open.first;
  }

  double topicProgress(Map<String, dynamic> t) {
    final r = (t['resources'] as List?) ?? [];
    if (r.isEmpty) return 0;
    return r.where((e) => e['done'] == true).length / r.length;
  }

  // ----- Haftalık denge puanı (0..1), veri yoksa null -----
  DateTime get _start {
    final s = settings['startDate'] as String?;
    return s == null ? DateTime(2000) : parseDk(s);
  }

  /// Verilen haftanın hesaba katılan günleri. Bu hafta için bugüne kadar olan
  /// günler alınır; hesap açılmadan önceki günler sayılmaz.
  List<DateTime> weekDays(DateTime ws) => [
        for (var d = ws; d.isBefore(addDays(ws, 7)); d = addDays(d, 1))
          if (!d.isAfter(today) && !d.isBefore(_start)) d
      ];
  List<DateTime> get weekDaysSoFar {
    final l = weekDays(weekStart(today));
    return l.isEmpty ? [today] : l;
  }

  bool _inWeekOf(String? key, DateTime ws) {
    if (key == null) return false;
    final d = parseDk(key);
    return !d.isBefore(ws) && d.isBefore(addDays(ws, 7));
  }

  int exerciseDaysOf(DateTime ws) => of('exercise')
      .where((e) => _inWeekOf(e['date'], ws))
      .map((e) => e['date'])
      .toSet()
      .length;
  int get exerciseDays => exerciseDaysOf(weekStart(today));

  int get cultureDays =>
      weekDaysSoFar.where((d) => day(d)['culture'] == true).length;

  double? score(String cat, {DateTime? week}) {
    final ws = week ?? weekStart(today);
    final wd = weekDays(ws);
    if (wd.isEmpty) return null;
    double cap(num v) => v > 1 ? 1.0 : v.toDouble();
    double avg(double Function(DateTime) f) =>
        wd.map(f).reduce((a, b) => a + b) / wd.length;
    switch (cat) {
      case 'ibadet':
        return avg(ibadetRatio);
      case 'is':
      case 'okul':
        final t = of('task')
            .where((t) => t['cat'] == cat && _inWeekOf(t['due'], ws))
            .toList();
        if (t.isEmpty) return null;
        return t.where((e) => e['status'] == 2).length / t.length;
      case 'spor':
        final water = avg((d) => cap(dayInt(d, 'water') / geti('waterGoal')));
        return 0.7 * cap(exerciseDaysOf(ws) / geti('exerciseGoal')) + 0.3 * water;
      case 'kultur':
        return cap(wd.where((d) => day(d)['culture'] == true).length /
            geti('cultureGoal'));
      case 'ogrenme':
        final lang = wd
                .where((d) => dayInt(d, 'lang') >= geti('langGoal'))
                .length /
            wd.length;
        final topics = of('topic').where((t) => t['week'] == dk(ws)).toList();
        final topic = topics.isEmpty
            ? 0.0
            : topics
                .map((t) => t['closed'] == true ? 1.0 : topicProgress(t))
                .reduce((a, b) => a > b ? a : b);
        return 0.5 * topic + 0.5 * lang;
    }
    return customScore(cat, ws, wd);
  }

  /// Bütün kategorilerin o haftaki ortalaması (puanı olmayanlar hariç).
  double? overall({DateTime? week}) {
    final l = [
      for (final c in allCats)
        if (score(c.id, week: week) != null) score(c.id, week: week)!
    ];
    return l.isEmpty ? null : l.reduce((a, b) => a + b) / l.length;
  }

  /// Bu hafta en az ilgilenilen (puanı %60'ın altındaki) en fazla iki kategori.
  List<Category> get neglected {
    // Hesabın açıldığı gün henüz veri olmadığı için uyarı gösterilmez.
    if (settings['startDate'] == dk(today)) return [];
    final l = [
      for (final c in allCats)
        if ((score(c.id) ?? 1) < 0.6) c
    ];
    l.sort((a, b) => score(a.id)!.compareTo(score(b.id)!));
    return l.take(2).toList();
  }

  // ----- Özel kategoriler -----
  List<Category> get allCats => [
        ...categories,
        for (final c in of('category'))
          Category(
              c['id'],
              c['name'],
              'Özel kategori',
              catIcons[((c['icon'] ?? 0) as int) % catIcons.length],
              catColors[((c['color'] ?? 0) as int) % catColors.length]),
      ];

  List<Map<String, dynamic>> citems(String catId) =>
      of('citem').where((i) => i['catId'] == catId).toList();

  int cValue(DateTime d, String itemId) =>
      ((day(d)['c'] as Map?)?[itemId] ?? 0) as int;

  Future<void> setCValue(String itemId, int v) async {
    final m = Map<String, dynamic>.from(day(today)['c'] as Map? ?? {});
    m[itemId] = v < 0 ? 0 : v;
    await _setDay(today, 'c', m);
  }

  double? customScore(String catId, DateTime ws, List<DateTime> wd) {
    final items = citems(catId);
    final daily = items.where((i) => i['type'] != 'Görev').toList();
    final tasks = items
        .where((i) => i['type'] == 'Görev' && _inWeekOf(i['due'], ws))
        .toList();
    final parts = <double>[];
    if (daily.isNotEmpty) {
      var sum = 0.0;
      for (final d in wd) {
        sum += daily
                .where((i) => cValue(d, i['id']) >= ((i['target'] ?? 1) as int))
                .length /
            daily.length;
      }
      parts.add(sum / wd.length);
    }
    if (tasks.isNotEmpty) {
      parts.add(tasks.where((t) => t['done'] == true).length / tasks.length);
    }
    return parts.isEmpty ? null : parts.reduce((a, b) => a + b) / parts.length;
  }

  Future<void> removeCategory(String catId) async {
    for (final i in citems(catId)) {
      await remove(i['id']);
    }
    await remove(catId);
  }

  // ----- Seriler: bir koşulun kaç gündür üst üste sağlandığı -----
  int streak(bool Function(DateTime) ok) {
    var n = 0;
    var d = today;
    if (!ok(d)) d = addDays(d, -1); // bugün henüz bitmediği için seriyi bozmaz
    while (ok(d) && n < 3650) {
      n++;
      d = addDays(d, -1);
    }
    return n;
  }

  int get namazStreak => streak((d) => prayerCount(d) == namazlar.length);
  int get quranStreak => streak((d) => dayInt(d, 'quran') >= geti('quranGoal'));
  int get waterStreak => streak((d) => dayInt(d, 'water') >= geti('waterGoal'));
  int get zikirStreak => streak((d) {
        final z = of('zikir');
        final m = day(d)['zikir'] as Map? ?? {};
        return z.isNotEmpty &&
            z.every((e) => ((m[e['id']] ?? 0) as int) >= (e['target'] as int));
      });

  // ----- Tekrarlayan görevler -----
  /// Görevi bitirir. Tekrarlayan bir görevse bir sonraki tarih için yenisini açar.
  Future<void> setTaskDone(Map<String, dynamic> t, bool done) async {
    final was = t['status'] == 2;
    await upsert({...t, 'status': done ? 2 : 0});
    final rep = t['repeat'] as String?;
    if (done && !was && rep != null && rep != 'Yok') {
      final base = t['due'] == null ? today : parseDk(t['due']);
      var next = switch (rep) {
        'Her gün' => addDays(base, 1),
        'Her hafta' => addDays(base, 7),
        _ => DateTime(base.year, base.month + 1, base.day),
      };
      while (next.isBefore(today)) {
        next = rep == 'Her gün'
            ? addDays(next, 1)
            : rep == 'Her hafta'
                ? addDays(next, 7)
                : DateTime(next.year, next.month + 1, next.day);
      }
      final copy = Map<String, dynamic>.from(t)
        ..remove('id')
        ..remove('created');
      await upsert({...copy, 'status': 0, 'due': dk(next)});
    }
  }

  // ----- Odak (pomodoro) kayıtları -----
  int focusMinutes(DateTime d) => of('focus')
      .where((f) => f['date'] == dk(d))
      .fold(0, (s, f) => s + (f['minutes'] as int));

  // ----- Namaz vakitleri -----
  /// Bugünün vakitleri: {'Sabah': '06:49', 'Güneş': '08:21', ...}
  Map<String, String> prayerTimes = {};
  String? prayerError;

  Future<void> loadPrayerTimes({bool force = false}) async {
    final cache = settings['pt'] as Map?;
    final city = settings['city'] as String;
    if (!force &&
        cache != null &&
        cache['date'] == dk(today) &&
        cache['city'] == city) {
      prayerTimes = Map<String, String>.from(cache['times'] as Map);
      return;
    }
    try {
      prayerTimes = await prayerFetcher(city, today);
      prayerError = null;
      await setSetting(
          'pt', {'date': dk(today), 'city': city, 'times': prayerTimes});
    } catch (e) {
      prayerError = '$e';
      notifyListeners();
    }
  }

  /// Sıradaki namaz vakti ve o vakte kalan süre; vakitler yoksa null.
  ({String name, String time, Duration left})? get nextPrayer {
    if (prayerTimes.isEmpty) return null;
    final now = DateTime.now();
    for (final n in namazlar) {
      final t = prayerTimes[n];
      if (t == null) continue;
      final p = t.split(':');
      final at = DateTime(now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
      if (at.isAfter(now)) return (name: n, time: t, left: at.difference(now));
    }
    return null;
  }

  /// Bir günün genel ilerleme oranı (Bugün ekranındaki halka ve gün kartları).
  double dayProgress(DateTime d) {
    final tasks = d == today
        ? todayTasks
        : of('task').where((t) => t['due'] == dk(d)).toList();
    var total = 2.0 + tasks.length, done = 0.0;
    done += tasks.where((t) => t['status'] == 2).length;
    if (dayInt(d, 'water') >= geti('waterGoal')) done++;
    if (dayInt(d, 'lang') >= geti('langGoal')) done++;
    final units = namazlar.length + of('zikir').length + 2;
    total += units;
    done += ibadetRatio(d) * units;
    return done / total;
  }

  double get todayProgress => dayProgress(today);

  /// Bugün son tarihli ya da gecikmiş, bitmemiş görevler ile bugün bitenler.
  List<Map<String, dynamic>> get todayTasks => of('task').where((t) {
        final due = t['due'] as String?;
        if (due == null) return false;
        final cmp = due.compareTo(dk(today));
        return cmp == 0 || (cmp < 0 && t['status'] != 2);
      }).toList();
}

/// Giriş yapan kullanıcının deposu. Girişten sonra main.dart içinde atanır.
late Store store;

/// Namaz vakitlerini getiren fonksiyon. main.dart içinde atanır: gerçek
/// kullanımda internetten çeker, demo modunda sabit örnek vakitler döndürür.
Future<Map<String, String>> Function(String city, DateTime day) prayerFetcher =
    (city, day) async => {};
