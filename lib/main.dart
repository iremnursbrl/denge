// Denge - hayatın tüm alanlarını tek yerden takip eden uygulama.
// Bu dosya: uygulamanın başlangıcı, giriş ekranı ve dört ana sekme
// (Bugün, Kategoriler, Denge, Profil).
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'backends.dart';
import 'core.dart';
import 'firebase_options.dart';
import 'ibadet.dart';
import 'kultur.dart';
import 'ogrenme.dart';
import 'spor.dart';
import 'tasks.dart';
import 'ui.dart';

late Auth auth;

/// Kayıt sırasında girilen ad, veriler ilk kez yüklenirken kullanılır.
String? pendingName;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase ayarları girilmişse gerçek giriş ve bulut veritabanı kullanılır,
  // girilmemişse uygulama örnek verilerle demo modunda açılır.
  if (firebaseConfigured) {
    await Firebase.initializeApp(options: firebaseOptions);
    auth = FirebaseAuthService();
  } else {
    auth = DemoAuth();
  }
  runApp(const DengeApp());
}

class DengeApp extends StatelessWidget {
  const DengeApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Denge',
      debugShowCheckedModeBanner: false,
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D6B)),
        inputDecorationTheme:
            const InputDecorationTheme(border: OutlineInputBorder()),
      ),
      home: const AuthGate(),
    );
  }
}

/// Kullanıcı giriş yapmışsa ana ekranı, yapmamışsa giriş ekranını gösterir.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? loadedUid;
  Object? error;

  @override
  void initState() {
    super.initState();
    auth.addListener(_changed);
    _changed();
  }

  @override
  void dispose() {
    auth.removeListener(_changed);
    super.dispose();
  }

  Future<void> _changed() async {
    final uid = auth.uid;
    if (uid == null) {
      setState(() => loadedUid = null);
      return;
    }
    if (uid == loadedUid) return;
    setState(() => error = null);
    try {
      final s = Store(
          firebaseConfigured ? FirestoreBackend(uid) : MemoryBackend(),
          firstName: pendingName);
      pendingName = null;
      await s.load();
      store = s;
      if (mounted) setState(() => loadedUid = uid);
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (auth.uid == null) return const LoginScreen();
    if (error != null) {
      return Scaffold(
          body: Center(
              child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Veriler yüklenemedi.\n$error', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: _changed, child: const Text('Tekrar dene')),
          TextButton(onPressed: auth.signOut, child: const Text('Çıkış yap')),
        ]),
      )));
    }
    if (loadedUid != auth.uid) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return const HomeShell();
  }
}

// ======================= Giriş / Kayıt =======================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController(), pass = TextEditingController();
  final name = TextEditingController();
  bool register = false, busy = false, hide = true;
  String? error;

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (register) {
        if (name.text.trim().isEmpty) throw 'Adını yaz.';
        pendingName = name.text.trim();
        await auth.signUp(email.text.trim(), pass.text);
      } else {
        await auth.signIn(email.text.trim(), pass.text);
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(Icons.balance, size: 64, color: cs.primary),
                    const SizedBox(height: 8),
                    Text('Denge',
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineLarge
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const Text('Hayatının tüm alanları tek yerde',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 32),
                    if (register) ...[
                      TextField(
                        controller: name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                            labelText: 'Adın',
                            prefixIcon: Icon(Icons.person_outline)),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                          labelText: 'E-posta',
                          prefixIcon: Icon(Icons.mail_outline)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: pass,
                      obscureText: hide,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Şifre',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                            icon: Icon(
                                hide ? Icons.visibility : Icons.visibility_off),
                            tooltip: hide ? 'Şifreyi göster' : 'Şifreyi gizle',
                            onPressed: () => setState(() => hide = !hide)),
                      ),
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(error!, style: TextStyle(color: cs.error)),
                      ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: busy ? null : _submit,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(register ? 'Kayıt ol' : 'Giriş yap'),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        register = !register;
                        error = null;
                      }),
                      child: Text(register
                          ? 'Zaten hesabım var, giriş yap'
                          : 'Hesabın yok mu? Kayıt ol'),
                    ),
                    if (!firebaseConfigured)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                            'Demo modu: herhangi bir e-posta ve en az 6 karakterli '
                            'şifreyle girilir, veriler kaydedilmez.',
                            textAlign: TextAlign.center),
                      ),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================= Ana iskelet =======================
