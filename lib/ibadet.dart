// İbadet kategorisi: namaz, kaza sayacı, zikirler, Kur'an ve hadis takibi.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core.dart';
import 'ui.dart';

class IbadetScreen extends StatefulWidget {
  const IbadetScreen({super.key});
  @override
  State<IbadetScreen> createState() => _IbadetScreenState();
}

class _IbadetScreenState extends State<IbadetScreen> {
  DateTime selected = today;
  final note = TextEditingController(text: store.day(today)['hadisNote'] ?? '');

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> _editZikir([Map<String, dynamic>? z]) async {
    final r = await showForm(context,
        title: z == null ? 'Yeni zikir' : 'Zikri düzenle',
        initial: z ?? {'target': 33},
        canDelete: z != null,
        fields: const [
          F('name', 'Zikir', required: true),
          F('target', 'Günlük hedef', type: 'int', required: true),
        ]);
    if (r == null) return;
    if (r['_delete'] == true) return store.remove(z!['id']);
    if ((r['target'] as int) < 1) r['target'] = 1;
    await store.upsert({...r, 'kind': 'zikir'});
  }

  @override
  Widget build(BuildContext context) {
    return CatScaffold('ibadet',
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final cs = Theme.of(context).colorScheme;
            final zikirler = store.of('zikir');
            final qGoal = store.geti('quranGoal');
            final qToday = store.dayInt(today, 'quran');
            final page = store.geti('quranPage');
            return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              // ---- Namaz ----
              Section('Namaz',
                  trailing: Text(selected == today ? 'Bugün' : trDate(selected)),
                  child: Column(children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 6; i >= 0; i--)
                          _DayDot(addDays(today, -i), selected,
                              (d) => setState(() => selected = d)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final n in namazlar)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Row(children: [
                          Text(n),
                          const Spacer(),
                          if (store.prayerTimes[n] != null && selected == today)
                            Text(store.prayerTimes[n]!,
                                style: TextStyle(
                                    fontSize: 13, color: cs.onSurfaceVariant)),
                        ]),
                        value: store.prayed(selected, n),
                        onChanged: (_) => store.togglePrayer(selected, n),
                      ),
                    const Divider(),
                    Row(children: [
                      Expanded(
                          child: Text('Kaza borcu: ${store.geti('kaza')} vakit'
                              '${store.namazStreak > 0 ? '  •  ${store.namazStreak} gün seri' : ''}')),
                      OutlinedButton(
                        onPressed: store.geti('kaza') == 0
                            ? null
                            : () => store.setSetting('kaza', store.geti('kaza') - 1),
                        child: const Text('Kaza kıldım'),
                      ),
                    ]),
                  ])),
              // ---- Zikirler ----
              Section('Zikirler',
                  trailing: IconButton(
                      icon: const Icon(Icons.add),
                      tooltip: 'Zikir ekle',
                      onPressed: _editZikir),
                  child: Column(children: [
                    if (zikirler.isEmpty) const Empty('Henüz zikir eklenmedi.'),
                    for (final z in zikirler)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(z['name']),
                        subtitle: Bar(store.zikirCount(z['id']) / z['target']),
                        trailing: Text(
                            '${store.zikirCount(z['id'])}/${z['target']}',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ZikirCounter(z['id']))),
                        onLongPress: () => _editZikir(z),
                      ),
                    if (zikirler.isNotEmpty)
                      Text('Saymak için dokun, düzenlemek için basılı tut.',
                          style: Theme.of(context).textTheme.bodySmall),
                  ])),
              // ---- Kur'an ----
              Section('Kur\'an',
                  trailing: IconButton(
                    icon: const Icon(Icons.tune),
                    tooltip: 'Hedefi düzenle',
                    onPressed: () async {
                      final r = await showForm(context,
                          title: 'Kur\'an hedefi',
                          initial: {'quranGoal': qGoal, 'quranPage': page},
                          fields: const [
                            F('quranGoal', 'Günlük sayfa hedefi', type: 'int'),
                            F('quranPage', 'Kaldığım sayfa (0-603)', type: 'int'),
                          ]);
                      if (r == null) return;
                      store.setSettings({
                        'quranGoal': (r['quranGoal'] as int).clamp(1, 604),
                        'quranPage': (r['quranPage'] as int).clamp(0, 603),
                      });
                    },
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                          child: Text('Bugün $qToday / $qGoal sayfa',
                              style: Theme.of(context).textTheme.titleSmall)),
                      IconButton.outlined(
                          icon: const Icon(Icons.remove),
                          tooltip: 'Bir sayfa geri al',
                          onPressed: qToday == 0 ? null : () => store.addQuran(-1)),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                          icon: const Icon(Icons.add),
                          label: const Text('1 sayfa'),
                          onPressed: () => store.addQuran(1)),
                    ]),
                    const SizedBox(height: 10),
                    Bar(page / kuranSayfa),
                    const SizedBox(height: 6),
                    Text('Hatim ilerlemesi: $page / $kuranSayfa sayfa  •  '
                        'Tamamlanan hatim: ${store.geti('hatim')}'),
                  ])),
              // ---- Hadis ----
              Section('Hadis',
                  child: Column(children: [
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Bugün hadis okudum'),
                      value: store.hadisToday,
                      onChanged: (_) => store.toggleHadis(),
                    ),
                    TextField(
                      controller: note,
                      decoration: InputDecoration(
                        labelText: 'Not (isteğe bağlı)',
                        suffixIcon: IconButton(
                            icon: const Icon(Icons.check),
                            tooltip: 'Notu kaydet',
                            onPressed: () {
                              store.setHadisNote(note.text.trim());
                              FocusScope.of(context).unfocus();
                            }),
                      ),
                      onSubmitted: (s) => store.setHadisNote(s.trim()),
                    ),
                  ])),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                    'Bugünkü ibadet puanı: %${(store.ibadetRatio(today) * 100).round()}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600)),
              ),
            ]);
          },
        ));
  }
}

