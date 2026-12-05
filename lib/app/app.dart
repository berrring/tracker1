import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/account_repository.dart';
import '../data/demo_store.dart';
import '../data/family_repository.dart';
import '../data/mock_tracker_repository.dart';
import '../data/safe_zone.dart';
import '../features/accounts_screen.dart';
import '../features/activity_screen.dart';
import '../features/hardware_setup.dart';
import '../features/map_screen.dart';
import '../features/onboarding.dart';
import '../features/pairing.dart';
import '../features/places_screen.dart';
import '../features/settings_screen.dart';
import '../l10n/generated/app_localizations.dart';
import 'brand_mark.dart';
import 'design.dart';

// Flutter's stock framework labels fall back to Russian where Kyrgyz is
// unsupported. Salvus strings use the generated Kyrgyz delegate.
class _KyrgyzFrameworkFallback<T> extends LocalizationsDelegate<T> {
  const _KyrgyzFrameworkFallback(this.delegate);
  final LocalizationsDelegate<T> delegate;

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'ky' || delegate.isSupported(locale);

  @override
  Future<T> load(Locale locale) =>
      delegate.load(delegate.isSupported(locale) ? locale : const Locale('ru'));

  @override
  bool shouldReload(_KyrgyzFrameworkFallback<T> old) => false;
}

typedef AccountServices = ({
  AccountRepository accounts,
  FamilyRepository families,
});

class SafeTrackApp extends StatefulWidget {
  const SafeTrackApp({
    super.key,
    this.repository,
    this.store,
    this.interactiveMaps = false,
    this.accounts,
    this.families,
    this.connectAccounts,
  });
  final MockTrackerRepository? repository;
  final DemoStore? store;
  final bool interactiveMaps;
  final AccountRepository? accounts;
  final FamilyRepository? families;
  final Future<AccountServices> Function()? connectAccounts;

  @override
  State<SafeTrackApp> createState() => _SafeTrackAppState();
}

class _SafeTrackAppState extends State<SafeTrackApp> {
  final navigation = GlobalKey<NavigatorState>();
  bool accountOpen = false;
  late ThemeMode appearance = ThemeMode.values.firstWhere(
    (value) => value.name == store.read('appearance'),
    orElse: () => ThemeMode.system,
  );

  void setAppearance(ThemeMode value) {
    store.write('appearance', value.name);
    setState(() => appearance = value);
  }

  final accountConnection = ValueNotifier<Future<AccountServices>?>(null);
  AccountRepository? connectedAccount;
  late final store = widget.store ?? browserDemoStore();
  late final repo =
      widget.repository ?? MockTrackerRepository(store: store, tick: true);
  late Locale locale = switch (store.read('language')) {
    'en' => const Locale('en'),
    'ky' => const Locale('ky'),
    _ => const Locale('ru'),
  };

  @override
  void initState() {
    super.initState();
    widget.accounts?.addListener(openRecovery);
    if (widget.connectAccounts != null) connectAccounts();
    openRecovery();
  }

  void connectAccounts() {
    final connect = widget.connectAccounts;
    if (connect == null) return;
    final attempt = Future.sync(connect);
    accountConnection.value = attempt;
    attempt.then<void>((services) {
      if (!mounted) {
        if (services.accounts case final SupabaseAccountRepository account) {
          account.dispose();
        }
        return;
      }
      connectedAccount = services.accounts;
      connectedAccount?.addListener(openRecovery);
      openRecovery();
    }, onError: (Object _, StackTrace _) {});
  }

  bool get childMode => store.read('mode') == AppMode.child.name;

  Widget parentRoute(BuildContext context, Widget child) {
    if (!childMode) return child;
    return Scaffold(
      appBar: AppBar(title: Text(context.strings.childMode)),
      body: Center(child: Text(context.strings.childReadyHint)),
    );
  }

