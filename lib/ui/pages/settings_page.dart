import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/backup/backup_crypto.dart';
import '../../core/backup/drive_config.dart';
import '../../core/printing/printer.dart';
import '../../data/seed.dart';
import '../common.dart';
import '../dialogs/invoice_dialog.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    final canSettings = s?.can(Perm.settings) ?? false;
    return PageScaffold(
      view: 'settings',
      children: [
        AutoGrid(minWidth: 420, gap: 18, maxColumns: 2, children: [
          if (canSettings) const _ShopCard(),
          const _LookCard(),
          if (canSettings) const _MoneyCard(),
          if (canSettings) const _TaxCard(),
          if (canSettings) const _ReceiptCard(),
          if (canSettings) const _TemplatesCard(),
          if (s?.can(Perm.backups) ?? false) const _BackupCard(),
          if (s?.can(Perm.users) ?? false) const _UsersCard(),
          const _LicenseCard(),
          if (canSettings) const _DataCard(),
        ]),
      ],
    );
  }
}

/// A text field bound to a setting; saves shortly after typing stops.
class _SetField extends ConsumerStatefulWidget {
  const _SetField(this.label, this.k, {super.key, this.number = false, this.maxLines = 1, this.dir, this.hint, this.toStore, this.fromStore});
  final String label, k;
  final bool number;
  final int maxLines;
  final TextDirection? dir;
  final String? hint;
  final String? Function(String v)? toStore;
  final String Function(String v)? fromStore;
  @override
  ConsumerState<_SetField> createState() => _SetFieldState();
}

class _SetFieldState extends ConsumerState<_SetField> {
  late final ctl = TextEditingController(text: (widget.fromStore ?? (v) => v)(ref.read(settingsProvider).s(widget.k)));
  Timer? _t;
  String? _pending;

  void _changed(String v) {
    _pending = v;
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 500), _flush);
  }

  void _flush() {
    final v = _pending;
    if (v == null) return;
    _pending = null;
    final out = widget.toStore == null ? v : widget.toStore!(v);
    if (out != null) ref.read(settingsRepoProvider).set(widget.k, out);
  }

  @override
  void dispose() {
    _t?.cancel();
    _flush();
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Field(
        widget.label,
        hint: widget.hint,
        child: MzInput(controller: ctl, number: widget.number, maxLines: widget.maxLines, dir: widget.dir, onChanged: _changed, height: widget.maxLines > 1 ? 80 : 44),
      );
}

Widget _two(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]);

class _ShopCard extends ConsumerWidget {
  const _ShopCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    return MzCard(children: [
      CardHead(t.shop, icon: 'home'),
      _SetField(t.shopName, 'shop'),
      _two(_SetField(t.phone, 'phone', dir: TextDirection.ltr), _SetField(t.address, 'address')),
      _SetField(t.vatNo, 'vatNumber', dir: TextDirection.ltr),
    ]);
  }
}

class _LookCard extends ConsumerWidget {
  const _LookCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, s = ref.watch(settingsProvider), repo = ref.read(settingsRepoProvider);
    return MzCard(children: [
      CardHead(t.langTheme, icon: 'globe'),
      Field(t.language, child: Seg<String>(items: const [SegItem('en', 'English'), SegItem('ar', 'العربية')], value: s.lang, onChanged: (v) => repo.set('lang', v))),
      Field(
        t.theme,
        child: Seg<String>(
          items: [SegItem('auto', t.auto), SegItem('light', t.light, icon: 'sun'), SegItem('dark', t.dark, icon: 'moon')],
          value: s.theme,
          onChanged: (v) => repo.set('theme', v),
        ),
      ),
    ]);
  }
}

