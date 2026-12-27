// Öğrenme kategorisi: haftalık öğrenme konusu (fikir havuzu, kaynaklar, kapanış)
// ve yabancı dil (günlük süre, kelime defteri, kartla tekrar).
import 'package:material_ui/material_ui.dart';

import 'core.dart';
import 'ui.dart';

const kaynakTur = ['Video', 'Makale', 'Kitap', 'Kurs', 'Diğer'];

class OgrenmeScreen extends StatelessWidget {
  const OgrenmeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CatScaffold(
      'ogrenme',
      tabs: 2,
      bottom: const TabBar(
          tabs: [Tab(text: 'Haftalık öğrenme'), Tab(text: 'Yabancı dil')]),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) =>
            TabBarView(children: [_weekly(context), _language(context)]),
      ),
    );
  }

  // ================= Haftalık öğrenme =================
  Future<void> _start(BuildContext context, {Map<String, dynamic>? idea}) async {
    final r = await showForm(context,
        title: 'Haftanın konusu',
        initial: {'title': idea?['title'] ?? ''},
        fields: const [
          F('title', 'Konu', required: true),
          F('goal', 'Hafta sonunda ne yapabilmek istiyorum?', type: 'multiline'),
        ]);
    if (r == null) return;
    await store.upsert({
      ...r,
      'kind': 'topic',
      'week': dk(weekStart(today)),
      'resources': <Map<String, dynamic>>[],
    });
    if (idea != null) await store.remove(idea['id']);
  }

  Future<void> _resource(BuildContext context, Map<String, dynamic> t,
      [int? index]) async {
    final list = [
      for (final e in (t['resources'] as List? ?? []))
        Map<String, dynamic>.from(e as Map)
    ];
    final r = await showForm(context,
        title: index == null ? 'Kaynak ekle' : 'Kaynağı düzenle',
        initial: index == null ? {'type': 'Video'} : list[index],
        canDelete: index != null,
        fields: const [
          F('name', 'Kaynak adı', required: true),
          F('type', 'Tür', type: 'choice', options: kaynakTur),
          F('link', 'Bağlantı (isteğe bağlı)'),
        ]);
    if (r == null) return;
    if (r['_delete'] == true) {
      list.removeAt(index!);
    } else if (index == null) {
      list.add({...r, 'done': false});
    } else {
      list[index] = r;
    }
    await store.upsert({...t, 'resources': list});
  }

  Future<void> _close(BuildContext context, Map<String, dynamic> t) async {
    final r = await showForm(context,
        title: 'Haftayı kapat',
        fields: const [
          F('learned', 'Ne öğrendim?', type: 'multiline', required: true),
          F('rating', 'Kendime puanım', type: 'rating'),
        ]);
    if (r == null) return;
    await store.upsert(
        {...t, ...r, 'closed': true, 'week': dk(weekStart(today))});
  }

  Widget _weekly(BuildContext context) {
    final t = store.currentTopic;
    final ideas = store.of('idea');
    final archive = store.of('topic').where((e) => e['closed'] == true).toList()
      ..sort((a, b) => (b['week'] as String).compareTo(a['week'] as String));
    final thisWeek = dk(weekStart(today));
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      if (t == null)
        Section('Haftanın konusu',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Bu hafta için konu seçilmedi. Fikir havuzundan seç '
                  'ya da yeni bir konu yaz.'),
              const SizedBox(height: 8),
              FilledButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Konu belirle'),
                  onPressed: () => _start(context)),
            ]))
      else
        Section(t['title'],
            trailing: Ring(store.topicProgress(t), size: 44),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if ('${t['goal'] ?? ''}'.isNotEmpty) Text('Hedef: ${t['goal']}'),
              if (t['week'] != thisWeek)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    const Expanded(child: Text('Bu konu geçen haftadan kaldı.')),
                    TextButton(
                        onPressed: () => store.upsert({...t, 'week': thisWeek}),
                        child: const Text('Bu haftaya devret')),
                  ]),
                ),
              const Divider(),
              for (final (i, r) in ((t['resources'] as List?) ?? []).indexed)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(r['name']),
                  subtitle: Text([
                    if (r['type'] != null) r['type'],
                    if ('${r['link'] ?? ''}'.isNotEmpty) r['link']
                  ].join('  •  ')),
                  secondary: IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Kaynağı düzenle',
                      onPressed: () => _resource(context, t, i)),
                  value: r['done'] == true,
                  onChanged: (v) {
                    final list = [
                      for (final e in t['resources'] as List)
                        Map<String, dynamic>.from(e as Map)
                    ];
                    list[i]['done'] = v == true;
                    store.upsert({...t, 'resources': list});
                  },
                ),
              if (((t['resources'] as List?) ?? []).isEmpty)
                const Text('Henüz kaynak yok. Video, makale ya da kurs ekle.'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                OutlinedButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Kaynak ekle'),
                    onPressed: () => _resource(context, t)),
                FilledButton.icon(
                    icon: const Icon(Icons.flag_outlined),
                    label: const Text('Haftayı kapat'),
                    onPressed: () => _close(context, t)),
                IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Konuyu sil',
                    onPressed: () => store.remove(t['id'])),
              ]),
            ])),
      Section('Fikir havuzu',
          trailing: IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Fikir ekle',
              onPressed: () async {
                final r = await showForm(context,
                    title: 'Öğrenmek istediğim konu',
                    fields: const [F('title', 'Konu', required: true)]);
                if (r != null) store.upsert({...r, 'kind': 'idea'});
              }),
          child: Column(children: [
            if (ideas.isEmpty)
              const Text('İleride öğrenmek istediğin konuları buraya ekle.'),
            for (final i in ideas)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(i['title']),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (t == null)
                    TextButton(
                        onPressed: () => _start(context, idea: i),
                        child: const Text('Bu hafta başla')),
                  IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: 'Fikri sil',
                      onPressed: () => store.remove(i['id'])),
                ]),
              ),
          ])),
      Section('Arşiv  •  ${archive.length} konu tamamlandı',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (archive.isEmpty)
              const Text('Kapattığın haftalar burada birikir.'),
            for (final a in archive)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(a['title']),
                subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${trDate(parseDk(a['week']))} haftası'),
                      if ('${a['learned'] ?? ''}'.isNotEmpty) Text(a['learned']),
                      if ((a['rating'] ?? 0) > 0) stars(a['rating']),
                    ]),
              ),
          ])),
    ]);
  }

  // ================= Yabancı dil =================
  Future<void> _word(BuildContext context, [Map<String, dynamic>? w]) async {
    final r = await showForm(context,
        title: w == null ? 'Kelime ekle' : 'Kelimeyi düzenle',
        initial: w,
        canDelete: w != null,
        fields: const [
          F('word', 'Kelime', required: true),
          F('meaning', 'Anlamı', required: true),
          F('example', 'Örnek cümle', type: 'multiline'),
        ]);
    if (r == null) return;
    if (r['_delete'] == true) return store.remove(w!['id']);
    await store.upsert({'known': false, ...r, 'kind': 'word'});
  }

  Widget _language(BuildContext context) {
    final goal = store.geti('langGoal');
    final min = store.dayInt(today, 'lang');
    final words = store.of('word');
    final ws = dk(weekStart(today));
    final newWords =
        words.where((w) => '${w['created'] ?? ''}'.compareTo(ws) >= 0).length;
    final unknown = words.where((w) => w['known'] != true).toList();
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Section('${store.settings['lang']}  •  ${store.langStreak} gün seri',
          trailing: IconButton(
              icon: const Icon(Icons.tune),
              tooltip: 'Dil ayarları',
              onPressed: () async {
                final r = await showForm(context, title: 'Dil ayarları', initial: {
                  'lang': store.settings['lang'],
                  'langGoal': goal,
                  'wordGoal': store.geti('wordGoal'),
                }, fields: const [
                  F('lang', 'Dil', required: true),
                  F('langGoal', 'Günlük çalışma hedefi (dakika)', type: 'int'),
                  F('wordGoal', 'Haftalık yeni kelime hedefi', type: 'int'),
                ]);
                if (r == null) return;
                store.setSettings({
                  'lang': r['lang'],
                  'langGoal': (r['langGoal'] as int).clamp(1, 600),
                  'wordGoal': (r['wordGoal'] as int).clamp(1, 500),
                });
              }),
          child: Column(children: [
            Row(children: [
              Expanded(
                  child: Text('Bugün $min / $goal dakika',
                      style: Theme.of(context).textTheme.titleSmall)),
              OutlinedButton(
                  onPressed: () => store.addLang(5), child: const Text('+5 dk')),
              const SizedBox(width: 8),
              FilledButton(
                  onPressed: () => store.addLang(15), child: const Text('+15 dk')),
            ]),
            const SizedBox(height: 10),
            Bar(min / goal),
          ])),
      Section('Kelime defteri',
          trailing: IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Kelime ekle',
              onPressed: () => _word(context)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Bu hafta $newWords / ${store.geti('wordGoal')} yeni kelime'),
            const SizedBox(height: 6),
            Bar(newWords / store.geti('wordGoal')),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
                icon: const Icon(Icons.style_outlined),
                label: Text('Tekrar et (${unknown.length} kelime)'),
                onPressed: unknown.isEmpty
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const FlashcardScreen()))),
            for (final w in words)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                    w['known'] == true
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: w['known'] == true
                        ? Theme.of(context).colorScheme.primary
                        : null),
                title: Text('${w['word']}  –  ${w['meaning']}'),
                subtitle: '${w['example'] ?? ''}'.isEmpty ? null : Text(w['example']),
                onTap: () => _word(context, w),
              ),
          ])),
    ]);
  }
}

