// Ana sekmeler: Bugün, Kategoriler, Denge ve Daha Fazla.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core.dart';
import 'custom.dart';
import 'extras.dart';
import 'ibadet.dart';
import 'kultur.dart';
import 'ogrenme.dart';
import 'spor.dart';
import 'tasks.dart';
import 'ui.dart';

void openCategory(BuildContext context, String id) {
  final Widget page = switch (id) {
    'ibadet' => const IbadetScreen(),
    'is' || 'okul' => TaskScreen(id),
    'spor' => const SporScreen(),
    'kultur' => const KulturScreen(),
    'ogrenme' => const OgrenmeScreen(),
    _ => CustomCatScreen(id),
  };
  go(context, page);
}

String _sure(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60;
  return h > 0 ? '$h sa $m dk' : '${m == 0 ? 1 : m} dk';
}

// ======================= Bugün =======================
class TodayTab extends StatefulWidget {
  const TodayTab({super.key});
  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  final pages = PageController(viewportFraction: 0.88);
  Timer? tick;

  @override
  void initState() {
    super.initState();
    // "Sıradaki vakte kalan süre" dakikada bir yenilenir.
    tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    tick?.cancel();
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final h = DateTime.now().hour;
    final hello = h < 12 ? 'Günaydın' : (h < 18 ? 'İyi günler' : 'İyi akşamlar');
    final name = '${store.settings['name'] ?? ''}';
    final neglected = store.neglected;
    final tasks = store.todayTasks..sort(taskOrder);
    final events = store
        .of('event')
        .where((e) => e['status'] == 1 && e['date'] == dk(today))
        .toList();
    final reading = store.of('book').where((b) => b['status'] == 1).toList();
    final water = store.dayInt(today, 'water'), wGoal = store.geti('waterGoal');
    final lang = store.dayInt(today, 'lang'), lGoal = store.geti('langGoal');
    final next = store.nextPrayer;
    final times = store.prayerTimes;
    var i = 0;
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name.isEmpty ? hello : '$hello, $name',
              style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          Text('${gunler[today.weekday - 1]}, ${trDate(today)}',
              style: TextStyle(color: cs.onSurfaceVariant)),
        ]),
      ),
      // ---- Yana kaydırılan gün kartları ----
      SizedBox(
        height: 268,
        child: PageView.builder(
          controller: pages,
          padEnds: false,
          itemCount: 7,
          itemBuilder: (context, n) => Padding(
            padding: EdgeInsets.only(left: n == 0 ? 16 : 6, right: 6),
            child: _DayCard(addDays(today, -n), n),
          ),
        ),
      ),
      const SizedBox(height: 8),
      // ---- Sıradaki namaz vakti ----
      if (times.isNotEmpty)
        Appear(
          index: i++,
          child: Card(
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => openCategory(context, 'ibadet'),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  IconBox(Icons.access_time, catOf('ibadet').color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              next == null
                                  ? 'Bugünün vakitleri tamamlandı'
                                  : 'Sıradaki vakit: ${next.name} ${next.time}',
                              style: tt.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(
                              next == null
                                  ? store.settings['city']
                                  : '${_sure(next.left)} kaldı  •  ${store.settings['city']}',
                              style: TextStyle(color: cs.onSurfaceVariant)),
                        ]),
                  ),
                  const Icon(Icons.chevron_right),
                ]),
              ),
            ),
          ),
        ),
      // ---- İhmal edilenler ----
      if (neglected.isNotEmpty)
        Appear(
          index: i++,
          child: Card(
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            color: cs.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Bu hafta ihmal ettiklerin',
                    style: tt.titleMedium?.copyWith(
                        color: cs.onTertiaryContainer,
                        fontWeight: FontWeight.w700)),
                for (final c in neglected)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(c.icon, color: cs.onTertiaryContainer),
                    title: Text(c.name),
                    subtitle: Text(
                        'Haftalık puan: %${(store.score(c.id)! * 100).round()}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openCategory(context, c.id),
                  ),
              ]),
            ),
          ),
        ),
      // ---- Namaz ----
      Appear(
        index: i++,
        child: Section('Namaz',
            trailing: Text('${store.prayerCount(today)}/5',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            child: Wrap(spacing: 8, runSpacing: 4, children: [
              for (final n in namazlar)
                FilterChip(
                  label: Text(times[n] == null ? n : '$n ${times[n]}'),
                  selected: store.prayed(today, n),
                  onSelected: (_) => store.togglePrayer(today, n),
                ),
            ])),
      ),
      // ---- Görevler ----
      Appear(
        index: i++,
        child: Section('Bugünün görevleri',
            trailing: Text(
                '${tasks.where((t) => t['status'] == 2).length}/${tasks.length}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            child: Column(children: [
              if (tasks.isEmpty)
                const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Bugün için iş ya da okul görevi yok.')),
              for (final t in tasks) TaskTile(t, showCat: true),
            ])),
      ),
      if (events.isNotEmpty)
        Section('Bugünkü etkinlik',
            onTap: () => openCategory(context, 'kultur'),
            child: Column(children: [
              for (final e in events)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_available),
                  title: Text(e['title']),
                  subtitle: Text('${e['type'] ?? ''} ${e['place'] ?? ''}'.trim()),
                ),
            ])),
      // ---- Su ve dil ----
      Appear(
        index: i++,
        child: Section('Su ve yabancı dil',
            child: Column(children: [
              Row(children: [
                IconBox(Icons.water_drop_outlined, catOf('spor').color, size: 36),
                const SizedBox(width: 10),
                Expanded(child: Text('Su: $water / $wGoal bardak')),
                FilledButton.tonal(
                    onPressed: () => store.addWater(1), child: const Text('+1')),
              ]),
              const SizedBox(height: 8),
              Bar(water / wGoal, color: catOf('spor').color),
              const SizedBox(height: 14),
              Row(children: [
                IconBox(Icons.translate, catOf('ogrenme').color, size: 36),
                const SizedBox(width: 10),
                Expanded(
                    child: Text('${store.settings['lang']}: $lang / $lGoal dk')),
                FilledButton.tonal(
                    onPressed: () => store.addLang(5), child: const Text('+5 dk')),
              ]),
              const SizedBox(height: 8),
              Bar(lang / lGoal, color: catOf('ogrenme').color),
            ])),
      ),
      for (final b in reading.take(1))
        Section('Okuduğun kitap',
            onTap: () => openCategory(context, 'kultur'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(b['title'], style: tt.titleSmall),
              if ((b['pages'] ?? 0) > 0) ...[
                const SizedBox(height: 6),
                Bar(b['page'] / b['pages'], color: catOf('kultur').color),
                const SizedBox(height: 4),
                Text('Sayfa ${b['page']} / ${b['pages']}'),
              ],
            ])),
    ]);
  }
}