class _MoneyCard extends ConsumerWidget {
  const _MoneyCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, s = ref.watch(settingsProvider), repo = ref.read(settingsRepoProvider);
    return MzCard(children: [
      CardHead(t.money, icon: 'cash'),
      _two(
        _SetField(t.curSym, 'cur'),
        _SetField(t.rate, 'rate', number: true, toStore: (v) {
          final r = parseInt(v);
          return r == null || r <= 0 ? null : '$r';
        }),
      ),
      MzToggle(label: t.showLbp, value: s.showLbp, onChanged: (v) => repo.set('showLbp', v ? '1' : '0')),
    ]);
  }
}

class _TaxCard extends ConsumerWidget {
  const _TaxCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, s = ref.watch(settingsProvider), repo = ref.read(settingsRepoProvider);
    return MzCard(children: [
      CardHead(t.taxS, icon: 'receipt'),
      MzToggle(label: t.vatEnable, value: s.b('vatOn'), onChanged: (v) => repo.set('vatOn', v ? '1' : '0')),
      if (s.b('vatOn')) ...[
        _SetField(
          t.vatRate,
          'vatBp',
          number: true,
          fromStore: (v) => Fmt.trimNum((int.tryParse(v) ?? 0) * 10),
          toStore: (v) {
            final c = parseCents(v);
            return c == null || c < 0 || c > 10000 ? null : '$c';
          },
        ),
        MzToggle(label: t.vatIncl, value: s.b('vatIncl'), onChanged: (v) => repo.set('vatIncl', v ? '1' : '0')),
      ],
    ]);
  }
}

class _ReceiptCard extends ConsumerStatefulWidget {
  const _ReceiptCard();
  @override
  ConsumerState<_ReceiptCard> createState() => _ReceiptCardState();
}

class _ReceiptCardState extends ConsumerState<_ReceiptCard> {
  List<String>? printers;