  void openRecovery() {
    if (childMode ||
        (connectedAccount ?? widget.accounts)?.recovering != true ||
        accountOpen) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !accountOpen) {
        navigation.currentState?.pushNamed('/account');
      }
    });
  }

  @override
  void dispose() {
    widget.accounts?.removeListener(openRecovery);
    connectedAccount?.removeListener(openRecovery);
    if (connectedAccount case final SupabaseAccountRepository account) {
      account.dispose();
    }
    accountConnection.dispose();
    if (widget.repository == null) repo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => context.strings.appName,
    debugShowCheckedModeBanner: false,
    theme: familyTheme(),
    darkTheme: familyTheme(Brightness.dark),
    themeMode: appearance,
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      _KyrgyzFrameworkFallback<MaterialLocalizations>(
        GlobalMaterialLocalizations.delegate,
      ),
      _KyrgyzFrameworkFallback<WidgetsLocalizations>(
        GlobalWidgetsLocalizations.delegate,
      ),
      _KyrgyzFrameworkFallback<CupertinoLocalizations>(
        GlobalCupertinoLocalizations.delegate,
      ),
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    navigatorKey: navigation,
    initialRoute: Uri.base.queryParameters['account'] == '1'
        ? '/account'
        : null,
    routes: {
      '/hardware': (context) =>
          parentRoute(context, const HardwareSetupScreen()),
      '/account': (context) => parentRoute(
        context,
        _AccountRoute(
          onVisibilityChanged: (value) => accountOpen = value,
          child: ValueListenableBuilder(
            valueListenable: accountConnection,
            builder: (context, future, _) => FutureBuilder(
              future: future,
              builder: (context, snapshot) => AccountsScreen(
                demoMode: store.read('demoMode') == 'true',
                accounts: snapshot.data?.accounts ?? widget.accounts,
                families: snapshot.data?.families ?? widget.families,
                connecting: snapshot.connectionState == ConnectionState.waiting,
                retryConnection: snapshot.hasError ? connectAccounts : null,
              ),
            ),
          ),
        ),
      ),
    },
    home: _ModeHome(
      store: store,
      repo: repo,
      interactiveMaps: widget.interactiveMaps,
      locale: locale,
      appearance: appearance,
      setAppearance: setAppearance,
      setLocale: (value) {
        store.write('language', value.languageCode);
        setState(() => locale = value);
      },
    ),
  );
}

class _AccountRoute extends StatefulWidget {
  const _AccountRoute({required this.child, required this.onVisibilityChanged});
  final Widget child;
  final ValueChanged<bool> onVisibilityChanged;

  @override
  State<_AccountRoute> createState() => _AccountRouteState();
}

class _AccountRouteState extends State<_AccountRoute> {
  @override
  void initState() {
    super.initState();
    widget.onVisibilityChanged(true);
  }

