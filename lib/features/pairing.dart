import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app/design.dart';
import '../data/mock_tracker_repository.dart';

enum PairingMethod { fromParent, fromChild, trackerOnly }

Future<PairingMethod?> choosePairingMethod(BuildContext context) {
  final s = context.strings;
  return showModalBottomSheet<PairingMethod>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(SafeSpace.lg),
              child: Text(s.pairMethodTitle, style: context.type.headlineSmall),
            ),
            ListTile(
              leading: const Icon(Icons.smartphone_rounded),
              title: Text(s.withPhone),
              subtitle: Text(s.withPhoneHint),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.pop(context, PairingMethod.fromChild),
            ),
            ListTile(
              leading: const Icon(SafeIcons.tracker),
              title: Text(s.withoutPhone),
              subtitle: Text(s.withoutPhoneHint),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.pop(context, PairingMethod.trackerOnly),
            ),
          ],
        ),
      ),
    ),
  );
}

class PairingDialog extends StatefulWidget {
  const PairingDialog({super.key, required this.method});
  final PairingMethod method;

  @override
  State<PairingDialog> createState() => _PairingDialogState();
}

class _PairingDialogState extends State<PairingDialog> {
  final code = TextEditingController();
  bool reviewing = false;
  bool invalid = false;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  void review() {
    final valid = MockTrackerRepository.isPairingCodeValid(code.text);
    if (valid) {
      FocusScope.of(context).unfocus();
      HapticFeedback.selectionClick();
    }
    setState(() {
      invalid = !valid;
      reviewing = valid;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final child = widget.method == PairingMethod.fromParent;
    final title = switch (widget.method) {
      PairingMethod.fromParent => s.connectParent,
      PairingMethod.fromChild => s.withPhone,
      PairingMethod.trackerOnly => s.withoutPhone,
    };
    final instructions = switch (widget.method) {
      PairingMethod.fromParent => s.parentCodeHint,
      PairingMethod.fromChild => s.phoneCodeHint,
      PairingMethod.trackerOnly => s.trackerCodeHint,
    };
    return AlertDialog(
      scrollable: true,
      title: Text(reviewing ? s.pairReview : title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (reviewing) ...[
            Text(child ? s.childPairReview : s.parentPairReview),
            const SizedBox(height: SafeSpace.md),
            Text(s.childAccess, style: context.type.bodySmall),
          ] else ...[
            Text(instructions),
            const SizedBox(height: SafeSpace.md),
            Text(s.pairCode, style: context.type.bodySmall),
            SelectableText(
              MockTrackerRepository.pairingCode,
              style: context.type.titleLarge,
            ),
            const SizedBox(height: SafeSpace.md),
            TextField(
              controller: code,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => review(),
              onChanged: (_) {
                if (invalid) setState(() => invalid = false);
              },
              decoration: InputDecoration(
                labelText: s.codeField,
                errorText: invalid ? s.badCode : null,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: reviewing
              ? () => setState(() => reviewing = false)
              : () => Navigator.pop(context),
          child: Text(
            reviewing
                ? MaterialLocalizations.of(context).backButtonTooltip
                : s.cancel,
          ),
        ),
        FilledButton(
          onPressed: reviewing
              ? () => Navigator.pop(context, code.text)
              : review,
          child: Text(reviewing ? s.confirmPair : s.next),
        ),
      ],
    );
  }
}
