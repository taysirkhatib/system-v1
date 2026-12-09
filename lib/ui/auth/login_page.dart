import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common.dart';
import 'auth_frame.dart';

/// Sign in with username + password, or pick a user and type their PIN.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final username = TextEditingController(), pw = TextEditingController();
  bool? pinMode;
  String? pinUser;
  String pin = '';
  String? error;
  bool busy = false;
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _password() async {
    setState(() {
      busy = true;
      error = null;
    });
    final s = await ref.read(authRepoProvider).login(username.text, pw.text);
    if (!mounted) return;
    if (s == null) {
      setState(() {
        busy = false;
        error = context.t.wrongLogin;
      });
      return;
    }
    ref.read(gateProvider).signIn(s);
  }

  Future<void> _pin() async {
    if (pinUser == null || pin.length < 4) return;
    setState(() {
      busy = true;
      error = null;
    });
    final s = await ref.read(authRepoProvider).loginPin(pinUser!, pin);
    if (!mounted) return;
    if (s == null) {
      setState(() {
        busy = false;
        pin = '';
        error = context.t.wrongPin;
      });
      return;
    }
    ref.read(gateProvider).signIn(s);
  }

  void _key(String k) {
    if (busy) return;
    setState(() {
      error = null;
      if (k == '⌫') {
        if (pin.isNotEmpty) pin = pin.substring(0, pin.length - 1);
      } else if (k == 'C') {
        pin = '';
      } else if (pin.length < 6) {
        pin += k;
      }
    });
  }

  KeyEventResult _onKey(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final ch = e.character;
    if (ch != null && RegExp(r'^[0-9]$').hasMatch(ch)) {
      _key(ch);
    } else if (e.logicalKey == LogicalKeyboardKey.backspace) {
      _key('⌫');
    } else if (e.logicalKey == LogicalKeyboardKey.enter || e.logicalKey == LogicalKeyboardKey.numpadEnter) {
      _pin();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c;
    final users = (ref.watch(usersProvider).valueOrNull ?? const <User>[]).where((u) => u.active).toList();
    final withPin = users.where((u) => u.pinHash != null).toList();
    final usePin = (pinMode ?? withPin.isNotEmpty) && withPin.isNotEmpty;
    if (usePin && (pinUser == null || !withPin.any((u) => u.id == pinUser))) pinUser = withPin.first.id;

    final children = <Widget>[];
    if (usePin) {
      children.addAll([
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final u in withPin)
            AoChip(u.displayName, on: pinUser == u.id, onTap: () => setState(() {
                  pinUser = u.id;
                  pin = '';
                  error = null;
                })),
        ]),
        Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Container(
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line2)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < 6; i++)
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: i < pin.length ? c.ink : Colors.transparent, border: Border.all(color: i < pin.length ? c.ink : c.line2, width: 2)),
                ),
            ]),
          ),
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.4,
            children: [
              for (final k in ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'C', '0', '⌫'])
                Hover(
                  onTap: () => _key(k),
                  builder: (context, h) => Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: h ? c.card2 : c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line2)),
                    child: k == '⌫' ? AoIcon('back', size: 22, color: c.ink) : Text(k, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: c.ink)),
                  ),
                ),
            ],
          ),
        ),
        if (error != null) Text(error!, style: TextStyle(color: c.red, fontWeight: FontWeight.w600)),
        AoButton(label: t.signIn, icon: 'check', kind: BtnKind.pri, size: BtnSize.xl, block: true, onTap: busy || pin.length < 4 ? null : _pin),
        Center(child: AoButton(label: t.usePassword, icon: 'lock', kind: BtnKind.ghost, size: BtnSize.sm, onTap: () => setState(() => pinMode = false))),
      ]);
    } else {
      children.addAll([
        Field(t.username, child: AoInput(controller: username, autofocus: true, dir: TextDirection.ltr)),
        Field(t.password, child: AoInput(controller: pw, obscure: true, dir: TextDirection.ltr, onSubmitted: (_) => _password())),
        if (error != null) Text(error!, style: TextStyle(color: c.red, fontWeight: FontWeight.w600)),
        AoButton(label: t.signIn, icon: 'check', kind: BtnKind.pri, size: BtnSize.xl, block: true, onTap: busy ? null : _password),
        if (withPin.isNotEmpty) Center(child: AoButton(label: t.usePin, icon: 'key', kind: BtnKind.ghost, size: BtnSize.sm, onTap: () => setState(() => pinMode = true))),
      ]);
    }
    return AuthFrame(icon: 'lock', title: ref.watch(settingsProvider).shop, sub: t.signInSub, children: children);
  }
}