  @override
  void dispose() {
    widget.onVisibilityChanged(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _ModeHome extends StatefulWidget {
  const _ModeHome({
    required this.store,
    required this.repo,
    required this.interactiveMaps,
    required this.locale,
    required this.setLocale,
    required this.appearance,
    required this.setAppearance,
  });

  final DemoStore store;
  final MockTrackerRepository repo;
  final bool interactiveMaps;
  final Locale locale;
  final ValueChanged<Locale> setLocale;
  final ThemeMode appearance;
  final ValueChanged<ThemeMode> setAppearance;

  @override
  State<_ModeHome> createState() => _ModeHomeState();
}

class _ModeHomeState extends State<_ModeHome> {
  late AppMode? mode = switch (widget.store.read('mode')) {
    'parent' => AppMode.parent,
    'child' => AppMode.child,
    _ => null,
  };
  late List<SavedPlace> places = SavedPlace.restore(
    widget.store.read('places'),
    widget.store.read('zone'),
  );
  late bool demo = widget.store.read('demoMode') == 'true';

  void setDemo(bool value) {
    widget.store.write('demoMode', value.toString());
    setState(() => demo = value);
  }

  late bool childConnected = widget.store.read('childConnected') == 'true';

  void setMode(AppMode value) {
    if (mode != null) return;
    widget.store.write('mode', value.name);
    setState(() => mode = value);
  }

  void savePlaces(List<SavedPlace> value) {
    if (mode != AppMode.parent) return;
    widget.store.write('places', SavedPlace.encodeAll(value));
    setState(() => places = value);
  }

  void resetDemo() {
    final s = context.strings;
    savePlaces([
      for (final (stop, label) in [
        (SampleStop.home, s.sampleHome),
        (SampleStop.school, s.sampleSchool),
        (SampleStop.sports, s.sampleSports),
      ])
        SavedPlace(
          id: 'sample-${stop.name}',
          name: label,
          zone: SafeZone(
            center: MapPoint.fromDemoPosition(stop.x, stop.y),
            sideMeters: SafeZone.defaultSide,
          ),
        ),
    ]);
    widget.repo.resetDemo();
  }

  void setChildConnection(bool value) {
    widget.store.write('childConnected', value.toString());
    setState(() => childConnected = value);
  }

  Future<void> pair({required bool child}) async {
    final method = child
        ? PairingMethod.fromParent
        : await choosePairingMethod(context);
    if (!mounted || method == null) return;
    final code = await showDialog<String>(
      context: context,
      builder: (_) => PairingDialog(method: method),
    );
    if (!mounted || code == null) return;
    if (child) {
      setChildConnection(true);
    } else if (widget.repo.pair(code)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.strings.paired)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final languageMenu = PopupMenuButton<Locale>(
      tooltip: s.language,
      initialValue: widget.locale,
      onSelected: widget.setLocale,
      icon: const Icon(SafeIcons.language),
      itemBuilder: (_) => [
        PopupMenuItem(value: const Locale('ru'), child: Text(s.russian)),
        PopupMenuItem(value: const Locale('en'), child: Text(s.english)),
        PopupMenuItem(value: const Locale('ky'), child: Text(s.kyrgyz)),
      ],
    );
    if (mode == null) {
      return Onboarding(onComplete: setMode, languageMenu: languageMenu);
    }
    final appearanceMenu = AppearanceMenu(
      value: widget.appearance,
      onChanged: widget.setAppearance,
    );
    if (!demo) {
      final parent = mode == AppMode.parent;
      return Scaffold(
        appBar: AppBar(
          title: const _Wordmark(),
          actions: [appearanceMenu, languageMenu],
        ),
        body: SafeArea(
          child: PageList(
            maxWidth: 460,
            children: [
              const SizedBox(height: SafeSpace.xxxl),
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: BrandMark(size: 56),
              ),
              const SizedBox(height: SafeSpace.xl),
              Text(
                parent ? s.parentMode : s.childMode,
                style: context.type.labelLarge,
              ),
              const SizedBox(height: SafeSpace.sm),
              Text(s.noTracker, style: context.type.headlineMedium),
              const SizedBox(height: SafeSpace.md),
              Text(parent ? s.parentEmptyDetail : s.childEmptyDetail),
              const SizedBox(height: SafeSpace.xl),
              if (parent) ...[
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pushNamed('/account'),
                  icon: const Icon(Icons.group_outlined),
                  label: Text(s.familyAccount),
                ),
                const SizedBox(height: SafeSpace.sm),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pushNamed('/hardware'),
                  icon: const Icon(Icons.usb_rounded),
                  label: Text(s.parentTrackerSetup),
                ),
              ],
              TextButton.icon(
                onPressed: () => setDemo(true),
                icon: const Icon(SafeIcons.demo),
                label: Text(s.enterDemo),
              ),
            ],
          ),
        ),
      );
    }
    if (mode == AppMode.child) {
      return ChildConnectionScreen(
        appearanceMenu: appearanceMenu,
        onExitDemo: () => setDemo(false),
        connected: childConnected,
        onConnect: () => pair(child: true),
        onDisconnect: () => setChildConnection(false),
        languageMenu: languageMenu,
      );
    }
    return _ParentShell(
      repo: widget.repo,
      places: places,
      onSavePlaces: savePlaces,
      onResetDemo: resetDemo,
      onExitDemo: () => setDemo(false),
      appearanceMenu: appearanceMenu,
      interactiveMaps: widget.interactiveMaps,
      onPair: () => pair(child: false),
      languageMenu: languageMenu,
    );
  }
}

class _ParentShell extends StatefulWidget {
  const _ParentShell({
    required this.repo,
    required this.places,
    required this.onSavePlaces,
    required this.onResetDemo,
    required this.onExitDemo,
    required this.appearanceMenu,
    required this.interactiveMaps,
    required this.onPair,
    required this.languageMenu,
  });