/// Bugün ekranındaki gün özeti kartı: renkli başlık ve o günün rakamları.
class _DayCard extends StatelessWidget {
  const _DayCard(this.d, this.n);
  final DateTime d;
  final int n;

  static const grads = [
    [Color(0xFF3B5BDB), Color(0xFF5C9DFF)],
    [Color(0xFF0B7285), Color(0xFF20B2A6)],
    [Color(0xFF7048E8), Color(0xFFB197FC)],
    [Color(0xFFC2255C), Color(0xFFF783AC)],
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final g = grads[n % grads.length];
    final title = n == 0 ? 'Bugün' : (n == 1 ? 'Dün' : gunler[d.weekday - 1]);
    final zikirler = store.of('zikir');
    final zm = store.day(d)['zikir'] as Map? ?? {};
    final zDone = zikirler
        .where((z) => ((zm[z['id']] ?? 0) as int) >= (z['target'] as int))
        .length;
    final tasks = n == 0
        ? store.todayTasks
        : store.of('task').where((t) => t['due'] == dk(d)).toList();
    Widget stat(String label, String value) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            Text(value,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          ]),
        );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: g,
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight)),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700)),
                Text(trDate(d),
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
              ]),
            ),
            Ring(store.dayProgress(d), size: 58, onColor: Colors.white),
          ]),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
            child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Row(children: [
                    stat('Namaz', '${store.prayerCount(d)} / 5'),
                    stat('Zikir', '$zDone / ${zikirler.length}'),
                    stat('Kur\'an', '${store.dayInt(d, 'quran')} sayfa'),
                  ]),
                  Row(children: [
                    stat('Görev',
                        '${tasks.where((t) => t['status'] == 2).length} / ${tasks.length}'),
                    stat('Su', '${store.dayInt(d, 'water')} bardak'),
                    stat('Dil', '${store.dayInt(d, 'lang')} dk'),
                  ]),
                  Row(children: [
                    stat('Odak', '${store.focusMinutes(d)} dk'),
                    stat('Hadis', store.day(d)['hadis'] == true ? 'Okundu' : '–'),
                    stat('Kültür', store.day(d)['culture'] == true ? 'Var' : '–'),
                  ]),
                ]),
          ),
        ),
        Container(height: 4, color: g[0]),
      ]),
    );
  }
}

