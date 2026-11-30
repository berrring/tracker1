import 'package:material_ui/material_ui.dart';

import '../data/account_repository.dart';
import '../data/demo_store.dart';
import '../data/family_repository.dart';
import '../data/mock_tracker_repository.dart';
import '../data/safe_zone.dart';
import '../features/accounts_screen.dart';
import '../features/hardware_setup.dart';
import '../features/map_screen.dart';
import '../features/onboarding.dart';
import '../features/pairing.dart';
import '../features/places_screen.dart';
import '../features/settings_screen.dart';
import '../l10n/generated/app_localizations.dart';
import 'brand_mark.dart';
import 'design.dart';

class SafeTrackApp extends StatefulWidget {
  const SafeTrackApp({
    super.key,
    this.repository,
    this.store,
    this.interactiveMaps = false,
    this.accounts,
    this.families,
  });
  final MockTrackerRepository? repository;
  final DemoStore? store;
  final bool interactiveMaps;
  final AccountRepository? accounts;
  final FamilyRepository? families;

  @override
  State<SafeTrackApp> createState() => _SafeTrackAppState();
}

class _SafeTrackAppState extends State<SafeTrackApp> {
  final navigation = GlobalKey<NavigatorState>();
  bool accountOpen = false;
  late final store = widget.store ?? browserDemoStore();
  late final repo = widget.repository ?? MockTrackerRepository(store: store);
  late Locale locale = switch (store.read('language')) {
    'en' => const Locale('en'),
    'ky' => const Locale('ky'),
    _ => const Locale('ru'),
  };

  @override
  void initState() {
    super.initState();
    widget.accounts?.addListener(openRecovery);
    openRecovery();
  }

  void openRecovery() {
    if (widget.accounts?.recovering != true || accountOpen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !accountOpen) {
        navigation.currentState?.pushNamed('/account');
      }
    });
  }

  @override
  void dispose() {
    widget.accounts?.removeListener(openRecovery);
    if (widget.repository == null) repo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => context.strings.appName,
    debugShowCheckedModeBanner: false,
    theme: familyTheme(),
    locale: locale.languageCode == 'ky' ? const Locale('ru') : locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    navigatorKey: navigation,
    initialRoute: Uri.base.queryParameters['account'] == '1'
        ? '/account'
        : null,
    routes: {
      '/hardware': (_) => const HardwareSetupScreen(),
      '/account': (_) => _AccountRoute(
        onVisibilityChanged: (value) => accountOpen = value,
        child: AccountsScreen(
          accounts: widget.accounts,
          families: widget.families,
        ),
      ),
    },
    home: _ModeHome(
      store: store,
      repo: repo,
      interactiveMaps: widget.interactiveMaps,
      accountsEnabled: widget.accounts != null,
      locale: locale,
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
    required this.accountsEnabled,
    required this.locale,
    required this.setLocale,
  });

  final DemoStore store;
  final MockTrackerRepository repo;
  final bool interactiveMaps;
  final bool accountsEnabled;
  final Locale locale;
  final ValueChanged<Locale> setLocale;

  @override
  State<_ModeHome> createState() => _ModeHomeState();
}

class _ModeHomeState extends State<_ModeHome> {
  late AppMode? mode = switch (widget.store.read('mode')) {
    'parent' => AppMode.parent,
    'child' => AppMode.child,
    _ => null,
  };
  late SafeZone? zone = SafeZone.decode(widget.store.read('zone'));
  late bool childConnected = widget.store.read('childConnected') == 'true';
  bool choosingMode = false;

  void setMode(AppMode value) {
    widget.store.write('mode', value.name);
    setState(() {
      mode = value;
      choosingMode = false;
    });
  }

  void saveZone(SafeZone? value) {
    widget.store.write('zone', value?.encode() ?? '');
    setState(() => zone = value);
  }

  void setChildConnection(bool value) {
    widget.store.write('childConnected', value.toString());
    setState(() => childConnected = value);
  }

