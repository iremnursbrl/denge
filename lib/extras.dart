// Ek ekranlar: aylık takvim, odak zamanlayıcı ve namaz vakitleri.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core.dart';
import 'tasks.dart';
import 'ui.dart';

// ======================= Takvim =======================
class CalendarTab extends StatefulWidget {
  const CalendarTab({super.key});
  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  DateTime month = DateTime(today.year, today.month);
  DateTime selected = today;

  /// Bir güne düşen kayıtların kategori renkleri (takvimdeki noktalar).
  List<Color> _dots(DateTime d) {
    final key = dk(d);
    final out = <Color>{};
    for (final t in store.of('task')) {
      if (t['due'] == key) out.add(catOf(t['cat']).color);
    }
    if (store.of('event').any((e) => e['date'] == key)) out.add(catOf('kultur').color);
    if (store.of('exercise').any((e) => e['date'] == key)) out.add(catOf('spor').color);
    for (final i in store.of('citem')) {
      if (i['due'] == key) out.add(catOf(i['catId']).color);
    }
    return out.take(4).toList();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final first = DateTime(month.year, month.month, 1);
    final daysIn = DateTime(month.year, month.month + 1, 0).day;
    final lead = first.weekday - 1;
    final key = dk(selected);
    final tasks = store.of('task').where((t) => t['due'] == key).toList()
      ..sort(taskOrder);
    final events = store.of('event').where((e) => e['date'] == key).toList();
    final exercises = store.of('exercise').where((e) => e['date'] == key).toList();
    final citems = store.of('citem').where((i) => i['due'] == key).toList();
    final past = !selected.isAfter(today);
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Card(
        margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
          child: Column(children: [
            Row(children: [
              IconButton(
                  icon: const Icon(Icons.chevron_left),
                  tooltip: 'Önceki ay',
                  onPressed: () => setState(
                      () => month = DateTime(month.year, month.month - 1))),
              Expanded(
                child: Text('${aylar[month.month - 1]} ${month.year}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              IconButton(
                  icon: const Icon(Icons.chevron_right),
                  tooltip: 'Sonraki ay',
                  onPressed: () => setState(
                      () => month = DateTime(month.year, month.month + 1))),
            ]),
            Row(children: [
              for (final g in gunler)
                Expanded(
                  child: Center(
                      child: Text(g.substring(0, 2),
                          style: TextStyle(
                              fontSize: 12, color: cs.onSurfaceVariant))),
                ),
            ]),
            const SizedBox(height: 4),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: GridView.count(
                key: ValueKey(month),
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.95,
                children: [
                  for (var i = 0; i < lead; i++) const SizedBox(),
                  for (var n = 1; n <= daysIn; n++)
                    _cell(context, DateTime(month.year, month.month, n)),
                ],
              ),
            ),
          ]),
        ),
      ),
      Section(
          selected == today
              ? 'Bugün'
              : '${gunler[selected.weekday - 1]}, ${trDate(selected)}',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (past)
              Text(
                  'Namaz ${store.prayerCount(selected)}/5  •  '
                  'Su ${store.dayInt(selected, 'water')} bardak  •  '
                  'Odak ${store.focusMinutes(selected)} dk',
                  style: TextStyle(color: cs.onSurfaceVariant)),
            if (tasks.isEmpty && events.isEmpty && exercises.isEmpty && citems.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Bu güne ait görev ya da etkinlik yok.'),
              ),
            for (final t in tasks) TaskTile(t, showCat: true),
            for (final e in events)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.event, color: catOf('kultur').color),
                title: Text(e['title']),
                subtitle: Text('${e['type'] ?? 'Etkinlik'}  ${e['place'] ?? ''}'.trim()),
              ),
            for (final e in exercises)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.directions_run, color: catOf('spor').color),
                title: Text('${e['type']}  •  ${e['minutes']} dk'),
              ),
            for (final i in citems)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(catOf(i['catId']).icon, color: catOf(i['catId']).color),
                title: Text(i['title']),
                subtitle: Text(catOf(i['catId']).name),
              ),
          ])),
    ]);
  }

  Widget _cell(BuildContext context, DateTime d) {
    final cs = Theme.of(context).colorScheme;
    final sel = d == selected, isToday = d == today;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => selected = d),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: sel ? cs.primary : (isToday ? cs.primaryContainer : null),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('${d.day}',
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: sel ? cs.onPrimary : null)),
          const SizedBox(height: 3),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final c in _dots(d))
              Container(
                width: 5,
                height: 5,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                    color: sel ? cs.onPrimary : c, shape: BoxShape.circle),
              ),
          ]),
        ]),
      ),
    );
  }
}

