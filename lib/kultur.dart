// Kültür ve Hobi kategorisi: kitap, film ve etkinlik (müze, sergi, tiyatro, gezi...).
import 'package:material_ui/material_ui.dart';

import 'core.dart';
import 'ui.dart';

const kitapDurum = ['Okunacak', 'Okuyorum', 'Bitti'];
const filmDurum = ['İzlenecek', 'İzlendi'];
const etkinlikDurum = ['Gitmek istiyorum', 'Planlandı', 'Gidildi'];
const etkinlikTur = ['Müze', 'Sergi', 'Tiyatro', 'Konser', 'Gezi', 'Diğer'];

class KulturScreen extends StatelessWidget {
  const KulturScreen({super.key});

  /// Üç sekmenin ortak ekleme/düzenleme akışı.
  static Future<void> edit(BuildContext context, String kind,
      [Map<String, dynamic>? e]) async {
    final statuses = {'book': kitapDurum, 'film': filmDurum, 'event': etkinlikDurum}[kind]!;
    final oldStatus = (e?['status'] ?? 0) as int;
    final init = <String, dynamic>{...?e, 'status': statuses[oldStatus]};
    final fields = switch (kind) {
      'book' => const [
          F('title', 'Kitap adı', required: true),
          F('author', 'Yazar'),
          F('pages', 'Toplam sayfa', type: 'int'),
          F('page', 'Bulunduğum sayfa', type: 'int'),
          F('status', 'Durum', type: 'choice', options: kitapDurum),
          F('rating', 'Puan', type: 'rating'),
          F('note', 'Not', type: 'multiline'),
        ],
      'film' => const [
          F('title', 'Film / dizi adı', required: true),
          F('genre', 'Tür'),
          F('status', 'Durum', type: 'choice', options: filmDurum),
          F('rating', 'Puan', type: 'rating'),
          F('note', 'Not', type: 'multiline'),
        ],
      _ => const [
          F('title', 'Etkinlik / yer adı', required: true),
          F('type', 'Tür', type: 'choice', options: etkinlikTur),
          F('place', 'Yer (şehir, mekân)'),
          F('date', 'Tarih', type: 'date'),
          F('status', 'Durum', type: 'choice', options: etkinlikDurum),
          F('rating', 'Puan', type: 'rating'),
          F('note', 'Not', type: 'multiline'),
        ],
    };
    final titles = {'book': 'Kitap', 'film': 'Film / dizi', 'event': 'Etkinlik'};
    final r = await showForm(context,
        title: e == null ? '${titles[kind]} ekle' : '${titles[kind]} düzenle',
        initial: init,
        canDelete: e != null,
        fields: fields);
    if (r == null) return;
    if (r['_delete'] == true) return store.remove(e!['id']);
    var s = statuses.indexOf(r['status'] ?? statuses[0]);
    if (s < 0) s = 0;
    final last = statuses.length - 1;
    if (kind == 'book') {
      final pages = (r['pages'] ?? 0) as int;
      var page = (r['page'] ?? 0) as int;
      if (pages > 0 && page >= pages) s = 2;
      if (s == 2 && pages > 0) page = pages;
      if (s == 0 && page > 0) s = 1;
      r['page'] = page;
      if (s == 2 && oldStatus != 2) r['finished'] = dk(today);
    }
    // Tarih verilen ama durumu "istiyorum" kalan etkinlik "planlandı" olur.
    if (kind == 'event' && s == 0 && r['date'] != null) s = 1;
    if (kind == 'event' && s == 2) r['date'] ??= dk(today);
    final progressed = (s == last && oldStatus != last) ||
        (kind == 'book' && (r['page'] ?? 0) != (e?['page'] ?? 0));
    await store.upsert({...r, 'kind': kind, 'status': s});
    if (progressed) await store.markCulture();
  }