  @override
  void initState() {
    super.initState();
    SystemPrinter.available().then((v) {
      if (mounted) setState(() => printers = v);
    }).catchError((_) {
      if (mounted) setState(() => printers = const []);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, s = ref.watch(settingsProvider), repo = ref.read(settingsRepoProvider);
    final cur = s.s('printer');
    final list = {...?printers, if (cur.isNotEmpty) cur}.toList();
    return MzCard(children: [
      CardHead(t.receiptS, icon: 'print'),
      Field(t.paper, child: Seg<String>(items: const [SegItem('58', '58 mm'), SegItem('80', '80 mm')], value: s.paper, onChanged: (v) => repo.set('paper', v))),
      _SetField(t.footer, 'footer'),
      Field(
        t.print,
        hint: t.pdfNote,
        child: MzSelect<String>(value: cur, items: [('', '—'), for (final x in list) (x, x)], onChanged: (v) => repo.set('printer', v ?? '')),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: MzButton(
          label: t.preview,
          icon: 'receipt',
          onTap: () async {
            final inv = await ref.read(salesRepoProvider).latestInvoice();
            if (inv != null && context.mounted) showInvoice(context, inv.id);
          },
        ),
      ),
    ]);
  }
}

class _TemplatesCard extends ConsumerWidget {
  const _TemplatesCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, s = ref.watch(settingsProvider);
    return MzCard(children: [
      CardHead(t.templates, icon: 'wa'),
      _SetField(t.cc, 'cc', number: true),
      for (final k in ['conf', 'ready', 'debt']) _SetField(trKey(t, 'tpl_$k'), 'tpl.$k.${s.lang}', maxLines: 3, key: ValueKey('tpl.$k.${s.lang}')),
      Mut('${t.tplHint} {name} {id} {items} {due} {total} {remaining} {balance} {shop}', size: 12.5),
    ]);
  }
}

// ---------------------------------------------------------------- backups

class _BackupCard extends ConsumerStatefulWidget {
  const _BackupCard();
  @override
  ConsumerState<_BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends ConsumerState<_BackupCard> {
  bool busy = false;
  bool? driveOn;

  @override
  void initState() {
    super.initState();
    _checkDrive();
  }

  Future<void> _checkDrive() async {
    final v = await ref.read(backupProvider).drive.connected;
    if (mounted) setState(() => driveOn = v);
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() => busy = true);
    try {
      await f();
    } catch (e) {
      if (mounted) Toast.show(context, '${context.t.errorT}: $e', bad: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _backupNow() => _run(() async {
        final f = await ref.read(backupProvider).backupNow();
        if (mounted) Toast.show(context, '${context.t.backupDone} · ${p.basename(f.path)}');
      });

  Future<void> _openFolder() async {
    final dir = ref.read(backupProvider).folder;
    await dir.create(recursive: true);
    await Process.start('explorer', [dir.path]);
  }

  /// Decrypts (asking for the password if needed), confirms, then restores.
  Future<void> _restoreBytes(Uint8List data) async {
    final t = context.t;
    final b = ref.read(backupProvider);
    Uint8List? plain;
    if (BackupCrypto.isSqlite(data)) {
      plain = data;
    } else if (BackupCrypto.isBackup(data)) {
      plain = await b.open(data);
      if (plain == null && BackupCrypto.needsPassword(data) && mounted) {
        final pw = await _askPassword();
        if (pw != null) plain = await b.open(data, password: pw);
      }
    }
    if (!mounted) return;
    if (plain == null) return Toast.show(context, t.restoreBad, bad: true);
    final ok = await confirmDialog(context, title: t.restoreFile, message: t.restoreQ, ok: t.restoreFile, danger: true);
    if (!ok || !mounted) return;
    Toast.show(context, t.restoreDone);
    await ref.read(restoreProvider)(plain);
  }

  Future<String?> _askPassword() {
    final ctl = TextEditingController();
    return showMz<String>(context, (ctx) {
      final t = ctx.t;
      return DialogShell(
        title: t.backupPw,
        body: [MzInput(controller: ctl, obscure: true, autofocus: true, onSubmitted: (v) => Navigator.pop(ctx, v))],
        actions: [
          MzButton(label: t.cancel, onTap: () => Navigator.pop(ctx)),
          MzButton(label: t.openNow, icon: 'key', kind: BtnKind.pri, onTap: () => Navigator.pop(ctx, ctl.text)),
        ],
      );
    });
  }

  Future<void> _restoreFile() async {
    final f = await openFile(
      initialDirectory: ref.read(backupProvider).folder.path,
      acceptedTypeGroups: const [XTypeGroup(label: 'Mizan backup', extensions: ['mzb', 'db'])],
    );
    if (f == null) return;
    await _restoreBytes(await f.readAsBytes());
  }

  Future<void> _connectDrive() => _run(() async {
        Toast.show(context, context.t.driveWait);
        await ref.read(backupProvider).drive.connect();
        await _checkDrive();
        if (mounted) Toast.show(context, context.t.driveConnected);
      });

  Future<void> _restoreDrive() => _run(() async {
        final t = context.t;
        final b = ref.read(backupProvider);
        final list = await b.drive.list();
        if (!mounted) return;
        if (list.isEmpty) return Toast.show(context, t.noBackups, bad: true);
        final id = await showMz<String>(context, (ctx) {
          final f = ref.read(fmtProvider);
          return DialogShell(
            title: t.pickBackup,
            body: [
              Column(children: [
                for (var i = 0; i < list.length; i++)
                  ListRow(first: i == 0, onTap: () => Navigator.pop(ctx, list[i].$1), children: [
                    const ToneIcon('cloud', tone: 'blue'),
                    TitleSub(list[i].$2, list[i].$3 == null ? null : f.dateTime(list[i].$3!.toLocal())),
                  ]),
              ]),
            ],
          );
        });
        if (id == null) return;
        final data = await b.drive.download(id);
        await _restoreBytes(data);
      });

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, s = ref.watch(settingsProvider), f = ref.watch(fmtProvider), repo = ref.read(settingsRepoProvider);
    final last = DateTime.tryParse(s.s('backup.last'));
    return MzCard(children: [
      CardHead(t.backupsT, icon: 'shield'),
      Text(t.backupFolder, style: TextStyle(fontSize: 13, color: c.mut)),
      Row(children: [Mut(t.lastBackup, size: 14), const Spacer(), Num(last == null ? t.never : f.dateTime(last), weight: FontWeight.w600)]),
      Wrap(spacing: 10, runSpacing: 10, children: [
        MzButton(label: t.backupNow, icon: 'download', kind: BtnKind.pri, onTap: busy ? null : _backupNow),
        MzButton(label: t.openFolder, icon: 'folder', onTap: _openFolder),
        MzButton(label: t.restoreFile, icon: 'upload', onTap: busy ? null : _restoreFile),
      ]),
      _SetField(t.backupPw, 'backup.password', hint: t.backupPwHint),
      const Divider(height: 8),
      Row(children: [MzIcon('cloud', size: 18, color: c.ink2), const SizedBox(width: 8), Text('Google Drive', style: const TextStyle(fontWeight: FontWeight.w700))]),
      if (!driveConfigured)
        Text(t.driveNotSet, style: TextStyle(fontSize: 13, color: c.mut))
      else if (driveOn == true) ...[
        Row(children: [Icon(Icons.check_circle, size: 16, color: c.ok), const SizedBox(width: 6), Text(t.driveConnected, style: TextStyle(color: c.ok, fontWeight: FontWeight.w600))]),
        MzToggle(label: t.driveAuto, value: s.b('drive.auto'), onChanged: (v) => repo.set('drive.auto', v ? '1' : '0')),
        Wrap(spacing: 10, runSpacing: 10, children: [
          MzButton(label: t.restoreDrive, icon: 'cloud', onTap: busy ? null : _restoreDrive),
          MzButton(
            label: t.driveDisconnect,
            kind: BtnKind.ghost,
            onTap: () async {
              await ref.read(backupProvider).drive.disconnect();
              await _checkDrive();
            },
          ),
        ]),
      ] else
        Align(alignment: AlignmentDirectional.centerStart, child: MzButton(label: t.driveConnect, icon: 'cloud', onTap: busy ? null : _connectDrive)),
    ]);
  }
}

// ---------------------------------------------------------------- users & roles

class _UsersCard extends ConsumerWidget {
  const _UsersCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c;
    final users = ref.watch(usersProvider).valueOrNull ?? const <User>[];
    final roles = {for (final r in ref.watch(rolesProvider).valueOrNull ?? const <Role>[]) r.id: r};
    return MzCard(children: [
      CardHead(t.usersT, icon: 'users'),
      Column(children: [
        for (var i = 0; i < users.length; i++)
          ListRow(first: i == 0, onTap: () => showUserEditor(context, user: users[i]), children: [
            Avatar(users[i].displayName, size: 34),
            TitleSub(users[i].displayName, '@${users[i].username} · ${roles[users[i].roleId]?.name ?? ''}'),
            if (!users[i].active) Pill(t.disabled, tone: 'grey'),
            MzIcon('edit', size: 16, color: c.mut),
          ]),
      ]),
      Wrap(spacing: 10, runSpacing: 10, children: [
        MzButton(label: t.addUser, icon: 'plus', kind: BtnKind.pri, onTap: () => showUserEditor(context)),
        MzButton(label: t.editRoles, icon: 'shield', onTap: () => showRoles(context)),
      ]),
    ]);
  }
}

Future<void> showUserEditor(BuildContext context, {User? user}) => showMz(context, (ctx) => _UserEditor(user: user));

class _UserEditor extends ConsumerStatefulWidget {
  const _UserEditor({this.user});
  final User? user;
  @override
  ConsumerState<_UserEditor> createState() => _UserEditorState();
}

class _UserEditorState extends ConsumerState<_UserEditor> {
  late final name = TextEditingController(text: widget.user?.displayName ?? ''), username = TextEditingController(text: widget.user?.username ?? '');
  final pw = TextEditingController(), pin = TextEditingController();
  late String? role = widget.user?.roleId;
  late bool active = widget.user?.active ?? true;
  bool busy = false;

