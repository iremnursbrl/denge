// Spor ve Sağlık kategorisi: egzersiz kayıtları, haftalık hedef ve su takibi.
import 'package:material_ui/material_ui.dart';

import 'core.dart';
import 'ui.dart';

const egzersizTurleri = ['Yürüyüş', 'Koşu', 'Fitness', 'Pilates', 'Yüzme', 'Diğer'];

class SporScreen extends StatelessWidget {
  const SporScreen({super.key});

  Future<void> _edit(BuildContext context, [Map<String, dynamic>? e]) async {
    final r = await showForm(context,
        title: e == null ? 'Egzersiz ekle' : 'Egzersizi düzenle',
        initial: e ?? {'type': 'Yürüyüş', 'minutes': 30, 'date': dk(today)},
        canDelete: e != null,
        fields: const [
          F('type', 'Tür', type: 'choice', options: egzersizTurleri, required: true),
          F('minutes', 'Süre (dakika)', type: 'int', required: true),
          F('date', 'Tarih', type: 'date'),
        ]);
    if (r == null) return;
    if (r['_delete'] == true) return store.remove(e!['id']);
    r['date'] ??= dk(today);
    await store.upsert({...r, 'kind': 'exercise'});
  }

  Future<void> _goals(BuildContext context) async {
    final r = await showForm(context, title: 'Hedefler', initial: {
      'exerciseGoal': store.geti('exerciseGoal'),
      'waterGoal': store.geti('waterGoal'),
    }, fields: const [
      F('exerciseGoal', 'Haftada kaç gün egzersiz', type: 'int'),
      F('waterGoal', 'Günde kaç bardak su', type: 'int'),
    ]);
    if (r == null) return;
    store.setSettings({
      'exerciseGoal': (r['exerciseGoal'] as int).clamp(1, 7),
      'waterGoal': (r['waterGoal'] as int).clamp(1, 30),
    });
  }

  @override
  Widget build(BuildContext context) {
    return CatScaffold(
      'spor',
      actions: [
        Builder(
            builder: (c) => IconButton(
                icon: const Icon(Icons.tune),
                tooltip: 'Hedefler',
                onPressed: () => _goals(c)))
      ],
      fab: Builder(
          builder: (c) => FloatingActionButton(
              tooltip: 'Egzersiz ekle',
              onPressed: () => _edit(c),
              child: const Icon(Icons.add))),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final goal = store.geti('exerciseGoal');
          final days = store.exerciseDays;
          final ws = dk(weekStart(today));
          final all = store.of('exercise')
            ..sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
          final minutes = all
              .where((e) => (e['date'] as String).compareTo(ws) >= 0)
              .fold<int>(0, (s, e) => s + (e['minutes'] as int));
          final water = store.dayInt(today, 'water');
          final wGoal = store.geti('waterGoal');
          return ListView(padding: const EdgeInsets.only(bottom: 88), children: [
            Section('Bu hafta',
                child: Row(children: [
                  Ring(days / goal, label: '$days/$goal'),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Text(
                          '$goal günlük hedefin $days günü tamamlandı.\n'
                          'Toplam $minutes dakika egzersiz.')),
                ])),
            Section('Su',
                child: Column(children: [
                  Row(children: [
                    Expanded(
                        child: Text('Bugün $water / $wGoal bardak',
                            style: Theme.of(context).textTheme.titleSmall)),
                    IconButton.outlined(
                        icon: const Icon(Icons.remove),
                        tooltip: 'Bir bardak geri al',
                        onPressed: water == 0 ? null : () => store.addWater(-1)),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                        icon: const Icon(Icons.water_drop_outlined),
                        label: const Text('1 bardak'),
                        onPressed: () => store.addWater(1)),
                  ]),
                  const SizedBox(height: 10),
                  Bar(water / wGoal),
                ])),
            Section('Son egzersizler',
                child: Column(children: [
                  if (all.isEmpty) const Empty('Henüz kayıt yok. + ile ekle.'),
                  for (final e in all.take(8))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.directions_run),
                      title: Text('${e['type']}  •  ${e['minutes']} dk'),
                      subtitle: Text(trDate(parseDk(e['date']))),
                      onTap: () => _edit(context, e),
                    ),
                ])),
          ]);
        },
      ),
    );
  }
}