// ======================= Kategoriler =======================
class CategoriesTab extends StatelessWidget {
  const CategoriesTab({super.key});
  @override
  Widget build(BuildContext context) {
    final cats = store.allCats;
    return GridView.count(
      crossAxisCount: MediaQuery.of(context).size.width > 700 ? 3 : 2,
      padding: const EdgeInsets.all(14),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.0,
      children: [
        for (final (i, c) in cats.indexed)
          Appear(
            index: i,
            child: Tile(
              icon: c.icon,
              color: c.color,
              title: c.name,
              subtitle: c.subtitle,
              trailing: Ring(store.score(c.id) ?? 0,
                  size: 46,
                  color: c.color,
                  label: store.score(c.id) == null ? '–' : null),
              onTap: () => openCategory(context, c.id),
            ),
          ),
        Appear(
          index: cats.length,
          child: Tile(
            icon: Icons.add,
            color: Theme.of(context).colorScheme.outline,
            title: 'Kategori ekle',
            subtitle: 'Kendi alanını oluştur',
            onTap: () => editCategory(context),
          ),
        ),
      ],
    );
  }
}

// ======================= Denge =======================
class BalanceTab extends StatefulWidget {
  const BalanceTab({super.key});
  @override
  State<BalanceTab> createState() => _BalanceTabState();
}