/// Son 7 günü gösteren şeritteki tek gün.
class _DayDot extends StatelessWidget {
  const _DayDot(this.d, this.selected, this.onTap);
  final DateTime d, selected;
  final ValueChanged<DateTime> onTap;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sel = d == selected;
    final n = store.prayerCount(d);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => onTap(d),
      child: Container(
        width: 40,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: sel ? cs.primaryContainer : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(children: [
          Text(gunler[d.weekday - 1].substring(0, 2),
              style: Theme.of(context).textTheme.bodySmall),
          Text('${d.day}', style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('$n/5',
              style: TextStyle(
                  fontSize: 11, color: n == 5 ? cs.primary : cs.outline)),
        ]),
      ),
    );
  }
}

/// Tam ekran zikir sayacı (zikirmatik).
class ZikirCounter extends StatelessWidget {
  const ZikirCounter(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    return CatScaffold('ibadet',
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final z = store.items.firstWhere((e) => e['id'] == id,
                orElse: () => {'name': '', 'target': 1});
            final target = z['target'] as int;
            final n = store.zikirCount(id);
            final cs = Theme.of(context).colorScheme;
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(z['name'], style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(n >= target ? 'Hedef tamamlandı' : 'Hedef: $target'),
                const SizedBox(height: 32),
                SizedBox(
                  width: 220,
                  height: 220,
                  child: FilledButton(
                    style: FilledButton.styleFrom(shape: const CircleBorder()),
                    onPressed: () {
                      store.setZikir(id, n + 1);
                      if (n + 1 == target) {
                        HapticFeedback.heavyImpact();
                      } else {
                        HapticFeedback.selectionClick();
                      }
                    },
                    child: Text('$n',
                        style: const TextStyle(
                            fontSize: 72, fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(width: 220, child: Bar(n / target, color: cs.primary)),
                const SizedBox(height: 24),
                TextButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Sıfırla'),
                    onPressed: n == 0 ? null : () => store.setZikir(id, 0)),
              ]),
            );
          },
        ));
  }
}