  void switchMode() {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    setState(() => choosingMode = true);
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
    if (mode == null || choosingMode) {
      return Onboarding(
        initialMode: mode,
        onComplete: setMode,
        onCancel: choosingMode
            ? () => setState(() => choosingMode = false)
            : null,
        languageMenu: languageMenu,
      );
    }
    if (mode == AppMode.child) {
      return ChildConnectionScreen(
        connected: childConnected,
        onConnect: () => pair(child: true),
        onDisconnect: () => setChildConnection(false),
        onSwitchMode: switchMode,
        languageMenu: languageMenu,
      );
    }
    return _ParentShell(
      repo: widget.repo,
      zone: zone,
      onSaveZone: saveZone,
      interactiveMaps: widget.interactiveMaps,
      accountsEnabled: widget.accountsEnabled,
      onSwitchMode: switchMode,
      onPair: () => pair(child: false),
      languageMenu: languageMenu,
    );
  }
}

class _ParentShell extends StatefulWidget {
  const _ParentShell({
    required this.repo,
    required this.zone,
    required this.onSaveZone,
    required this.interactiveMaps,
    required this.accountsEnabled,
    required this.onPair,
    required this.onSwitchMode,
    required this.languageMenu,
  });

  final MockTrackerRepository repo;
  final SafeZone? zone;
  final ValueChanged<SafeZone?> onSaveZone;
  final bool interactiveMaps;
  final bool accountsEnabled;
  final VoidCallback onPair;
  final VoidCallback onSwitchMode;
  final Widget languageMenu;

  @override
  State<_ParentShell> createState() => _ParentShellState();
}

class _ParentShellState extends State<_ParentShell> {
  int tab = 0;

  void select(int value) => setState(() => tab = value);

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final labels = [s.map, s.places, s.settings];
    const icons = [
      Icons.map_outlined,
      Icons.crop_square_rounded,
      Icons.settings_outlined,
    ];
    const selectedIcons = [
      Icons.map_rounded,
      Icons.crop_square_rounded,
      Icons.settings_rounded,
    ];
    final wide =
        MediaQuery.sizeOf(context).width >= SafeLayout.desktopBreakpoint;
    final screen = ListenableBuilder(
      listenable: widget.repo,
      builder: (context, _) => switch (tab) {
        0 => MapScreen(
          repo: widget.repo,
          zone: widget.zone,
          onPair: widget.onPair,
          onPlaces: () => select(1),
          interactiveMaps: widget.interactiveMaps,
        ),
        1 => PlacesScreen(
          repo: widget.repo,
          zone: widget.zone,
          onSave: widget.onSaveZone,
          interactiveMaps: widget.interactiveMaps,
        ),
        _ => SettingsScreen(
          repo: widget.repo,
          accountsEnabled: widget.accountsEnabled,
          onPair: widget.onPair,
          onSwitchMode: widget.onSwitchMode,
          languageMenu: widget.languageMenu,
        ),
      },
    );
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && tab != 0) select(0);
      },
      child: Scaffold(
        appBar: wide
            ? null
            : AppBar(
                automaticallyImplyLeading: false,
                centerTitle: false,
                title: tab == 0 ? const _Wordmark() : Text(labels[tab]),
              ),
        body: SafeArea(
          top: wide,
          bottom: wide,
          child: wide
              ? Row(
                  children: [
                    SizedBox(
                      key: const ValueKey('desktop-sidebar'),
                      width: SafeLayout.sidebarWidth,
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: const BoxDecoration(
                          border: BorderDirectional(
                            end: BorderSide(color: line),
                          ),
                        ),
                        child: Material(
                          color: surface,
                          child: ListView(
                            padding: const EdgeInsets.all(SafeSpace.lg),
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 8, bottom: 32),
                                child: _Wordmark(),
                              ),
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
                                  selectedTileColor: primaryContainer,
                                  selectedColor: primary,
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
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: line)),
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
                          color: primary,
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
    children: [
      const BrandMark(size: 32),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          'SafeTrack',
          overflow: TextOverflow.ellipsis,
          style: context.type.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}