// ======================= Odak zamanlayıcı =======================
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});
  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  int minutes = 25;
  String cat = 'is';
  final label = TextEditingController();
  DateTime? endAt; // çalışırken bitiş anı
  Duration? paused; // duraklatıldığında kalan süre
  DateTime? startedAt;
  Duration worked = Duration.zero; // duraklatmalardan önce çalışılan süre
  Timer? timer;

  bool get running => endAt != null;
  bool get active => running || paused != null;
  Duration get left =>
      running ? endAt!.difference(DateTime.now()) : (paused ?? Duration(minutes: minutes));

  @override
  void dispose() {
    timer?.cancel();
    label.dispose();
    super.dispose();
  }

  void _start() {
    setState(() {
      endAt = DateTime.now().add(paused ?? Duration(minutes: minutes));
      startedAt = DateTime.now();
      paused = null;
    });
    timer?.cancel();
    // Bitiş anı saklandığı için ekran kapanıp açılsa da süre doğru kalır.
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (left <= Duration.zero) {
        _finish(completed: true);
      } else {
        setState(() {});
      }
    });
  }

  void _pause() {
    timer?.cancel();
    setState(() {
      worked += DateTime.now().difference(startedAt!);
      paused = left;
      endAt = null;
    });
  }

  Future<void> _finish({bool completed = false}) async {
    timer?.cancel();
    var total = worked;
    if (running) total += DateTime.now().difference(startedAt!);
    final m = completed ? minutes : total.inMinutes;
    setState(() {
      endAt = null;
      paused = null;
      worked = Duration.zero;
    });
    if (m < 1) return;
    await store.upsert({
      'kind': 'focus',
      'cat': cat,
      'minutes': m,
      'date': dk(today),
      'label': label.text.trim(),
    });
    HapticFeedback.heavyImpact();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$m dakika ${catOf(cat).name} alanına yazıldı.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = catOf(cat);
    final total = Duration(minutes: minutes).inSeconds;
    final l = left.isNegative ? Duration.zero : left;
    final mm = l.inMinutes.toString().padLeft(2, '0');
    final ss = (l.inSeconds % 60).toString().padLeft(2, '0');
    final ws = dk(weekStart(today));
    final sessions = store.of('focus')
      ..sort((a, b) => '${b['date']}${b['id']}'.compareTo('${a['date']}${a['id']}'));
    final week = sessions.where((f) => (f['date'] as String).compareTo(ws) >= 0);
    final byCat = <String, int>{};
    for (final f in week) {
      byCat[f['cat']] = (byCat[f['cat']] ?? 0) + (f['minutes'] as int);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Odak zamanlayıcı')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Section('Süre tut',
                  child: Column(children: [
                    const SizedBox(height: 8),
                    Ring(1 - l.inSeconds / total,
                        size: 190, color: c.color, label: '$mm:$ss'),
                    const SizedBox(height: 16),
                    if (!active) ...[
                      Wrap(spacing: 8, children: [
                        for (final m in const [15, 25, 45, 60])
                          ChoiceChip(
                              label: Text('$m dk'),
                              selected: minutes == m,
                              onSelected: (_) => setState(() => minutes = m)),
                      ]),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 4, children: [
                        for (final k in store.allCats.where((k) => k.id != 'ibadet'))
                          ChoiceChip(
                              label: Text(k.name),
                              selected: cat == k.id,
                              onSelected: (_) => setState(() => cat = k.id)),
                      ]),
                      const SizedBox(height: 12),
                      TextField(
                        controller: label,
                        decoration: const InputDecoration(
                            labelText: 'Ne üzerinde çalışıyorsun? (isteğe bağlı)'),
                      ),
                      const SizedBox(height: 12),
                    ] else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                            '${c.name}${label.text.trim().isEmpty ? '' : '  •  ${label.text.trim()}'}',
                            style: TextStyle(color: cs.onSurfaceVariant)),
                      ),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      if (!running)
                        FilledButton.icon(
                            icon: const Icon(Icons.play_arrow),
                            label: Text(paused == null ? 'Başlat' : 'Devam et'),
                            onPressed: _start)
                      else
                        FilledButton.tonalIcon(
                            icon: const Icon(Icons.pause),
                            label: const Text('Duraklat'),
                            onPressed: _pause),
                      if (active) ...[
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                            icon: const Icon(Icons.stop),
                            label: const Text('Bitir ve kaydet'),
                            onPressed: _finish),
                      ],
                    ]),
                  ])),
              Section('Bu hafta',
                  trailing: Text(
                      '${byCat.values.fold(0, (a, b) => a + b)} dk',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  child: Column(children: [
                    if (byCat.isEmpty) const Text('Bu hafta odak kaydı yok.'),
                    for (final e in byCat.entries)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(catOf(e.key).icon, color: catOf(e.key).color),
                        title: Text(catOf(e.key).name),
                        trailing: Text('${e.value} dk',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                  ])),
              Section('Son kayıtlar',
                  child: Column(children: [
                    if (sessions.isEmpty) const Text('Henüz kayıt yok.'),
                    for (final f in sessions.take(10))
                      Dismissible(
                        key: ValueKey(f['id']),
                        direction: DismissDirection.endToStart,
                        background: Container(
                            color: cs.errorContainer,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            child: Icon(Icons.delete_outline,
                                color: cs.onErrorContainer)),
                        onDismissed: (_) => store.remove(f['id']),
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text('${f['minutes']} dk  •  ${catOf(f['cat']).name}'),
                          subtitle: Text([
                            trDate(parseDk(f['date'])),
                            if ('${f['label'] ?? ''}'.isNotEmpty) f['label']
                          ].join('  •  ')),
                        ),
                      ),
                  ])),
            ]),
      ),
    );
  }
}