void openCategory(BuildContext context, String id) {
  final Widget page = switch (id) {
    'ibadet' => const IbadetScreen(),
    'is' || 'okul' => TaskScreen(id),
    'spor' => const SporScreen(),
    'kultur' => const KulturScreen(),
    _ => const OgrenmeScreen(),
  };
  Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    const titles = ['Bugün', 'Kategoriler', 'Denge', 'Profil'];
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(titles[tab])),
        body: const [TodayTab(), CategoriesTab(), BalanceTab(), ProfileTab()][tab],
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.today), label: 'Bugün'),
            NavigationDestination(
                icon: Icon(Icons.grid_view), label: 'Kategoriler'),
            NavigationDestination(icon: Icon(Icons.balance), label: 'Denge'),
            NavigationDestination(
                icon: Icon(Icons.person_outline), label: 'Profil'),
          ],
        ),
      ),
    );
  }
}

// ======================= Bugün =======================
class TodayTab extends StatelessWidget {
  const TodayTab({super.key});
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
    final zikirler = store.of('zikir');
    final zDone = zikirler
        .where((z) => store.zikirCount(z['id']) >= (z['target'] as int))
        .length;
    final reading = store.of('book').where((b) => b['status'] == 1).toList();
    final water = store.dayInt(today, 'water'), wGoal = store.geti('waterGoal');
    final lang = store.dayInt(today, 'lang'), lGoal = store.geti('langGoal');
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name.isEmpty ? hello : '$hello, $name',
                  style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              Text('${gunler[today.weekday - 1]}, ${trDate(today)}'),
            ]),
          ),
          Ring(store.todayProgress),
        ]),
      ),
      if (neglected.isNotEmpty)
        Card(
          margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          color: cs.tertiaryContainer,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Bu hafta ihmal ettiklerin',
                  style: tt.titleMedium?.copyWith(color: cs.onTertiaryContainer)),
              for (final c in neglected)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(c.icon, color: cs.onTertiaryContainer),
                  title: Text(c.name),
                  subtitle: Text('Haftalık puan: %${(store.score(c.id)! * 100).round()}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openCategory(context, c.id),
                ),
            ]),
          ),
        ),
      Section('Namaz',
          trailing: Text('${store.prayerCount(today)}/5'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final n in namazlar)
                FilterChip(
                  label: Text(n),
                  selected: store.prayed(today, n),
                  onSelected: (_) => store.togglePrayer(today, n),
                ),
            ]),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => openCategory(context, 'ibadet'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                    'Zikir $zDone/${zikirler.length}  •  '
                    'Kur\'an ${store.dayInt(today, 'quran')}/${store.geti('quranGoal')} sayfa  •  '
                    'Hadis ${store.hadisToday ? 'okundu' : 'bekliyor'}  ›',
                    style: TextStyle(color: cs.primary)),
              ),
            ),
          ])),
      Section('Bugünün görevleri',
          trailing: Text('${tasks.where((t) => t['status'] == 2).length}/${tasks.length}'),
          child: Column(children: [
            if (tasks.isEmpty)
              const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Bugün için iş ya da okul görevi yok.')),
            for (final t in tasks) TaskTile(t, showCat: true),
          ])),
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
      Section('Su ve yabancı dil',
          child: Column(children: [
            Row(children: [
              const Icon(Icons.water_drop_outlined),
              const SizedBox(width: 8),
              Expanded(child: Text('Su: $water / $wGoal bardak')),
              FilledButton.tonal(
                  onPressed: () => store.addWater(1), child: const Text('+1')),
            ]),
            const SizedBox(height: 6),
            Bar(water / wGoal, color: catOf('spor').color),
            const SizedBox(height: 12),
            Row(children: [
              const Icon(Icons.translate),
              const SizedBox(width: 8),
              Expanded(
                  child: Text('${store.settings['lang']}: $lang / $lGoal dk')),
              FilledButton.tonal(
                  onPressed: () => store.addLang(5), child: const Text('+5 dk')),
            ]),
            const SizedBox(height: 6),
            Bar(lang / lGoal, color: catOf('ogrenme').color),
          ])),
      for (final b in reading.take(1))
        Section('Okuduğun kitap',
            onTap: () => openCategory(context, 'kultur'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(b['title'], style: tt.titleSmall),
              if ((b['pages'] ?? 0) > 0) ...[
                const SizedBox(height: 6),
                Bar(b['page'] / b['pages'], color: catOf('kultur').color),
                Text('Sayfa ${b['page']} / ${b['pages']}'),
              ],
            ])),
    ]);
  }
}

