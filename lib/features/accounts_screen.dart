import 'package:material_ui/material_ui.dart';

import '../app/design.dart';
import '../data/account_repository.dart';
import '../data/family_repository.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({
    super.key,
    required this.accounts,
    required this.families,
    this.connecting = false,
    this.demoMode = false,
    this.retryConnection,
  });
  final AccountRepository? accounts;
  final FamilyRepository? families;
  final bool connecting;
  final bool demoMode;
  final VoidCallback? retryConnection;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final account = accounts;
    final family = families;
    return Scaffold(
      appBar: AppBar(title: Text(s.familyAccount)),
      body: SafeArea(
        child: connecting
            ? PageList(
                children: [
                  LinearProgressIndicator(semanticsLabel: s.accountOpening),
                ],
              )
            : account == null || family == null
            ? PageList(
                children: [
                  SectionHeading(
                    s.accountUnavailable,
                    retryConnection == null
                        ? s.accountNeedsConfig
                        : s.accountStartupFailed,
                  ),
                  if (retryConnection != null)
                    FilledButton(
                      onPressed: retryConnection,
                      child: Text(s.accountRetry),
                    ),
                ],
              )
            : ListenableBuilder(
                listenable: account,
                builder: (_, _) {
                  final id = account.userId;
                  return id == null || account.recovering
                      ? _SignIn(
                          key: ValueKey(account.recovering),
                          account: account,
                        )
                      : _Workspace(
                          key: ValueKey(id),
                          account: account,
                          repo: family,
                          demoMode: demoMode,
                          id: id,
                        );
                },
              ),
      ),
    );
  }
}

enum _Mode { login, register, reset, recover }

class _SignIn extends StatefulWidget {
  const _SignIn({super.key, required this.account});
  final AccountRepository account;
  @override
  State<_SignIn> createState() => _SignInState();
}

