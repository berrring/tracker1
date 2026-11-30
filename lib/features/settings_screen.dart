import 'package:material_ui/material_ui.dart';

import '../app/design.dart';
import '../data/mock_tracker_repository.dart';
import 'device_sos.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.repo,
    required this.onPair,
    required this.languageMenu,
  });

  final MockTrackerRepository repo;
  final VoidCallback onPair;
  final Widget languageMenu;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return PageList(
      storageKey: const PageStorageKey('settings'),
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: CircleAvatar(
                  backgroundColor: primaryContainer,
                  foregroundColor: primary,
                  child: Icon(Icons.shield_outlined),
                ),
              ),
              const SizedBox(height: SafeSpace.md),
              Text(s.parentMode, style: context.type.headlineSmall),
              const SizedBox(height: SafeSpace.xs),
              Text(s.roleLocked),
              const SizedBox(height: SafeSpace.md),
              FilledButton.tonalIcon(
                icon: const Icon(Icons.group_outlined),
                label: Text(s.familyAccount),
                onPressed: () => Navigator.of(context).pushNamed('/account'),
              ),
            ],
          ),
        ),
        const SizedBox(height: SafeSpace.xl),
        SectionHeading(s.settingsDevice, ''),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _SettingsAction(
                icon: SafeIcons.addTracker,
                title: s.pairTracker,
                onTap: onPair,
              ),
              _SettingsAction(
                icon: Icons.usb_rounded,
                title: s.hardwareOpen,
                onTap: () => Navigator.of(context).pushNamed('/hardware'),
              ),
              _SettingsAction(
                icon: Icons.tune_rounded,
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
        ),
        const SizedBox(height: SafeSpace.xl),
        SectionHeading(s.preferences, ''),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: SafeSpace.xs),
          child: Column(
            children: [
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
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(s.notifyDetail, style: context.type.bodySmall),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: SafeSpace.xl),
        SectionHeading(s.settingsApp, ''),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(title: Text(s.language), trailing: languageMenu),
            ],
          ),
        ),
      ],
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
    leading: Icon(icon, color: primary),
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
  });

  final bool connected;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;
  final Widget languageMenu;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.childMode),
        actions: [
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
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: CircleAvatar(
                radius: 36,
                foregroundColor: primary,
                backgroundColor: primaryContainer,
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
                  Text(connected ? s.childPairReview : s.childReadyHint),
                ],
              ),
            ),
            const SizedBox(height: SafeSpace.md),
            if (connected)
              OutlinedButton(
                onPressed: onDisconnect,
                child: Text(s.disconnectChild),
              )
            else
              FilledButton(onPressed: onConnect, child: Text(s.connectParent)),
          ],
        ),
      ),
    );
  }
}