// ======================= Kategoriler =======================
class CategoriesTab extends StatelessWidget {
  const CategoriesTab({super.key});
  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: MediaQuery.of(context).size.width > 700 ? 3 : 2,
      padding: const EdgeInsets.all(12),
      childAspectRatio: 0.95,
      children: [
        for (final c in categories)
          Card(
            clipBehavior: Clip.antiAlias,
            elevation: 0,
            color: Color.alphaBlend(c.color.withValues(alpha: 0.14),
                Theme.of(context).colorScheme.surface),
            child: InkWell(
              onTap: () => openCategory(context, c.id),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(c.icon, color: c.color, size: 30),
                        const Spacer(),
                        Ring(store.score(c.id) ?? 0,
                            size: 46,
                            color: c.color,
                            label: store.score(c.id) == null ? '–' : null),
                      ]),
                      const Spacer(),
                      Text(c.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      Text(c.subtitle,
                          style: Theme.of(context).textTheme.bodySmall),
                    ]),
              ),
            ),
          ),
      ],
    );
  }
}

// ======================= Denge =======================
class BalanceTab extends StatelessWidget {
  const BalanceTab({super.key});
  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final ws = weekStart(today);
    final low = store.neglected.map((c) => c.id).toSet();
    final scored = [
      for (final c in categories)
        if (store.score(c.id) != null) store.score(c.id)!
    ];
    final avg = scored.isEmpty ? 0.0 : scored.reduce((a, b) => a + b) / scored.length;
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      Section('Haftalık denge',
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
      Section('Kategori puanları',
          child: Column(children: [
            for (final c in categories)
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
                              size: 18,
                              color: Theme.of(context).colorScheme.error),
                        ),
                      Text(
                          store.score(c.id) == null
                              ? 'Bu hafta görev yok'
                              : '%${(store.score(c.id)! * 100).round()}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 6),
                    Bar(store.score(c.id) ?? 0, color: c.color),
                  ]),
                ),
              ),
          ])),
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

// ======================= Profil =======================
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) {
    final name = '${store.settings['name'] ?? ''}';
    return ListView(children: [
      const SizedBox(height: 16),
      CircleAvatar(
          radius: 40,
          child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
              style: const TextStyle(fontSize: 32))),
      const SizedBox(height: 8),
      Text(name.isEmpty ? 'Adını ekle' : name,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge),
      Text(auth.email ?? '', textAlign: TextAlign.center),
      const SizedBox(height: 16),
      ListTile(
        leading: const Icon(Icons.badge_outlined),
        title: const Text('Adımı düzenle'),
        onTap: () async {
          final r = await showForm(context,
              title: 'Ad',
              initial: {'name': name},
              fields: const [F('name', 'Adın', required: true)]);
          if (r != null) store.setSetting('name', r['name']);
        },
      ),
      ListTile(
        leading: const Icon(Icons.flag_outlined),
        title: const Text('Hedeflerim'),
        subtitle: Text(
            'Kur\'an ${store.geti('quranGoal')} sayfa  •  Su ${store.geti('waterGoal')} bardak  •  '
            'Spor ${store.geti('exerciseGoal')} gün  •  Dil ${store.geti('langGoal')} dk'),
        onTap: () async {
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
        },
      ),
      ListTile(
        leading: const Icon(Icons.info_outline),
        title: const Text('Hakkında'),
        subtitle: Text(firebaseConfigured
            ? 'Denge 1.0  •  Veriler Firebase üzerinde saklanır'
            : 'Denge 1.0  •  Demo modu'),
      ),
      const Divider(),
      ListTile(
        leading: const Icon(Icons.logout),
        title: const Text('Çıkış yap'),
        onTap: auth.signOut,
      ),
    ]);
  }
}