/// Bilinmeyen kelimeleri kart olarak gösterir; dokununca anlamı açılır.
class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key});
  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  late final queue = store.of('word').where((w) => w['known'] != true).toList();
  int i = 0;
  bool open = false;

  void _next(bool known) {
    if (known) store.upsert({...queue[i], 'known': true});
    setState(() {
      i++;
      open = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = i >= queue.length;
    return CatScaffold('ogrenme',
        body: Center(
          child: done
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.celebration_outlined, size: 56),
                  const SizedBox(height: 12),
                  const Text('Tekrar tamamlandı.'),
                  const SizedBox(height: 12),
                  FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Geri dön')),
                ])
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${i + 1} / ${queue.length}'),
                    const SizedBox(height: 16),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => open = !open),
                        child: SizedBox(
                          width: double.infinity,
                          height: 240,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(queue[i]['word'],
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium),
                                  const SizedBox(height: 16),
                                  if (open) ...[
                                    Text(queue[i]['meaning'],
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge),
                                    const SizedBox(height: 8),
                                    Text('${queue[i]['example'] ?? ''}',
                                        textAlign: TextAlign.center),
                                  ] else
                                    const Text('Anlamı görmek için dokun'),
                                ]),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(children: [
                      Expanded(
                          child: OutlinedButton(
                              onPressed: () => _next(false),
                              child: const Text('Tekrar'))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: FilledButton(
                              onPressed: () => _next(true),
                              child: const Text('Biliyorum'))),
                    ]),
                  ]),
                ),
        ));
  }
}
