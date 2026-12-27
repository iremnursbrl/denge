// İş ve Okul kategorileri: ikisi de "görev" kaydını kullanır, alanları farklıdır.
import 'package:material_ui/material_ui.dart';

import 'core.dart';
import 'ui.dart';

const oncelikler = ['Düşük', 'Orta', 'Yüksek'];
const durumlar = ['Yapılacak', 'Devam ediyor', 'Bitti'];
const okulTurleri = ['Ödev', 'Sınav', 'Proje', 'Sunum'];
const tekrarlar = ['Yok', 'Her gün', 'Her hafta', 'Her ay'];

/// Görevleri sıralar: önce gecikenler, sonra son tarih, sonra öncelik.
int taskOrder(Map<String, dynamic> a, Map<String, dynamic> b) {
  final da = a['due'] as String? ?? '9999', db = b['due'] as String? ?? '9999';
  final c = da.compareTo(db);
  if (c != 0) return c;
  return ((b['priority'] ?? 0) as int).compareTo((a['priority'] ?? 0) as int);
}

bool isLate(Map<String, dynamic> t) =>
    t['status'] != 2 &&
    t['due'] != null &&
    (t['due'] as String).compareTo(dk(today)) < 0;

Future<void> editTask(BuildContext context, String cat,
    [Map<String, dynamic>? t]) async {
  final courses = store.of('course').map((c) => c['name'] as String).toList();
  final init = t == null
      ? <String, dynamic>{'priority': 1, 'status': 0}
      : <String, dynamic>{
          ...t,
          'priority': oncelikler[(t['priority'] ?? 1) as int],
          'status': durumlar[(t['status'] ?? 0) as int],
        };
  if (t == null) {
    init['priority'] = 'Orta';
    init['status'] = 'Yapılacak';
    init['repeat'] = 'Yok';
  }
  final r = await showForm(context,
      title: t == null ? 'Yeni görev' : 'Görevi düzenle',
      initial: init,
      canDelete: t != null,
      fields: cat == 'is'
          ? const [
              F('title', 'Başlık', required: true),
              F('desc', 'Açıklama', type: 'multiline'),
              F('priority', 'Öncelik', type: 'choice', options: oncelikler),
              F('status', 'Durum', type: 'choice', options: durumlar),
              F('due', 'Son tarih', type: 'date'),
              F('repeat', 'Tekrar', type: 'choice', options: tekrarlar),
            ]
          : [
              const F('title', 'Başlık', required: true),
              F('course', 'Ders', type: 'choice', options: courses),
              const F('type', 'Tür', type: 'choice', options: okulTurleri),
              const F('due', 'Tarih', type: 'date'),
              const F('repeat', 'Tekrar', type: 'choice', options: tekrarlar),
              const F('desc', 'Not', type: 'multiline'),
            ]);
  if (r == null) return;
  if (r['_delete'] == true) return store.remove(t!['id']);
  final p = oncelikler.indexOf(r['priority'] ?? 'Orta');
  final s = durumlar.indexOf(r['status'] ?? 'Yapılacak');
  await store.upsert({
    ...r,
    'kind': 'task',
    'cat': cat,
    'priority': p < 0 ? 1 : p,
    'status': s < 0 ? 0 : s,
  });
}

/// Listelerde kullanılan tek görev satırı.
class TaskTile extends StatelessWidget {
  const TaskTile(this.t, {super.key, this.showCat = false});
  final Map<String, dynamic> t;
  final bool showCat;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cat = t['cat'] as String;
    final done = t['status'] == 2;
    final late = isLate(t);
    final parts = <String>[
      if (showCat) catOf(cat).name,
      if (cat == 'okul' && t['course'] != null) t['course'],
      if (cat == 'okul' && t['type'] != null) t['type'],
      if (cat == 'is') '${oncelikler[(t['priority'] ?? 1) as int]} öncelik',
      if (cat == 'is' && t['status'] == 1) 'Devam ediyor',
      if (t['due'] != null) '${trShort(t['due'])} (${kalanGun(t['due'])})',
      if (t['repeat'] != null && t['repeat'] != 'Yok') '↻ ${t['repeat']}',
    ];
    return Dismissible(
      key: ValueKey(t['id']),
      direction: DismissDirection.endToStart,
      background: Container(
          color: cs.errorContainer,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          child: Icon(Icons.delete_outline, color: cs.onErrorContainer)),
      onDismissed: (_) => store.remove(t['id']),
      child: ListTile(
        leading: Checkbox(
          value: done,
          onChanged: (v) => store.setTaskDone(t, v == true),
        ),
        title: Text(t['title'],
            style: TextStyle(
                decoration: done ? TextDecoration.lineThrough : null)),
        subtitle: Text(parts.join('  •  '),
            style: TextStyle(color: late ? cs.error : null)),
        onTap: () => editTask(context, cat, t),
      ),
    );
  }
}