  Future<void> _save() async {
    final t = context.t;
    if (username.text.trim().isEmpty) return Toast.show(context, t.needUsername, bad: true);
    if (name.text.trim().isEmpty) return Toast.show(context, t.needName, bad: true);
    if (role == null) return;
    if (widget.user == null && pw.text.length < 6) return Toast.show(context, t.pwShort, bad: true);
    if (pw.text.isNotEmpty && pw.text.length < 6) return Toast.show(context, t.pwShort, bad: true);
    if (pin.text.isNotEmpty && !RegExp(r'^\d{4,6}$').hasMatch(pin.text)) return Toast.show(context, t.pinBad, bad: true);
    final me = ref.read(sessionProvider)?.user.id;
    setState(() => busy = true);
    final ok = await ref.read(authRepoProvider).saveUser(
          id: widget.user?.id,
          username: username.text.trim(),
          name: name.text.trim(),
          roleId: role!,
          password: pw.text.isEmpty ? null : pw.text,
          pin: pin.text.isEmpty ? null : pin.text,
          active: widget.user?.id == me ? true : active,
        );
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return Toast.show(context, t.usernameTaken, bad: true);
    Navigator.pop(context);
    Toast.show(context, t.userSaved);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final roles = ref.watch(rolesProvider).valueOrNull ?? const <Role>[];
    role ??= roles.where((r) => !r.isOwner).firstOrNull?.id ?? roles.firstOrNull?.id;
    final isMe = widget.user?.id == ref.watch(sessionProvider)?.user.id;
    return DialogShell(
      title: widget.user == null ? t.addUser : t.editUser,
      body: [
        _two(Field(t.name, child: MzInput(controller: name, autofocus: true)), Field(t.username, child: MzInput(controller: username, dir: TextDirection.ltr))),
        Field(t.role, child: MzSelect<String>(value: role, items: [for (final r in roles) (r.id, r.isOwner ? t.owner : r.name)], onChanged: isMe ? null : (v) => setState(() => role = v))),
        Field(widget.user == null ? t.password : t.newPassword, child: MzInput(controller: pw, obscure: true, dir: TextDirection.ltr)),
        Field(t.pinOptional, child: MzInput(controller: pin, obscure: true, number: true, decimal: false, dir: TextDirection.ltr)),
        if (!isMe) MzToggle(label: t.active, value: active, onChanged: (v) => setState(() => active = v)),
      ],
      actions: [
        MzButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        MzButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: busy ? null : _save),
      ],
    );
  }
}

Future<void> showRoles(BuildContext context) => showMz(context, (ctx) => const _Roles());

class _Roles extends ConsumerStatefulWidget {
  const _Roles();
  @override
  ConsumerState<_Roles> createState() => _RolesState();
}

class _RolesState extends ConsumerState<_Roles> {
  String? editing;
  final name = TextEditingController();
  Set<Perm> perms = {};

