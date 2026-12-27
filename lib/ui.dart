// Ortak arayüz parçaları: tek bir form penceresi (showForm) ve küçük bileşenler.
import 'package:material_ui/material_ui.dart';

import 'core.dart';

/// Bir form alanının tanımı. type: text | multiline | int | date | choice | rating
class F {
  final String key, label, type;
  final List<String>? options;
  final bool required;
  const F(this.key, this.label,
      {this.type = 'text', this.options, this.required = false});
}

/// Verilen alanlardan bir alt pencere formu üretir.
/// Kaydedilirse değerleri, "Sil" seçilirse {'_delete': true} döndürür.
Future<Map<String, dynamic>?> showForm(
  BuildContext context, {
  required String title,
  required List<F> fields,
  Map<String, dynamic>? initial,
  bool canDelete = false,
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _FormSheet(title, fields, initial ?? {}, canDelete),
  );
}

class _FormSheet extends StatefulWidget {
  const _FormSheet(this.title, this.fields, this.initial, this.canDelete);
  final String title;
  final List<F> fields;
  final Map<String, dynamic> initial;
  final bool canDelete;
  @override
  State<_FormSheet> createState() => _FormSheetState();
}

class _FormSheetState extends State<_FormSheet> {
  final _key = GlobalKey<FormState>();
  late final Map<String, dynamic> v = Map.of(widget.initial);
  final ctrl = <String, TextEditingController>{};

  @override
  void initState() {
    super.initState();
    for (final f in widget.fields) {
      if (['text', 'multiline', 'int'].contains(f.type)) {
        ctrl[f.key] = TextEditingController(text: '${v[f.key] ?? ''}');
      }
    }
  }

  @override
  void dispose() {
    for (final c in ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    for (final f in widget.fields) {
      final c = ctrl[f.key];
      if (c == null) continue;
      v[f.key] = f.type == 'int' ? (int.tryParse(c.text.trim()) ?? 0) : c.text.trim();
    }
    Navigator.pop(context, v);
  }

  Widget _field(F f) {
    switch (f.type) {
      case 'choice':
        return DropdownButtonFormField<String>(
          initialValue: f.options!.contains(v[f.key]) ? v[f.key] as String : null,
          decoration: InputDecoration(labelText: f.label),
          items: [
            for (final o in f.options!) DropdownMenuItem(value: o, child: Text(o))
          ],
          validator: (x) => f.required && x == null ? 'Seçim yap' : null,
          onChanged: (x) => v[f.key] = x,
        );
      case 'date':
        final s = v[f.key] as String?;
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: Text(s == null ? f.label : '${f.label}: ${trDate(parseDk(s))}'),
          trailing: s == null
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  tooltip: 'Tarihi kaldır',
                  onPressed: () => setState(() => v.remove(f.key))),
          onTap: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: s == null ? today : parseDk(s),
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
            );
            if (d != null) setState(() => v[f.key] = dk(d));
          },
        );
      case 'rating':
        final r = (v[f.key] ?? 0) as int;
        return Row(children: [
          Text(f.label),
          const SizedBox(width: 8),
          for (var i = 1; i <= 5; i++)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(i <= r ? Icons.star : Icons.star_border,
                  color: Colors.amber.shade700),
              tooltip: '$i puan',
              onPressed: () => setState(() => v[f.key] = i),
            ),
        ]);
      default:
        return TextFormField(
          controller: ctrl[f.key],
          decoration:
              InputDecoration(labelText: f.label, alignLabelWithHint: true),
          keyboardType: f.type == 'int' ? TextInputType.number : null,
          maxLines: f.type == 'multiline' ? 3 : 1,
          textCapitalization: TextCapitalization.sentences,
          validator: (x) {
            final t = (x ?? '').trim();
            if (f.required && t.isEmpty) return 'Bu alan boş olamaz';
            if (f.type == 'int' && t.isNotEmpty && int.tryParse(t) == null) {
              return 'Sayı gir';
            }
            return null;
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _key,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              for (final f in widget.fields)
                Padding(
                    padding: const EdgeInsets.only(bottom: 10), child: _field(f)),
              const SizedBox(height: 6),
              Row(children: [
                if (widget.canDelete)
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Sil'),
                    style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error),
                    onPressed: () => Navigator.pop(context, {'_delete': true}),
                  ),
                const Spacer(),
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Vazgeç')),
                const SizedBox(width: 8),
                FilledButton(onPressed: _save, child: const Text('Kaydet')),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// Başlıklı kart.
class Section extends StatelessWidget {
  const Section(this.title, {super.key, required this.child, this.trailing, this.onTap});
  final String title;
  final Widget child;
  final Widget? trailing;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(title,
                      style: Theme.of(context).textTheme.titleMedium)),
              ?trailing,
            ]),
            const SizedBox(height: 8),
            child,
          ]),
        ),
      ),
    );
  }
}

/// Ortasında yüzde yazan ilerleme halkası.
class Ring extends StatelessWidget {
  const Ring(this.value, {super.key, this.size = 72, this.color, this.label});
  final double value;
  final double size;
  final Color? color;
  final String? label;
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(fit: StackFit.expand, children: [
        CircularProgressIndicator(
          value: value.clamp(0, 1).toDouble(),
          strokeWidth: size / 9,
          color: c,
          backgroundColor: c.withValues(alpha: 0.15),
          strokeCap: StrokeCap.round,
        ),
        Center(
          child: Text(label ?? '%${(value.clamp(0, 1) * 100).round()}',
              style: TextStyle(
                  fontWeight: FontWeight.w700, fontSize: size / 4.2)),
        ),
      ]),
    );
  }
}

/// İnce ilerleme çubuğu.
class Bar extends StatelessWidget {
  const Bar(this.value, {super.key, this.color});
  final double value;
  final Color? color;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: value.clamp(0, 1).toDouble(),
          minHeight: 8,
          color: color,
          backgroundColor:
              (color ?? Theme.of(context).colorScheme.primary).withValues(alpha: 0.15),
        ),
      );
}

class Empty extends StatelessWidget {
  const Empty(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
            child: Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).hintColor))),
      );
}

Widget stars(int n) => Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++)
        Icon(i <= n ? Icons.star : Icons.star_border,
            size: 16, color: Colors.amber.shade700)
    ]);

/// Kategori ekranlarının ortak iskeleti: kategori renginde bir tema uygular.
class CatScaffold extends StatelessWidget {
  const CatScaffold(this.catId,
      {super.key, required this.body, this.fab, this.actions, this.bottom, this.tabs = 0});
  final String catId;
  final Widget body;
  final Widget? fab;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final int tabs;
  @override
  Widget build(BuildContext context) {
    final c = catOf(catId);
    final base = Theme.of(context);
    Widget s = Scaffold(
      appBar: AppBar(title: Text(c.name), actions: actions, bottom: bottom),
      body: body,
      floatingActionButton: fab,
    );
    if (tabs > 0) s = DefaultTabController(length: tabs, child: s);
    return Theme(
      data: base.copyWith(
          colorScheme: ColorScheme.fromSeed(
              seedColor: c.color, brightness: base.brightness)),
      child: s,
    );
  }
}
