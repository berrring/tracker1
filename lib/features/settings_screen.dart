import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app/design.dart';
import '../data/mock_tracker_repository.dart';
import 'device_sos.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.repo,
    required this.onPair,
    required this.onResetDemo,
    required this.languageMenu,
    required this.appearanceMenu,
    required this.onExitDemo,
  });

  final MockTrackerRepository repo;
  final VoidCallback onPair;
  final VoidCallback onResetDemo;
  final Widget languageMenu;
  final Widget appearanceMenu;
  final VoidCallback onExitDemo;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return PageList(
      storageKey: const PageStorageKey('settings'),
      children: [
        if (MediaQuery.sizeOf(context).width >= SafeLayout.desktopBreakpoint)
          SectionHeading(s.settings, ''),
        _SettingsGroup(
          s.settingsAccount,
          children: [
            _SettingsAction(
              icon: Icons.group_outlined,
              title: s.familyAccount,
              onTap: () => Navigator.of(context).pushNamed('/account'),
            ),
          ],
        ),
        _SettingsGroup(
          s.settingsDeviceGroup,
          children: [
            _SettingsAction(
              icon: SafeIcons.addTracker,
              title: s.pairTracker,
              onTap: onPair,
            ),
          ],
        ),
        _SettingsGroup(
          s.settingsPreferences,
          children: [
            ListTile(
              leading: Icon(
                Icons.translate_rounded,
                color: context.colors.primary,
              ),
              title: Text(s.language),
              trailing: languageMenu,
            ),
            ListTile(
              leading: const Icon(Icons.brightness_6_outlined),
              title: Text(s.appearance),
              trailing: appearanceMenu,
            ),
            SwitchListTile(
              title: Text(s.notifyBattery),
              value: repo.notifyBattery,
              onChanged: (value) => repo.changePreferences(battery: value),
            ),
            SwitchListTile(
              title: Text(s.notifyNetwork),
              value: repo.notifyNetwork,
              onChanged: (value) => repo.changePreferences(network: value),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(s.notifyDetail, style: context.type.bodySmall),
            ),
          ],
        ),
        _SettingsGroup(
          s.settingsPrivacy,
          children: [
            ListTile(
              leading: Icon(Icons.lock_outline, color: context.colors.primary),
              title: Text(s.parentMode),
              subtitle: Text(s.roleLocked),
            ),
            ListTile(
              leading: Icon(SafeIcons.demo, color: context.colors.primary),
              title: Text(s.demoSource),
              subtitle: Text(s.settingsDemoPrivacy),
            ),
          ],
        ),
        _SettingsGroup(
          s.settingsSupport,
          children: [
            _SettingsAction(
              icon: Icons.logout_rounded,
              title: s.exitDemo,
              onTap: onExitDemo,
            ),
            _SettingsAction(
              icon: Icons.info_outline,
              title: s.settingsAbout,
              onTap: () => showAboutDialog(
                context: context,
                applicationName: s.appName,
                applicationLegalese: s.settingsDemoPrivacy,
              ),
            ),
            _SettingsAction(
              icon: Icons.tune_rounded,
              title: s.developerTools,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) =>
                      _DeveloperTools(repo: repo, onResetDemo: onResetDemo),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup(this.title, {required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: SafeSpace.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: SafeSpace.sm),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: context.type.titleMedium?.copyWith(
                color: context.colors.muted,
              ),
            ),
          ),
        ),
        Material(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(SafeRadius.card),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    ),
  );
}

class _DeveloperTools extends StatelessWidget {
  const _DeveloperTools({required this.repo, required this.onResetDemo});
  final VoidCallback onResetDemo;
  final MockTrackerRepository repo;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return Scaffold(
      appBar: AppBar(title: Text(s.developerTools)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(SafeSpace.lg),
          child: OutlinedButton.icon(
            icon: const Icon(Icons.restart_alt_rounded),
            label: Text(s.resetDemo),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialog) => AlertDialog(
                  scrollable: true,
                  title: Text(s.resetDemo),
                  content: Text(s.resetDemoHint),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: Text(s.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: Text(s.resetDemo),
                    ),
                  ],
                ),
              );
              if (confirmed != true || !context.mounted) return;
              HapticFeedback.selectionClick();
              onResetDemo();
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(s.demoResetDone)));
            },
          ),
        ),
      ),
      body: SafeArea(
        child: PageList(
          children: [
            Text(s.demoDeviceNotice),
            const SizedBox(height: SafeSpace.lg),
            _SettingsGroup(
              s.settingsDeviceGroup,
              children: [
                _SettingsAction(
                  icon: Icons.usb_rounded,
                  title: s.hardwareOpen,
                  onTap: () => Navigator.of(context).pushNamed('/hardware'),
                ),
                _SettingsAction(
                  icon: Icons.science_outlined,
                  title: s.sampleTools,
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (context) => Scaffold(
                        appBar: AppBar(title: Text(s.sampleTools)),
                        body: SafeArea(
                          child: ListenableBuilder(
                            listenable: repo,
                            builder: (_, _) => DeviceScreen(repo: repo),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsAction extends StatelessWidget {
  const _SettingsAction({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: context.colors.primary),
    title: Text(title),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}

class ChildConnectionScreen extends StatelessWidget {
  const ChildConnectionScreen({
    super.key,
    required this.connected,
    required this.onConnect,
    required this.onDisconnect,
    required this.languageMenu,
    required this.appearanceMenu,
    required this.onExitDemo,
  });

  final bool connected;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;
  final Widget languageMenu;
  final Widget appearanceMenu;
  final VoidCallback onExitDemo;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.childMode),
        actions: [
          appearanceMenu,
          languageMenu,
          const SizedBox(width: SafeSpace.sm),
        ],
      ),
      body: SafeArea(
        child: PageList(
          maxWidth: 470,
          inset: SafeSpace.xl,
          children: [
            const SizedBox(height: SafeSpace.xxxl),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: CircleAvatar(
                radius: 36,
                foregroundColor: context.colors.primary,
                backgroundColor: context.colors.primaryContainer,
                child: Icon(Icons.link_rounded, size: 32),
              ),
            ),
            const SizedBox(height: SafeSpace.xl),
            Text(s.childConnection, style: context.type.displaySmall),
            const SizedBox(height: SafeSpace.xl),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    connected ? s.childConnected : s.childDisconnected,
                    style: context.type.titleLarge,
                  ),
                  const SizedBox(height: SafeSpace.sm),
                  Text(connected ? s.childAccess : s.childReadyHint),
                ],
              ),
            ),
            const SizedBox(height: SafeSpace.md),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Tag(s.demoModeLabel, SafeIcons.demo),
            ),
            const SizedBox(height: SafeSpace.md),
            if (connected)
              OutlinedButton(
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialog) => AlertDialog(
                      scrollable: true,
                      title: Text(s.disconnectChild),
                      content: Text(s.disconnectHint),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialog),
                          child: Text(s.cancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(dialog, true),
                          child: Text(s.disconnectChild),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true && context.mounted) onDisconnect();
                },
                child: Text(s.disconnectChild),
              )
            else
              FilledButton(onPressed: onConnect, child: Text(s.connectParent)),
            TextButton(onPressed: onExitDemo, child: Text(s.exitDemo)),
          ],
        ),
      ),
    );
  }
}