  void _edit(Role? r) => setState(() {
        editing = r?.id ?? 'new';
        name.text = r?.name ?? '';
        perms = r == null ? {Perm.sell} : Perm.parse(r.permissions);
      });

  Future<void> _save() async {
    final t = context.t;
    if (name.text.trim().isEmpty) return Toast.show(context, t.needName, bad: true);
    await ref.read(authRepoProvider).saveRole(id: editing == 'new' ? null : editing, name: name.text.trim(), perms: perms);
    if (!mounted) return;
    setState(() => editing = null);
    Toast.show(context, t.roleSaved);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c;
    final roles = ref.watch(rolesProvider).valueOrNull ?? const <Role>[];
    return DialogShell(
      title: t.editRoles,
      body: editing == null
          ? [
              Column(children: [
                for (var i = 0; i < roles.length; i++)
                  ListRow(first: i == 0, onTap: roles[i].isOwner ? null : () => _edit(roles[i]), children: [
                    ToneIcon(roles[i].isOwner ? 'key' : 'shield', tone: roles[i].isOwner ? 'red' : 'blue'),
                    TitleSub(
                      roles[i].isOwner ? t.owner : roles[i].name,
                      roles[i].isOwner ? t.ownerRoleNote : Perm.parse(roles[i].permissions).map((p) => trKey(t, 'perm_${p.name}')).join(' · '),
                    ),
                    if (!roles[i].isOwner) MzIcon('edit', size: 16, color: c.mut),
                  ]),
              ]),
            ]
          : [
              Field(t.roleName, child: MzInput(controller: name, autofocus: true)),
              Field(
                t.permissions,
                child: Column(children: [
                  for (final p in Perm.values)
                    MzToggle(
                      label: trKey(t, 'perm_${p.name}'),
                      value: perms.contains(p),
                      onChanged: (v) => setState(() => v ? perms.add(p) : perms.remove(p)),
                    ),
                ]),
              ),
            ],
      actions: editing == null
          ? [
              MzButton(label: t.close, onTap: () => Navigator.pop(context)),
              MzButton(label: t.addRole, icon: 'plus', kind: BtnKind.pri, onTap: () => _edit(null)),
            ]
          : [
              MzButton(label: t.cancel, onTap: () => setState(() => editing = null)),
              MzButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: _save),
            ],
    );
  }
}