class TaskScreen extends StatefulWidget {
  const TaskScreen(this.cat, {super.key});
  final String cat;
  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  String? course; // Okul ekranındaki ders filtresi

  Future<void> _courses() async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(shrinkWrap: true, children: [
          ListTile(
              title: Text('Derslerim',
                  style: Theme.of(context).textTheme.titleLarge)),
          for (final c in store.of('course'))
            ListTile(
              title: Text(c['name']),
              trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Dersi sil',
                  onPressed: () => store.remove(c['id'])),
            ),
          ListTile(
            leading: const Icon(Icons.add),
            title: const Text('Ders ekle'),
            onTap: () async {
              final r = await showForm(context,
                  title: 'Yeni ders',
                  fields: const [F('name', 'Ders adı', required: true)]);
              if (r != null) store.upsert({...r, 'kind': 'course'});
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cat = widget.cat;
    return CatScaffold(
      cat,
      tabs: cat == 'is' ? 3 : 0,
      bottom: cat == 'is'
          ? const TabBar(tabs: [
              Tab(text: 'Yapılacak'),
              Tab(text: 'Devam eden'),
              Tab(text: 'Biten'),
            ])
          : null,
      actions: [
        if (cat == 'okul')
          IconButton(
              icon: const Icon(Icons.menu_book_outlined),
              tooltip: 'Derslerim',
              onPressed: _courses),
      ],
      fab: FloatingActionButton(
          tooltip: 'Görev ekle',
          onPressed: () => editTask(context, cat),
          child: const Icon(Icons.add)),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final all = store.of('task').where((t) => t['cat'] == cat).toList()
            ..sort(taskOrder);
          if (cat == 'is') {
            return TabBarView(children: [
              for (var s = 0; s < 3; s++) _list(all.where((t) => t['status'] == s).toList()),
            ]);
          }
          // ----- Okul -----
          final upcoming = all
              .where((t) =>
                  t['status'] != 2 &&
                  t['due'] != null &&
                  (t['due'] as String).compareTo(dk(today)) >= 0)
              .take(3)
              .toList();
          final courses = store.of('course');
          final shown =
              all.where((t) => course == null || t['course'] == course).toList();
          return ListView(padding: const EdgeInsets.only(bottom: 88), children: [
            if (upcoming.isNotEmpty)
              Section('Yaklaşanlar',
                  child: Column(children: [
                    for (final t in upcoming)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(t['type'] == 'Sınav'
                            ? Icons.edit_note
                            : Icons.assignment_outlined),
                        title: Text(t['title']),
                        subtitle: Text([
                          if (t['course'] != null) t['course'],
                          if (t['type'] != null) t['type']
                        ].join(' • ')),
                        trailing: Text(kalanGun(t['due']),
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                  ])),
            if (courses.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(children: [
                  ChoiceChip(
                      label: const Text('Tümü'),
                      selected: course == null,
                      onSelected: (_) => setState(() => course = null)),
                  for (final c in courses)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                          label: Text(c['name']),
                          selected: course == c['name'],
                          onSelected: (_) => setState(() => course = c['name'])),
                    ),
                ]),
              ),
            if (shown.isEmpty)
              Empty(courses.isEmpty
                  ? 'Önce sağ üstten derslerini ekle, sonra + ile ödev ya da sınav gir.'
                  : 'Kayıt yok. + ile ödev, sınav ya da proje ekle.'),
            for (final t in shown.where((t) => t['status'] != 2)) TaskTile(t),
            // Bitenler listeyi kalabalıklaştırmasın diye kapalı bir başlık altında durur.
            if (shown.any((t) => t['status'] == 2))
              ExpansionTile(
                title: Text(
                    'Tamamlananlar (${shown.where((t) => t['status'] == 2).length})'),
                children: [
                  for (final t in shown.where((t) => t['status'] == 2)) TaskTile(t)
                ],
              ),
          ]);
        },
      ),
    );
  }

  Widget _list(List<Map<String, dynamic>> l) => l.isEmpty
      ? const Empty('Bu listede görev yok.')
      : ListView(
          padding: const EdgeInsets.only(bottom: 88),
          children: [for (final t in l) TaskTile(t)]);
}