// ======================= Namaz vakitleri =======================
class PrayerTimesScreen extends StatelessWidget {
  const PrayerTimesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return CatScaffold('ibadet',
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final t = store.prayerTimes;
            final next = store.nextPrayer;
            final cs = Theme.of(context).colorScheme;
            return ListView(children: [
              Section('${store.settings['city']}  •  ${trDate(today)}',
                  trailing: IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Vakitleri yenile',
                      onPressed: () => store.loadPrayerTimes(force: true)),
                  child: Column(children: [
                    if (t.isEmpty)
                      Text(store.prayerError ?? 'Vakitler yükleniyor…'),
                    for (final n in const ['Sabah', 'Güneş', 'Öğle', 'İkindi', 'Akşam', 'Yatsı'])
                      if (t[n] != null)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          tileColor: null,
                          leading: Icon(
                              n == 'Güneş'
                                  ? Icons.wb_sunny_outlined
                                  : Icons.mosque_outlined,
                              color: next?.name == n ? cs.primary : null),
                          title: Text(n == 'Sabah' ? 'Sabah (imsak)' : n,
                              style: TextStyle(
                                  fontWeight: next?.name == n
                                      ? FontWeight.w800
                                      : FontWeight.w500)),
                          subtitle: next?.name == n
                              ? const Text('Sıradaki vakit')
                              : null,
                          trailing: Text(t[n]!,
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: next?.name == n ? cs.primary : null)),
                        ),
                  ])),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text(
                    'Vakitler Aladhan servisinden, Diyanet hesaplama yöntemiyle '
                    'alınır. Diyanet takvimiyle birkaç dakika fark olabilir. '
                    'Şehri Daha Fazla ekranından değiştirebilirsin.',
                    style: Theme.of(context).textTheme.bodySmall),
              ),
            ]);
          },
        ));
  }
}
