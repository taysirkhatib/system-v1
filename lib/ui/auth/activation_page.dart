import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/license/license.dart';
import '../common.dart';
import 'auth_frame.dart';

/// First screen on a new computer: shows the machine ID and takes the license key.
class ActivationPage extends ConsumerStatefulWidget {
  const ActivationPage({super.key});
  @override
  ConsumerState<ActivationPage> createState() => _ActivationPageState();
}

class _ActivationPageState extends ConsumerState<ActivationPage> {
  final key = TextEditingController();
  String? error;
  bool busy = false;

  Future<void> _activate() async {
    final t = context.t;
    final gate = ref.read(gateProvider);
    setState(() {
      busy = true;
      error = null;
    });
    final r = await verifyLicense(key.text, gate.machineId);
    if (!mounted) return;
    if (!r.ok) {
      setState(() {
        busy = false;
        error = r.error == LicenseError.otherMachine ? t.licOtherMachine : t.licInvalid;
      });
      return;
    }
    await LicenseStore(ref.read(dirsProvider).support).write(key.text);
    gate.setLicense(r.info!);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c;
    final mid = ref.watch(gateProvider).machineId;
    return AuthFrame(
      icon: 'key',
      title: t.activateTitle,
      sub: t.activateSub,
      children: [
        Field(
          t.machineId,
          hint: t.machineIdHint,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
            decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.line2)),
            child: Row(children: [
              Expanded(
                child: SelectableText(mid, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 1.5, fontFeatures: tabular)),
              ),
              MzButton(
                label: t.copyId,
                icon: 'copy',
                size: BtnSize.sm,
                onTap: () {
                  Clipboard.setData(ClipboardData(text: mid));
                  Toast.show(context, t.copied);
                },
              ),
            ]),
          ),
        ),
        Field(t.licenseKey, child: MzInput(controller: key, maxLines: 4, height: 100, dir: TextDirection.ltr, hint: 'MZN1.…', autofocus: true)),
        if (error != null) Text(error!, style: TextStyle(color: c.red, fontWeight: FontWeight.w600)),
        MzButton(label: t.activate, icon: 'check', kind: BtnKind.pri, size: BtnSize.xl, block: true, onTap: busy ? null : _activate),
      ],
    );
  }
}