  final MockTrackerRepository repo;
  final List<SavedPlace> places;
  final ValueChanged<List<SavedPlace>> onSavePlaces;
  final VoidCallback onResetDemo;
  final VoidCallback onExitDemo;
  final Widget appearanceMenu;
  final bool interactiveMaps;
  final VoidCallback onPair;
  final Widget languageMenu;

  @override
  State<_ParentShell> createState() => _ParentShellState();
}

class _ParentShellState extends State<_ParentShell> {
  int tab = 0;

  void select(int value) {
    if (value == tab) return;
    HapticFeedback.selectionClick();
    setState(() => tab = value);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final labels = [s.map, s.places, s.activityTitle, s.settings];
    const icons = [
      Icons.map_outlined,
      Icons.crop_square_rounded,
      Icons.timeline_rounded,
      Icons.settings_outlined,
    ];
    const selectedIcons = [
      Icons.map_rounded,
      Icons.crop_square_rounded,
      Icons.timeline_rounded,
      Icons.settings_rounded,
    ];
    final wide =
        MediaQuery.sizeOf(context).width >= SafeLayout.desktopBreakpoint;
    final screen = ListenableBuilder(
      listenable: widget.repo,
      builder: (context, _) => switch (tab) {
        0 => MapScreen(
          repo: widget.repo,
          places: widget.places,
          onPair: widget.onPair,
          onPlaces: () => select(1),
          brand: const _Wordmark(),
          interactiveMaps: widget.interactiveMaps,
        ),
        1 => PlacesScreen(
          repo: widget.repo,
          places: widget.places,
          onSave: widget.onSavePlaces,
          interactiveMaps: widget.interactiveMaps,
        ),
        2 => ActivityScreen(repo: widget.repo),
        _ => SettingsScreen(
          repo: widget.repo,
          onPair: widget.onPair,
          languageMenu: widget.languageMenu,
          onResetDemo: widget.onResetDemo,
          onExitDemo: widget.onExitDemo,
          appearanceMenu: widget.appearanceMenu,
        ),
      },
    );
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && tab != 0) select(0);
      },
      child: Scaffold(
        appBar: wide || tab == 0
            ? null
            : AppBar(
                automaticallyImplyLeading: false,
                centerTitle: false,
                title: Text(labels[tab]),
                actions: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: SafeSpace.md,
                    ),
                    child: Tag(s.demoModeLabel, SafeIcons.demo),
                  ),
                ],
              ),
        body: SafeArea(
          top: wide || tab == 0,
          bottom: wide,
          child: wide
              ? Row(
                  children: [
                    SizedBox(
                      key: const ValueKey('desktop-sidebar'),
                      width: SafeLayout.sidebarWidth,
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          border: BorderDirectional(
                            end: BorderSide(color: context.colors.line),
                          ),
                        ),
                        child: Material(
                          color: context.colors.surface,
                          child: ListView(
                            padding: const EdgeInsets.all(SafeSpace.lg),
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 8, bottom: 32),
                                child: _Wordmark(),
                              ),
                              Tag(s.demoModeLabel, SafeIcons.demo),
                              const SizedBox(height: SafeSpace.md),
                              for (
                                var index = 0;
                                index < labels.length;
                                index++
                              )
                                ListTile(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      SafeRadius.control,
                                    ),
                                  ),
                                  selected: index == tab,
                                  selectedTileColor:
                                      context.colors.primaryContainer,
                                  selectedColor: context.colors.primary,
                                  leading: Icon(
                                    index == tab
                                        ? selectedIcons[index]
                                        : icons[index],
                                  ),
                                  title: Text(labels[index]),
                                  onTap: () => select(index),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: screen),
                  ],
                )
              : screen,
        ),
        bottomNavigationBar: wide
            ? null
            : DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: context.colors.line)),
                ),
                child: NavigationBar(
                  selectedIndex: tab,
                  onDestinationSelected: select,
                  destinations: [
                    for (var index = 0; index < labels.length; index++)
                      NavigationDestination(
                        icon: Icon(icons[index]),
                        selectedIcon: Icon(
                          selectedIcons[index],
                          color: context.colors.primary,
                        ),
                        label: labels[index],
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const BrandMark(size: 26),
      const SizedBox(width: 10),
      Text(
        context.strings.appName,
        style: context.type.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ],
  );
}
