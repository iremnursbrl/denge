// Denge - hayatın tüm alanlarını tek yerden takip eden uygulama.
// Bu dosya: uygulamanın başlangıcı, giriş ekranı ve ana iskelet
// (alt gezinme çubuğu ve yan menü).
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'backends.dart';
import 'core.dart';
import 'extras.dart';
import 'firebase_options.dart';
import 'home.dart';
import 'prayer.dart';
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
    prayerFetcher = fetchPrayerTimes;
  } else {
    auth = DemoAuth();
    prayerFetcher = samplePrayerTimes;
  }
  runApp(const DengeApp());
}

class DengeApp extends StatelessWidget {
  const DengeApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'Denge',
        debugShowCheckedModeBanner: false,
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        themeMode: mode,
        home: const AuthGate(),
      ),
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
      themeMode.value = ThemeMode.values[s.geti('theme').clamp(0, 2)];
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
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    const titles = ['Denge', 'Kategoriler', 'Takvim', 'Denge puanı', 'Daha Fazla'];
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final pages = [
          const TodayTab(),
          const CategoriesTab(),
          const CalendarTab(),
          const BalanceTab(),
          MoreTab(email: auth.email ?? '', onSignOut: auth.signOut),
        ];
        return Scaffold(
          appBar: AppBar(
            title: tab == 0
                ? Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.balance,
                        color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 8),
                    const Text('Denge'),
                  ])
                : Text(titles[tab]),
            actions: [
              IconButton(
                  icon: const Icon(Icons.timer_outlined),
                  tooltip: 'Odak zamanlayıcı',
                  onPressed: () => go(context, const FocusScreen())),
            ],
          ),
          drawer: _Menu(onTab: (i) => setState(() => tab = i)),
          // Sekme değişince içerik yumuşak bir geçişle yenilenir.
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.03), end: Offset.zero)
                      .animate(a),
                  child: child),
            ),
            child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Bugün'),
              NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view_rounded),
                  label: 'Kategoriler'),
              NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month),
                  label: 'Takvim'),
              NavigationDestination(
                  icon: Icon(Icons.insights_outlined),
                  selectedIcon: Icon(Icons.insights),
                  label: 'Denge'),
              NavigationDestination(
                  icon: Icon(Icons.widgets_outlined),
                  selectedIcon: Icon(Icons.widgets),
                  label: 'Daha Fazla'),
            ],
          ),
        );
      },
    );
  }
}

/// Soldan açılan yan menü: kategoriler ve araçlar renkli ikonlarla listelenir.
class _Menu extends StatelessWidget {
  const _Menu({required this.onTab});
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget item(IconData icon, Color color, String title, String sub,
            VoidCallback onTap) =>
        ListTile(
          leading: IconBox(icon, color),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(sub),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.pop(context);
            onTap();
          },
        );
    return Drawer(
      child: SafeArea(
        child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
            child: Row(children: [
              Icon(Icons.balance, color: cs.primary, size: 30),
              const SizedBox(width: 10),
              Text('Denge',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const Spacer(),
              IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Menüyü kapat',
                  onPressed: () => Navigator.pop(context)),
            ]),
          ),
          for (final c in store.allCats)
            item(c.icon, c.color, c.name, c.subtitle,
                () => openCategory(context, c.id)),
          const Divider(),
          item(Icons.timer_outlined, const Color(0xFFE8590C), 'Odak zamanlayıcı',
              'Süre tut ve kaydet', () => go(context, const FocusScreen())),
          item(Icons.access_time, const Color(0xFF2E7D6B), 'Namaz vakitleri',
              '${store.settings['city']}', () => go(context, const PrayerTimesScreen())),
          item(Icons.calendar_month_outlined, const Color(0xFF1C7ED6), 'Takvim',
              'Aylık görünüm', () => onTab(2)),
          item(Icons.insights_outlined, const Color(0xFF5F3DC4), 'Denge puanı',
              'Haftalık karşılaştırma ve seriler', () => onTab(3)),
          item(Icons.settings_outlined, const Color(0xFF495057), 'Ayarlar',
              'Hedefler, şehir, tema', () => onTab(4)),
        ]),
      ),
    );
  }
}