class _BalanceTabState extends State<BalanceTab> {
  String? histCat; // null = genel ortalama

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final ws = weekStart(today);
    final cats = store.allCats;
    final low = store.neglected.map((c) => c.id).toSet();
    final avg = store.overall() ?? 0;
    final weeks = [for (var k = 5; k >= 0; k--) addDays(ws, -7 * k)];
    final hist = [
      for (final w in weeks)
        histCat == null ? store.overall(week: w) : store.score(histCat!, week: w)
    ];
    final histColor = histCat == null ? cs.primary : catOf(histCat!).color;
    final streaks = [
      ('Namaz', store.namazStreak, Icons.mosque_outlined),
      ('Zikir', store.zikirStreak, Icons.fingerprint),
      ('Kur\'an', store.quranStreak, Icons.menu_book_outlined),
      ('Su', store.waterStreak, Icons.water_drop_outlined),
      ('Dil', store.langStreak, Icons.translate),
    ];
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Appear(
        child: Section('Haftalık denge',
            trailing: Text('${ws.day} ${aylar[ws.month - 1]} haftası'),
            child: Row(children: [
              Ring(avg, size: 84),
              const SizedBox(width: 16),
              Expanded(
                child: Text(low.isEmpty
                    ? 'Bu hafta tüm alanlara dengeli vakit ayırıyorsun.'
                    : 'Bu hafta en az ilgilendiğin alan: '
                        '${store.neglected.map((c) => c.name).join(' ve ')}.'),
              ),
            ])),
      ),
      Appear(
        index: 1,
        child: Section('Kategori puanları',
            child: Column(children: [
              for (final c in cats)
                InkWell(
                  onTap: () => openCategory(context, c.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(children: [
                      Row(children: [
                        Icon(c.icon, size: 20, color: c.color),
                        const SizedBox(width: 8),
                        Expanded(child: Text(c.name, style: tt.titleSmall)),
                        if (low.contains(c.id))
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Icon(Icons.priority_high,
                                size: 18, color: cs.error),
                          ),
                        Text(
                            store.score(c.id) == null
                                ? 'Bu hafta kayıt yok'
                                : '%${(store.score(c.id)! * 100).round()}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ]),
                      const SizedBox(height: 6),
                      Bar(store.score(c.id) ?? 0, color: c.color),
                    ]),
                  ),
                ),
            ])),
      ),
      // ---- Son 6 haftanın grafiği ----
      Appear(
        index: 2,
        child: Section('Son 6 hafta',
            child: Column(children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  ChoiceChip(
                      label: const Text('Genel'),
                      selected: histCat == null,
                      onSelected: (_) => setState(() => histCat = null)),
                  for (final c in cats)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                          label: Text(c.name),
                          selected: histCat == c.id,
                          onSelected: (_) => setState(() => histCat = c.id)),
                    ),
                ]),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 170,
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final (k, w) in weeks.indexed)
                        Expanded(
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                    hist[k] == null
                                        ? '–'
                                        : '%${(hist[k]! * 100).round()}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 500),
                                  curve: Curves.easeOutCubic,
                                  height: 4 + 110 * (hist[k] ?? 0),
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 8),
                                  decoration: BoxDecoration(
                                    color: k == weeks.length - 1
                                        ? histColor
                                        : histColor.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text('${w.day} ${aylar[w.month - 1].substring(0, 3)}',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: cs.onSurfaceVariant)),
                              ]),
                        ),
                    ]),
              ),
            ])),
      ),
      // ---- Seriler ----
      Appear(
        index: 3,
        child: Section('Seriler',
            child: Column(children: [
              for (final (label, n, icon) in streaks)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(icon),
                  title: Text(label),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.local_fire_department,
                        size: 20,
                        color: n > 0 ? Colors.deepOrange : cs.outlineVariant),
                    const SizedBox(width: 4),
                    Text(n == 0 ? 'Seri yok' : '$n gün üst üste',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                ),
            ])),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Text(
            'Puanlar pazartesiden bugüne kadar olan kayıtlardan hesaplanır. '
            'Ünlem işareti, %60\'ın altında kalan en düşük iki alanı gösterir.',
            style: tt.bodySmall),
      ),
    ]);
  }
}

// ======================= Daha Fazla =======================
/// Ayarlarla ilgili işlemler; hem Daha Fazla ekranından hem yan menüden çağrılır.
Future<void> editName(BuildContext context) async {
  final r = await showForm(context,
      title: 'Ad',
      initial: {'name': store.settings['name']},
      fields: const [F('name', 'Adın', required: true)]);
  if (r != null) store.setSetting('name', r['name']);
}

Future<void> editGoals(BuildContext context) async {
  const keys = ['quranGoal', 'waterGoal', 'exerciseGoal', 'cultureGoal', 'langGoal'];
  final r = await showForm(context,
      title: 'Hedeflerim',
      initial: {for (final k in keys) k: store.geti(k)},
      fields: const [
        F('quranGoal', 'Kur\'an: günlük sayfa', type: 'int'),
        F('waterGoal', 'Su: günlük bardak', type: 'int'),
        F('exerciseGoal', 'Spor: haftada gün', type: 'int'),
        F('cultureGoal', 'Kültür ve hobi: haftada gün', type: 'int'),
        F('langGoal', 'Yabancı dil: günlük dakika', type: 'int'),
      ]);
  if (r == null) return;
  store.setSettings({
    for (final k in keys) k: (r[k] as int) < 1 ? 1 : r[k],
    'exerciseGoal': (r['exerciseGoal'] as int).clamp(1, 7),
    'cultureGoal': (r['cultureGoal'] as int).clamp(1, 7),
  });
}

