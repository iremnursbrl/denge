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

/// Ortasında yüzde yazan, değeri değişince animasyonla dolan ilerleme halkası.
class Ring extends StatelessWidget {
  const Ring(this.value,
      {super.key, this.size = 72, this.color, this.label, this.onColor});
  final double value;
  final double size;
  final Color? color;
  final String? label;

  /// Renkli bir zemin üzerinde kullanılırken yazı ve halka rengi.
  final Color? onColor;
  @override
  Widget build(BuildContext context) {
    final c = onColor ?? color ?? Theme.of(context).colorScheme.primary;
    final v = value.isNaN ? 0.0 : value.clamp(0, 1).toDouble();
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: v),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, x, _) => Stack(fit: StackFit.expand, children: [
          CircularProgressIndicator(
            value: x,
            strokeWidth: size / 9,
            color: c,
            backgroundColor: c.withValues(alpha: 0.18),
            strokeCap: StrokeCap.round,
          ),
          Center(
            child: Text(label ?? '%${(x * 100).round()}',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: size / 4.2,
                    color: onColor)),
          ),
        ]),
      ),
    );
  }
}

/// İnce, animasyonlu ilerleme çubuğu.
class Bar extends StatelessWidget {
  const Bar(this.value, {super.key, this.color, this.height = 8});
  final double value;
  final Color? color;
  final double height;
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    final v = value.isNaN ? 0.0 : value.clamp(0, 1).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: v),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, x, _) => LinearProgressIndicator(
          value: x,
          minHeight: height,
          color: c,
          backgroundColor: c.withValues(alpha: 0.15),
        ),
      ),
    );
  }
}

/// İçeriği aşağıdan hafifçe kayarak ve belirerek getirir. [index] büyüdükçe
/// gecikme artar; böylece kartlar sırayla görünür.
class Appear extends StatelessWidget {
  const Appear({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;
  @override
  Widget build(BuildContext context) {
    final delay = (index * 0.12).clamp(0.0, 0.6);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Interval(delay, 1, curve: Curves.easeOutCubic),
      builder: (context, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 18 * (1 - t)), child: c),
      ),
      child: child,
    );
  }
}

/// Renkli, yuvarlak köşeli ikon kutusu (menülerde ve kutucuklarda).
class IconBox extends StatelessWidget {
  const IconBox(this.icon, this.color, {super.key, this.size = 44, this.filled = false});
  final IconData icon;
  final Color color;
  final double size;
  final bool filled;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: filled ? color : color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Icon(icon, color: filled ? Colors.white : color, size: size * 0.5),
      );
}

/// Renkli zeminli, dokunulabilir kutucuk ("Daha Fazla" ve Kategoriler ekranı).
class Tile extends StatelessWidget {
  const Tile(
      {super.key,
      required this.icon,
      required this.color,
      required this.title,
      this.subtitle,
      this.trailing,
      required this.onTap});
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Material(
      color: Color.alphaBlend(
          color.withValues(alpha: 0.13), Theme.of(context).colorScheme.surface),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconBox(icon, color, filled: true),
              const Spacer(),
              ?trailing,
            ]),
            const Spacer(),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            if (subtitle != null)
              Text(subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(color: color)),
          ]),
        ),
      ),
    );
  }
}

/// Ekranlar arası geçiş: yeni ekran sağdan hafifçe kayarak ve belirerek gelir.
class SoftTransitions extends PageTransitionsBuilder {
  const SoftTransitions();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondary, Widget child) {
    final a = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position:
            Tween(begin: const Offset(0.10, 0), end: Offset.zero).animate(a),
        child: child,
      ),
    );
  }
}

/// Açık ve koyu tema. Tek bir ana renkten türetilir.
ThemeData appTheme(Brightness b) {
  final dark = b == Brightness.dark;
  var cs = ColorScheme.fromSeed(seedColor: const Color(0xFF4F46E5), brightness: b);
  // Açık temada ana renk, türetilen soluk ton yerine canlı hâliyle kullanılır.
  if (!dark) cs = cs.copyWith(primary: const Color(0xFF4F46E5));
  return ThemeData(
    colorScheme: cs,
    scaffoldBackgroundColor: dark ? const Color(0xFF111318) : const Color(0xFFF3F4F8),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF111318) : const Color(0xFFF3F4F8),
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: TextStyle(
          fontSize: 20, fontWeight: FontWeight.w700, color: cs.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? const Color(0xFF1C1F26) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: SoftTransitions(),
      TargetPlatform.iOS: SoftTransitions(),
      TargetPlatform.linux: SoftTransitions(),
      TargetPlatform.macOS: SoftTransitions(),
      TargetPlatform.windows: SoftTransitions(),
    }),
  );
}

/// Seçili tema (0 = sistem, 1 = açık, 2 = koyu). Ayarlardan değiştirilir.
final themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);
const themeNames = ['Sistem ayarı', 'Açık', 'Koyu'];

void go(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));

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
    final cs = ColorScheme.fromSeed(seedColor: c.color, brightness: base.brightness);
    return Theme(
      data: base.copyWith(
        colorScheme: cs,
        appBarTheme: base.appBarTheme.copyWith(
            titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(color: cs.onSurface)),
      ),
      child: s,
    );
  }
}