  @override
  Widget build(BuildContext context) {
    return CatScaffold(
      'kultur',
      tabs: 3,
      bottom: const TabBar(tabs: [
        Tab(text: 'Kitap'),
        Tab(text: 'Film'),
        Tab(text: 'Etkinlik'),
      ]),
      actions: [
        Builder(
            builder: (c) => IconButton(
                  icon: const Icon(Icons.tune),
                  tooltip: 'Hedefler',
                  onPressed: () async {
                    final r = await showForm(c, title: 'Hedefler', initial: {
                      'bookGoal': store.geti('bookGoal'),
                      'eventGoal': store.geti('eventGoal'),
                      'cultureGoal': store.geti('cultureGoal'),
                    }, fields: const [
                      F('bookGoal', 'Yılda kaç kitap', type: 'int'),
                      F('eventGoal', 'Ayda kaç etkinlik', type: 'int'),
                      F('cultureGoal', 'Haftada kaç gün vakit ayıracağım', type: 'int'),
                    ]);
                    if (r == null) return;
                    store.setSettings({
                      'bookGoal': (r['bookGoal'] as int).clamp(1, 365),
                      'eventGoal': (r['eventGoal'] as int).clamp(1, 60),
                      'cultureGoal': (r['cultureGoal'] as int).clamp(1, 7),
                    });
                  },
                ))
      ],
      fab: Builder(
          builder: (c) => FloatingActionButton(
              tooltip: 'Ekle',
              onPressed: () => edit(
                  c, ['book', 'film', 'event'][DefaultTabController.of(c).index]),
              child: const Icon(Icons.add))),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final year = '${today.year}';
          final month = dk(today).substring(0, 7);
          final booksDone = store
              .of('book')
              .where((b) => b['status'] == 2 && '${b['finished'] ?? ''}'.startsWith(year))
              .length;
          final eventsDone = store
              .of('event')
              .where((e) => e['status'] == 2 && '${e['date'] ?? ''}'.startsWith(month))
              .length;
          return TabBarView(children: [
            _tab(context, 'book', kitapDurum, [1, 0, 2],
                'Bu yıl $booksDone / ${store.geti('bookGoal')} kitap',
                booksDone / store.geti('bookGoal')),
            _tab(context, 'film', filmDurum, [0, 1], null, 0),
            _tab(context, 'event', etkinlikDurum, [1, 0, 2],
                'Bu ay $eventsDone / ${store.geti('eventGoal')} etkinlik',
                eventsDone / store.geti('eventGoal')),
          ]);
        },
      ),
    );
  }

  Widget _tab(BuildContext context, String kind, List<String> statuses,
      List<int> order, String? goalText, double goal) {
    final all = store.of(kind);
    return ListView(padding: const EdgeInsets.only(bottom: 88), children: [
      if (goalText != null)
        Section(goalText, child: Bar(goal)),
      if (all.isEmpty) const Empty('Liste boş. + ile ekle.'),
      for (final s in order)
        if (all.any((e) => e['status'] == s)) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
            child: Text(statuses[s],
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: Theme.of(context).colorScheme.primary)),
          ),
          for (final e in all.where((e) => e['status'] == s)) _tile(context, kind, e),
        ],
    ]);
  }

  Widget _tile(BuildContext context, String kind, Map<String, dynamic> e) {
    final sub = <String>[
      if (kind == 'book' && '${e['author'] ?? ''}'.isNotEmpty) e['author'],
      if (kind == 'film' && '${e['genre'] ?? ''}'.isNotEmpty) e['genre'],
      if (kind == 'event' && e['type'] != null) e['type'],
      if (kind == 'event' && '${e['place'] ?? ''}'.isNotEmpty) e['place'],
      if (kind == 'event' && e['date'] != null) trDate(parseDk(e['date'])),
    ].join('  •  ');
    final reading = kind == 'book' && e['status'] == 1 && (e['pages'] ?? 0) > 0;
    final rating = (e['rating'] ?? 0) as int;
    return ListTile(
      title: Text(e['title']),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (sub.isNotEmpty) Text(sub),
        if (reading) ...[
          const SizedBox(height: 6),
          Bar(e['page'] / e['pages']),
          Text('Sayfa ${e['page']} / ${e['pages']}'),
        ],
        if (rating > 0) stars(rating),
        if ('${e['note'] ?? ''}'.isNotEmpty)
          Text(e['note'], style: const TextStyle(fontStyle: FontStyle.italic)),
      ]),
      onTap: () => edit(context, kind, e),
    );
  }
}
