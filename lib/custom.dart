// Kullanıcının kendi oluşturduğu kategoriler. Her özel kategoriye üç türden
// öğe eklenebilir: günlük kontrol, sayaç ve görev.
import 'package:material_ui/material_ui.dart';

import 'core.dart';
import 'ui.dart';

const ogeTurleri = ['Günlük kontrol', 'Sayaç', 'Görev'];

/// Yeni kategori oluşturur ya da var olanı düzenler.
Future<void> editCategory(BuildContext context, [Map<String, dynamic>? c]) async {
  final r = await showForm(context,
      title: c == null ? 'Yeni kategori' : 'Kategoriyi düzenle',
      initial: {
        'name': c?['name'] ?? '',
        'icon': catIconNames[((c?['icon'] ?? 0) as int) % catIconNames.length],
        'color': catColorNames[((c?['color'] ?? 0) as int) % catColorNames.length],
      },
      canDelete: c != null,
      fields: const [
        F('name', 'Kategori adı', required: true),
        F('icon', 'İkon', type: 'choice', options: catIconNames),
        F('color', 'Renk', type: 'choice', options: catColorNames),
      ]);
  if (r == null) return;
  if (r['_delete'] == true) {
    if (context.mounted) Navigator.pop(context);
    return store.removeCategory(c!['id']);
  }
  final icon = catIconNames.indexOf(r['icon'] ?? '');
  final color = catColorNames.indexOf(r['color'] ?? '');
  await store.upsert({
    ...?c,
    'kind': 'category',
    'name': r['name'],
    'icon': icon < 0 ? 0 : icon,
    'color': color < 0 ? 0 : color,
  });
}

class CustomCatScreen extends StatelessWidget {
  const CustomCatScreen(this.catId, {super.key});
  final String catId;

  Future<void> _edit(BuildContext context, [Map<String, dynamic>? i]) async {
    final r = await showForm(context,
        title: i == null ? 'Yeni öğe' : 'Öğeyi düzenle',
        initial: i ?? {'type': 'Günlük kontrol', 'target': 1},
        canDelete: i != null,
        fields: const [
          F('title', 'Başlık', required: true),
          F('type', 'Tür', type: 'choice', options: ogeTurleri, required: true),
          F('target', 'Günlük hedef (yalnızca sayaç için)', type: 'int'),
          F('due', 'Tarih (yalnızca görev için)', type: 'date'),
        ]);
    if (r == null) return;
    if (r['_delete'] == true) return store.remove(i!['id']);
    final t = (r['target'] ?? 1) as int;
    await store.upsert({
      ...r,
      'kind': 'citem',
      'catId': catId,
      'target': r['type'] == 'Sayaç' ? (t < 1 ? 1 : t) : 1,
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final raw = store.of('category').where((c) => c['id'] == catId).toList();
        if (raw.isEmpty) return const Scaffold(); // kategori silindi
        final items = store.citems(catId);
        final daily = items.where((i) => i['type'] != 'Görev').toList();
        final tasks = items.where((i) => i['type'] == 'Görev').toList()
          ..sort((a, b) => '${a['due'] ?? '9999'}'.compareTo('${b['due'] ?? '9999'}'));
        return CatScaffold(
          catId,
          actions: [
            IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Kategoriyi düzenle',
                onPressed: () => editCategory(context, raw.first)),
          ],
          fab: Builder(
              builder: (c) => FloatingActionButton(
                  tooltip: 'Öğe ekle',
                  onPressed: () => _edit(c),
                  child: const Icon(Icons.add))),
          body: ListView(padding: const EdgeInsets.only(bottom: 88), children: [
            if (items.isEmpty)
              const Empty('Bu kategori boş. + ile günlük kontrol, sayaç ya da '
                  'görev ekle.'),
            if (daily.isNotEmpty)
              Section('Günlük',
                  child: Column(children: [
                    for (final i in daily)
                      if (i['type'] == 'Sayaç')
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(i['title']),
                          subtitle: Bar(store.cValue(today, i['id']) / i['target']),
                          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text('${store.cValue(today, i['id'])}/${i['target']}',
                                style:
                                    const TextStyle(fontWeight: FontWeight.w700)),
                            IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                tooltip: 'Azalt',
                                onPressed: () => store.setCValue(
                                    i['id'], store.cValue(today, i['id']) - 1)),
                            IconButton.filledTonal(
                                icon: const Icon(Icons.add),
                                tooltip: 'Artır',
                                onPressed: () => store.setCValue(
                                    i['id'], store.cValue(today, i['id']) + 1)),
                          ]),
                          onLongPress: () => _edit(context, i),
                        )
                      else
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(i['title']),
                          value: store.cValue(today, i['id']) >= 1,
                          onChanged: (v) =>
                              store.setCValue(i['id'], v == true ? 1 : 0),
                          secondary: IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Düzenle',
                              onPressed: () => _edit(context, i)),
                        ),
                  ])),
            if (tasks.isNotEmpty)
              Section('Görevler',
                  child: Column(children: [
                    for (final t in tasks)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(t['title'],
                            style: TextStyle(
                                decoration: t['done'] == true
                                    ? TextDecoration.lineThrough
                                    : null)),
                        subtitle: t['due'] == null
                            ? null
                            : Text('${trShort(t['due'])} (${kalanGun(t['due'])})'),
                        value: t['done'] == true,
                        onChanged: (v) => store.upsert({...t, 'done': v == true}),
                        secondary: IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            tooltip: 'Düzenle',
                            onPressed: () => _edit(context, t)),
                      ),
                  ])),
          ]),
        );
      },
    );
  }
}