// ---------------------------------------------------------------- license & data

class _LicenseCard extends ConsumerWidget {
  const _LicenseCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, f = ref.watch(fmtProvider);
    final g = ref.watch(gateProvider);
    final l = g.license;
    return MzCard(children: [
      CardHead(t.licenseT, icon: 'key'),
      if (l != null) ...[
        TotRow(t.licActive(l.shop), ''),
        TotRow(t.edition, l.edition),
        TotRow(t.issued, f.mediumDate(l.issued)),
      ],
      Row(children: [
        Expanded(child: TotRow(t.machineId, g.machineId)),
        const SizedBox(width: 8),
        MzButton(
          icon: 'copy',
          size: BtnSize.sm,
          kind: BtnKind.ghost,
          tooltip: t.copyId,
          onTap: () {
            Clipboard.setData(ClipboardData(text: g.machineId));
            Toast.show(context, t.copied);
          },
        ),
      ]),
      Mut(t.version('1.0.0'), size: 12.5),
    ]);
  }
}

class _DataCard extends ConsumerWidget {
  const _DataCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c;
    final db = ref.read(dbProvider);
    return MzCard(children: [
      CardHead(t.data, icon: 'box'),
      if (ref.watch(settingsProvider).b('sampleLoaded')) Note(t.sample),
      Wrap(spacing: 10, runSpacing: 10, children: [
        MzButton(
          label: t.resetSample,
          icon: 'refresh',
          onTap: () async {
            if (!await confirmDialog(context, title: t.resetSample, message: t.resetQ, ok: t.resetSample)) return;
            await seedSampleData(db);
            if (context.mounted) Toast.show(context, t.resetDone);
          },
        ),
        MzButton(
          label: t.clearAll,
          icon: 'trash',
          kind: BtnKind.danger,
          onTap: () async {
            if (!await confirmDialog(context, title: t.clearAll, message: t.clearAllQ, ok: t.clearAll, danger: true)) return;
            await clearShopData(db);
            await seedCategories(db);
            if (context.mounted) Toast.show(context, t.clearDone);
          },
        ),
      ]),
      Text(t.backupFolder, style: TextStyle(fontSize: 12.5, color: c.mut)),
    ]);
  }
}
