import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/seed.dart';
import '../common.dart';
import '../dialogs/restore_flow.dart';
import 'auth_frame.dart';

/// First run after activation: shop name and the owner account.
class SetupPage extends ConsumerStatefulWidget {
  const SetupPage({super.key});
  @override
  ConsumerState<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends ConsumerState<SetupPage> {
  late final shop = TextEditingController(text: ref.read(gateProvider).license?.shop ?? '');
  final name = TextEditingController(),
      username = TextEditingController(text: 'owner'),
      pw = TextEditingController(),
      pw2 = TextEditingController(),
      pin = TextEditingController();
  bool sample = true, busy = false;
  String? error;

  Future<void> _create() async {
    final t = context.t;
    String? err;
    if (shop.text.trim().isEmpty || name.text.trim().isEmpty) {
      err = t.needName;
    } else if (username.text.trim().isEmpty) {
      err = t.needUsername;
    } else if (pw.text.length < 6) {
      err = t.pwShort;
    } else if (pw.text != pw2.text) {
      err = t.pwMismatch;
    } else if (pin.text.isNotEmpty && !RegExp(r'^\d{4,6}$').hasMatch(pin.text)) {
      err = t.pinBad;
    }
    setState(() => error = err);
    if (err != null) return;
    setState(() => busy = true);
    final db = ref.read(dbProvider);
    try {
      final session = await ref.read(authRepoProvider).createOwner(name: name.text, username: username.text, password: pw.text, pin: pin.text);
      if (sample) {
        await seedSampleData(db);
      } else {
        await seedCategories(db);
      }
      await ref.read(settingsRepoProvider).set('shop', shop.text.trim());
      ref.read(backupProvider).startSchedule(null);
      ref.read(gateProvider).signIn(session);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c;
    Widget two(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 12),
        Expanded(child: b),
      ],
    );
    return AuthFrame(
      icon: 'home',
      title: t.setupTitle,
      sub: t.setupSub,
      width: 560,
      children: [
        Field(t.shopName, child: AoInput(controller: shop, autofocus: true)),
        two(
          Field(t.ownerName, child: AoInput(controller: name)),
          Field(
            t.username,
            child: AoInput(controller: username, dir: TextDirection.ltr),
          ),
        ),
        two(
          Field(
            t.password,
            child: AoInput(controller: pw, obscure: true, dir: TextDirection.ltr),
          ),
          Field(
            t.confirmPassword,
            child: AoInput(controller: pw2, obscure: true, dir: TextDirection.ltr),
          ),
        ),
        Field(
          t.pinOptional,
          child: AoInput(controller: pin, obscure: true, number: true, decimal: false, dir: TextDirection.ltr),
        ),
        AoToggle(label: t.loadSample, value: sample, onChanged: (v) => setState(() => sample = v)),
        Text(t.loadSampleHint, style: TextStyle(fontSize: 12.5, color: c.mut)),
        if (error != null)
          Text(
            error!,
            style: TextStyle(color: c.red, fontWeight: FontWeight.w600),
          ),
        AoButton(label: t.createAccount, icon: 'check', kind: BtnKind.pri, size: BtnSize.xl, block: true, onTap: busy ? null : _create),
        // A new computer for an existing shop: bring everything over from the old one's backup.
        Row(
          children: [
            Expanded(child: Divider(color: c.line)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(t.orWord, style: TextStyle(color: c.mut, fontSize: 12.5)),
            ),
            Expanded(child: Divider(color: c.line)),
          ],
        ),
        Text(
          t.setupRestoreHint,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: c.mut),
        ),
        AoButton(label: t.restoreBackup, icon: 'upload', block: true, onTap: busy ? null : () => restoreFromFile(context, ref)),
      ],
    );
  }
}