Future<void> editCity(BuildContext context) async {
  final r = await showForm(context,
      title: 'Namaz vakitleri için şehir',
      initial: {'city': store.settings['city']},
      fields: const [F('city', 'Şehir (örnek: İstanbul, Ankara)', required: true)]);
  if (r == null) return;
  await store.setSetting('city', r['city']);
  await store.loadPrayerTimes(force: true);
  if (context.mounted && store.prayerError != null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(store.prayerError!)));
  }
}

Future<void> editTheme(BuildContext context) async {
  final r = await showForm(context,
      title: 'Tema',
      initial: {'theme': themeNames[store.geti('theme')]},
      fields: const [F('theme', 'Görünüm', type: 'choice', options: themeNames)]);
  if (r == null) return;
  final i = themeNames.indexOf(r['theme'] ?? themeNames[0]);
  themeMode.value = ThemeMode.values[i < 0 ? 0 : i];
  store.setSetting('theme', i < 0 ? 0 : i);
}

class MoreTab extends StatelessWidget {
  const MoreTab({super.key, required this.email, required this.onSignOut});
  final String email;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final name = '${store.settings['name'] ?? ''}';
    Widget wide(IconData icon, Color color, String title, String sub, VoidCallback onTap) =>
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Material(
            color: Color.alphaBlend(color.withValues(alpha: 0.13),
                Theme.of(context).colorScheme.surface),
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  IconBox(icon, color, filled: true, size: 50),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: tt.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(sub, style: TextStyle(color: color)),
                        ]),
                  ),
                  const Icon(Icons.chevron_right),
                ]),
              ),
            ),
          ),
        );
    Widget grid(List<Widget> tiles) => GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: tiles,
        );
    Widget head(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
          child: Text(t,
              style: tt.titleSmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        );
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: Row(children: [
          CircleAvatar(
              radius: 28,
              child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                  style: const TextStyle(fontSize: 24))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name.isEmpty ? 'Adını ekle' : name,
                  style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              Text(email),
            ]),
          ),
        ]),
      ),
      Appear(
          child: wide(Icons.timer_outlined, const Color(0xFFE8590C), 'Odak zamanlayıcı',
              'Süre tut, işe ya da derse yaz', () => go(context, const FocusScreen()))),
      Appear(
          index: 1,
          child: wide(Icons.access_time, const Color(0xFF2E7D6B), 'Namaz vakitleri',
              '${store.settings['city']} için bugünün vakitleri',
              () => go(context, const PrayerTimesScreen()))),
      head('Ayarlar'),
      grid([
        Tile(
            icon: Icons.flag_outlined,
            color: const Color(0xFF1C7ED6),
            title: 'Hedeflerim',
            subtitle: 'Günlük ve haftalık',
            onTap: () => editGoals(context)),
        Tile(
            icon: Icons.location_city,
            color: const Color(0xFF0B7285),
            title: 'Şehir',
            subtitle: '${store.settings['city']}',
            onTap: () => editCity(context)),
        Tile(
            icon: Icons.dark_mode_outlined,
            color: const Color(0xFF5F3DC4),
            title: 'Tema',
            subtitle: themeNames[store.geti('theme')],
            onTap: () => editTheme(context)),
        Tile(
            icon: Icons.badge_outlined,
            color: const Color(0xFF2B8A3E),
            title: 'Adım',
            subtitle: name.isEmpty ? 'Ekle' : name,
            onTap: () => editName(context)),
      ]),
      head('Hesap'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Card(
          margin: EdgeInsets.zero,
          child: Column(children: [
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Hakkında'),
              subtitle: Text('Denge 1.1  •  Flutter ve Firebase ile geliştirildi'),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Çıkış yap'),
              onTap: onSignOut,
            ),
          ]),
        ),
      ),
    ]);
  }
}