class _SignInState extends State<_SignIn> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  _Mode mode = _Mode.login;
  bool busy = false;
  String? feedback;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void switchTo(_Mode next) => setState(() {
    mode = next;
    feedback = null;
    password.clear();
  });

  Future<void> submit(_Mode action) async {
    final s = context.strings;
    if (busy || form.currentState?.validate() != true) return;
    final address = email.text.trim();
    final pass = password.text;
    setState(() {
      busy = true;
      feedback = null;
    });
    try {
      switch (action) {
        case _Mode.login:
          await widget.account.login(address, pass);
        case _Mode.register:
          await widget.account.register(address, pass);
          feedback = s.accountCheckEmail;
        case _Mode.reset:
          await widget.account.reset(address);
          feedback = s.accountResetSent;
        case _Mode.recover:
          await widget.account.changePassword(pass);
      }
    } catch (_) {
      feedback = action == _Mode.login
          ? s.accountLoginFailed
          : s.accountRequestFailed;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final action = widget.account.recovering ? _Mode.recover : mode;
    final title = switch (action) {
      _Mode.login => s.accountSignIn,
      _Mode.register => s.accountCreate,
      _Mode.reset => s.accountSendReset,
      _Mode.recover => s.accountChangePassword,
    };
    return PageList(
      children: [
        SectionHeading(s.accountHeading, s.accountDescription),
        Panel(
          child: Form(
            key: form,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (action != _Mode.recover) ...[
                    TextFormField(
                      enabled: !busy,
                      controller: email,
                      decoration: InputDecoration(labelText: s.accountEmail),
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator: (value) =>
                          _isEmail(value) ? null : s.accountValidEmail,
                    ),
                    const SizedBox(height: SafeSpace.md),
                  ],
                  if (action != _Mode.reset) ...[
                    TextFormField(
                      enabled: !busy,
                      controller: password,
                      obscureText: true,
                      decoration: InputDecoration(labelText: s.accountPassword),
                      autofillHints: [
                        action == _Mode.login
                            ? AutofillHints.password
                            : AutofillHints.newPassword,
                      ],
                      validator: (value) =>
                          (value?.length ?? 0) >=
                              (action == _Mode.login ? 1 : 8)
                          ? null
                          : (action == _Mode.login
                                ? s.accountEnterPassword
                                : s.accountPasswordLength),
                      onFieldSubmitted: (_) => submit(action),
                    ),
                    const SizedBox(height: SafeSpace.md),
                  ],
                  if (busy)
                    LinearProgressIndicator(semanticsLabel: s.accountWorking),
                  if (feedback case final message?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: SafeSpace.md),
                      child: Semantics(liveRegion: true, child: Text(message)),
                    ),
                  FilledButton(
                    onPressed: busy ? null : () => submit(action),
                    child: Text(title),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (action == _Mode.login)
          Wrap(
            children: [
              TextButton(
                onPressed: busy ? null : () => switchTo(_Mode.register),
                child: Text(s.accountCreateLink),
              ),
              TextButton(
                onPressed: busy ? null : () => switchTo(_Mode.reset),
                child: Text(s.accountForgot),
              ),
            ],
          )
        else if (action != _Mode.recover)
          TextButton(
            onPressed: busy ? null : () => switchTo(_Mode.login),
            child: Text(s.accountBack),
          ),
      ],
    );
  }
}

class _Workspace extends StatefulWidget {
  const _Workspace({
    super.key,
    required this.account,
    required this.repo,
    required this.id,
    required this.demoMode,
  });
  final AccountRepository account;
  final FamilyRepository repo;
  final String id;
  final bool demoMode;
  @override
  State<_Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<_Workspace> {
  List<RecordData> families = [];
  List<RecordData> invites = [];
  List<RecordData> roster = [];
  List<RecordData> devices = [];
  String? selected;
  bool busy = true;
  bool failed = false;
  String? feedback;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    try {
      final data = await Future.wait([
        widget.repo.families(),
        widget.repo.invitations(),
      ]);
      final next = data.first;
      final family = next.any((row) => row['id'] == selected)
          ? selected
          : next.firstOrNull?['id'] as String?;
      final people = family == null
          ? null
          : await Future.wait([
              widget.repo.members(family),
              if (widget.demoMode) widget.repo.sampleDevices(family),
            ]);
      if (mounted) {
        setState(() {
          families = next;
          invites = data.last;
          roster = people?.first ?? [];
          devices = widget.demoMode ? people?.last ?? [] : [];
          selected = family;
          busy = false;
          failed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          families = [];
          invites = [];
          roster = [];
          devices = [];
          selected = null;
          busy = false;
          failed = true;
        });
      }
    }
  }

  Future<void> run(Future<void> Function() action, [String? success]) async {
    final s = context.strings;
    if (busy) return;
    setState(() {
      busy = true;
      feedback = null;
    });
    try {
      await action();
      feedback = success;
    } catch (_) {
      feedback = s.accountAccessFailed;
    }
    if (mounted) await reload();
  }

  Future<void> input(String? family) async {
    final s = context.strings;
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _EntryDialog(invitation: family != null),
    );
    if (!mounted || value == null) return;
    if (family == null) {
      await run(() => widget.repo.createFamily(value));
    } else {
      await run(() => widget.repo.invite(family, value), s.accountInviteSent);
    }
  }

  Future<void> revoke(String family, String member) async {
    final s = context.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.accountConfirmRevoke),
        content: Text(s.accountRevokeDetail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.accountRevoke),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) {
      await run(() => widget.repo.revoke(family, member));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final family = selected;
    final owner = roster.any(
      (person) => person['user_id'] == widget.id && person['role'] == 'owner',
    );
    return PageList(
      maxWidth: 720,
      children: [
        SectionHeading(s.accountFamilies, s.accountFamilyHint),
        Wrap(
          spacing: SafeSpace.sm,
          children: [
            FilledButton(
              onPressed: busy || failed ? null : () => input(null),
              child: Text(s.accountCreateFamily),
            ),
            TextButton(
              onPressed: busy ? null : () => run(() async {}),
              child: Text(failed ? s.accountRetry : s.accountRefresh),
            ),
            TextButton(
              onPressed: busy ? null : () => run(widget.account.logout),
              child: Text(s.accountSignOut),
            ),
          ],
        ),
        if (busy) LinearProgressIndicator(semanticsLabel: s.accountLoading),
        if (failed) DemoNotice(s.accountDataError),
        if (feedback case final message?)
          Semantics(liveRegion: true, child: Text(message)),
        const SizedBox(height: SafeSpace.md),
        if (invites.isNotEmpty) ...[
          Text(s.accountInvites, style: context.type.titleLarge),
          for (final invite in invites)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: SafeSpace.xs),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invite['family_name'] as String,
                      style: context.type.bodyLarge,
                    ),
                    Text(s.accountInviteHint),
                    Wrap(
                      spacing: SafeSpace.sm,
                      children: [
                        FilledButton(
                          onPressed: busy
                              ? null
                              : () => run(
                                  () => widget.repo.respond(
                                    invite['id'] as String,
                                    true,
                                  ),
                                ),
                          child: Text(s.accountAccept),
                        ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => run(
                                  () => widget.repo.respond(
                                    invite['id'] as String,
                                    false,
                                  ),
                                ),
                          child: Text(s.accountDecline),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
        if (!failed && !busy && families.isEmpty) Text(s.accountEmpty),
        if (family != null) ...[
          DropdownButtonFormField<String>(
            key: ValueKey(family),
            initialValue: family,
            isExpanded: true,
            decoration: InputDecoration(labelText: s.accountFamily),
            items: [
              for (final row in families)
                DropdownMenuItem(
                  value: row['id'] as String,
                  child: Text(
                    row['name'] as String,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: busy
                ? null
                : (value) {
                    if (value != null) {
                      run(() async {
                        selected = value;
                        roster = [];
                        devices = [];
                      });
                    }
                  },
          ),
          const SizedBox(height: SafeSpace.md),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.accountMembers, style: context.type.titleLarge),
                for (final person in roster)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.person_outline),
                    title: Text(
                      person['user_id'] == widget.id
                          ? s.accountYou
                          : s.accountMemberLabel(
                              (person['user_id'] as String).split('-').first,
                            ),
                    ),
                    subtitle: Text(
                      person['role'] == 'owner'
                          ? s.accountOwnerRole
                          : s.accountMemberRole,
                    ),
                    trailing: owner && person['role'] == 'member'
                        ? IconButton(
                            tooltip: s.accountRevokeMember,
                            icon: const Icon(Icons.person_remove_outlined),
                            onPressed: busy
                                ? null
                                : () => revoke(
                                    family,
                                    person['user_id'] as String,
                                  ),
                          )
                        : null,
                  ),
                if (owner)
                  OutlinedButton(
                    onPressed: busy ? null : () => input(family),
                    child: Text(s.accountInviteMember),
                  ),
              ],
            ),
          ),
          if (widget.demoMode) ...[
            const SizedBox(height: SafeSpace.md),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Tag(s.demoModeLabel, SafeIcons.demo),
                  Text(s.sampleTracker, style: context.type.titleLarge),
                  if (!busy && devices.isEmpty) Text(s.accountNoReadings),
                  for (final device in devices)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.sensors_outlined),
                      title: Text(
                        device['label'] == 'Sample tracker'
                            ? s.sampleTracker
                            : device['label'] as String,
                      ),
                      subtitle: Text(
                        _sampleStatus(context, device['device_status']),
                      ),
                    ),
                  if (owner && devices.isEmpty)
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () =>
                                run(() => widget.repo.addSampleDevice(family)),
                      child: Text(s.accountAddTracker),
                    ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

String _sampleStatus(BuildContext context, Object? status) {
  final s = context.strings;
  if (status is! Map) return s.accountReadingMissing;
  final battery = status['battery_percent'];
  final connection = switch (status['connectivity']) {
    'online' => s.accountOnline,
    'offline' => s.offline,
    _ => s.accountUnknownNetwork,
  };
  return battery is int
      ? s.accountBatteryStatus(battery, connection)
      : connection;
}

bool _isEmail(String? value) {
  final address = value?.trim() ?? '';
  return address.length <= 254 &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(address);
}

class _EntryDialog extends StatefulWidget {
  const _EntryDialog({required this.invitation});
  final bool invitation;
  @override
  State<_EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<_EntryDialog> {
  final controller = TextEditingController();
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.invitation ? s.accountInviteMember : s.accountCreateFamily,
      ),
      content: Form(
        key: form,
        child: TextFormField(
          controller: controller,
          decoration: InputDecoration(
            labelText: widget.invitation
                ? s.accountRecipient
                : s.accountFamilyName,
          ),
          keyboardType: widget.invitation
              ? TextInputType.emailAddress
              : TextInputType.text,
          maxLength: widget.invitation ? 254 : 80,
          validator: (value) => widget.invitation
              ? (_isEmail(value) ? null : s.accountValidEmail)
              : ((value?.trim().isNotEmpty ?? false)
                    ? null
                    : s.accountEnterFamilyName),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState?.validate() == true) {
              Navigator.pop(context, controller.text.trim());
            }
          },
          child: Text(
            widget.invitation ? s.accountCreateInvite : s.accountCreateFamily,
          ),
        ),
      ],
    );
  }
}
