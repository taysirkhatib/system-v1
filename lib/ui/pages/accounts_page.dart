import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/whatsapp.dart';
import '../common.dart';
import '../dialogs/invoice_dialog.dart';
import '../dialogs/pay_dialog.dart';

String _accTab = 'cust';

class AccountsPage extends ConsumerStatefulWidget {
  const AccountsPage({super.key, this.statementFor});

  /// Opens this customer's statement when the page shows (from quick search).
  final String? statementFor;
  @override
  ConsumerState<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends ConsumerState<AccountsPage> {
  String q = '';

  @override
  void initState() {
    super.initState();
    final id = widget.statementFor;
    if (id != null) {
      _accTab = 'cust';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showStatement(context, true, id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider);
    final isC = _accTab == 'cust';
    final cust = ref.watch(partiesProvider(true)).valueOrNull ?? const <PartyView>[];
    final sups = ref.watch(partiesProvider(false)).valueOrNull ?? const <PartyView>[];
    final canPay = ref.watch(sessionProvider)?.can(Perm.payments) ?? false;
    return PageScaffold(
      view: 'accounts',
      children: [
        KpiGrid([
          KpiCard(
            icon: 'user',
            value: f.money(cust.fold(0, (s, p) => s + (p.balance > 0 ? p.balance : 0))),
            label: t.custOwe,
            subText: t.debtorsN('${cust.where((p) => p.balance > 0).length}'),
          ),
          KpiCard(
            icon: 'truck',
            value: f.money(sups.fold(0, (s, p) => s + (p.balance > 0 ? p.balance : 0))),
            label: t.youOwe,
            subText: t.suppliersN('${sups.length}'),
          ),
          KpiCard(icon: 'cash', value: f.money(ref.watch(dashboardProvider).valueOrNull?.collectedToday ?? 0), label: t.collectedToday, subText: t.inDrawer),
        ]),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 12,
          spacing: 12,
          children: [
            SizedBox(
              width: 300,
              child: Seg<String>(
                items: [
                  SegItem('cust', t.customers, icon: 'user'),
                  SegItem('sup', t.suppliers, icon: 'truck'),
                ],
                value: _accTab,
                onChanged: (v) => setState(() => _accTab = v),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 320,
                  child: SearchBox(hint: t.searchP, onChanged: (v) => setState(() => q = v)),
                ),
                const SizedBox(width: 10),
                MzButton(label: isC ? t.addCust : t.addSup, icon: 'plus', onTap: () => showPartyEditor(context, isC)),
              ],
            ),
          ],
        ),
        AsyncBody(ref.watch(partiesProvider(isC)), (List<PartyView> all) {
          final ql = q.trim().toLowerCase();
          final ls = all.where((p) => ql.isEmpty || '${p.name} ${p.phone}'.toLowerCase().contains(ql)).toList()
            ..sort((a, b) {
              final x = b.balance.compareTo(a.balance);
              return x != 0 ? x : (b.last ?? DateTime(2000)).compareTo(a.last ?? DateTime(2000));
            });
          if (ls.isEmpty) return EmptyState('user', t.noItems);
          return Gap(
            gap: 10,
            children: [
              for (final p in ls)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.line),
                    boxShadow: c.shadow,
                  ),
                  child: Row(
                    children: [
                      Avatar(p.name, size: 44),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                MzButton(
                                  icon: 'edit',
                                  size: BtnSize.sm,
                                  kind: BtnKind.ghost,
                                  tooltip: t.edit,
                                  onTap: () => showPartyEditor(context, isC, party: p),
                                ),
                              ],
                            ),
                            if (p.phone.isNotEmpty)
                              Text(
                                p.phone,
                                textDirection: TextDirection.ltr,
                                style: TextStyle(fontSize: 12.5, color: c.mut),
                              ),
                            if (p.last != null) Mut('${t.lastAct}: ${f.date(p.last!)}', size: 12.5),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Mut(t.balance, size: 12.5),
                          Num(p.balance > 0 ? f.money(p.balance) : t.settled, size: 19, color: p.balance > 0 ? c.warn : c.ok),
                          if (p.open > 0) Mut(t.openInv('${p.open}'), size: 12.5),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          MzButton(label: t.statement, icon: 'file', size: BtnSize.sm, onTap: () => showStatement(context, isC, p.id)),
                          if (p.balance > 0 && canPay)
                            MzButton(
                              label: isC ? t.receive : t.paySup,
                              icon: 'wallet',
                              size: BtnSize.sm,
                              kind: BtnKind.pri,
                              onTap: () => showPay(context, isC ? 'cust' : 'sup', p.id),
                            ),
                          if (isC && p.balance > 0 && p.phone.isNotEmpty)
                            MzButton(
                              icon: 'wa',
                              size: BtnSize.sm,
                              kind: BtnKind.wa,
                              tooltip: t.remind,
                              onTap: () => sendWhatsApp(context, ref, p.phone, debtMessage(ref, p.name, p.balance)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }
}

String debtMessage(WidgetRef ref, String name, int balance) {
  final s = ref.read(settingsProvider), f = ref.read(fmtProvider);
  return fillTemplate(s.tpl('debt', s.lang), {'name': name, 'balance': f.money(balance), 'shop': s.shop});
}

String _stmtLabel(BuildContext context, String key) {
  final t = context.t;
  final i = key.indexOf('|');
  final k = key.substring(0, i), v = key.substring(i + 1);
  return switch (k) {
    'inv' => '${t.invNo} $v',
    'pur' => '${t.purchase} $v',
    'dep' => '${t.fromRes} $v',
    _ => '${t.payment} · ${trKey(t, v)}',
  };
}

Future<void> showStatement(BuildContext context, bool isCustomer, String id) => showMz(context, (ctx) => _Statement(isCustomer: isCustomer, id: id));

class _Statement extends ConsumerWidget {
  const _Statement({required this.isCustomer, required this.id});
  final bool isCustomer;
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider);
    final party = (ref.watch(partiesProvider(isCustomer)).valueOrNull ?? const <PartyView>[]).where((p) => p.id == id).firstOrNull;
    final canPay = ref.watch(sessionProvider)?.can(Perm.payments) ?? false;
    final snap = ref.watch(statementProvider((isCustomer, id)));
    final ev = snap.valueOrNull ?? const <StatementLine>[];
    final bal = ev.isEmpty ? 0 : ev.last.balance;
    final shown = ev.length > 40 ? ev.sublist(ev.length - 40).reversed.toList() : ev.reversed.toList();
    final text =
        '${s.shop} — ${t.statement}\n${party?.name ?? ''}\n\n'
        '${(ev.length > 12 ? ev.sublist(ev.length - 12) : ev).map((e) => '${f.date(e.date)} ${_stmtLabel(context, e.label)}: ${e.debit > 0 ? '+${f.money(e.debit)}' : '-${f.money(e.credit)}'}').join('\n')}'
        '\n\n${t.balance}: ${f.money(bal)}';
    final root = Navigator.of(context, rootNavigator: true).context;
    return DialogShell(
      wide: true,
      title: '${t.statement} · ${party?.name ?? ''}',
      body: [
        Row(
          children: [
            Text(
              party?.phone ?? '',
              textDirection: TextDirection.ltr,
              style: TextStyle(color: c.mut),
            ),
            const Spacer(),
            Text('${t.balance}: ', style: TextStyle(color: c.mut)),
            Num(f.money(bal), size: 16, color: bal > 0 ? c.warn : c.ok),
          ],
        ),
        if (snap.isLoading && ev.isEmpty)
          const Center(
            child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (ev.isEmpty)
          EmptyState('file', t.noItems)
        else
          MzTable(
            cols: [
              MzCol(t.date, width: 80),
              MzCol(t.items, flex: 2),
              MzCol(t.debit, end: true, width: 100),
              MzCol(t.creditCol, end: true, width: 100),
              MzCol(t.balance, end: true, width: 110),
            ],
            rows: [
              for (final e in shown)
                MzRow(
                  onTap: isCustomer && e.docId != null
                      ? () {
                          Navigator.pop(context);
                          showInvoice(root, e.docId!);
                        }
                      : null,
                  [
                    Text(f.date(e.date), style: const TextStyle(fontFeatures: tabular)),
                    Text(_stmtLabel(context, e.label), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Num(e.debit > 0 ? f.money(e.debit) : '', weight: FontWeight.w500),
                    Num(e.credit != 0 ? f.money(e.credit) : '', weight: FontWeight.w500, color: c.ok),
                    Num(f.money(e.balance)),
                  ],
                ),
            ],
          ),
      ],
      actions: [
        if ((party?.phone ?? '').isNotEmpty)
          MzButton(label: t.sendStmt, icon: 'wa', kind: BtnKind.wa, onTap: () => sendWhatsApp(context, ref, party!.phone, text)),
        if (bal > 0 && canPay)
          MzButton(
            label: isCustomer ? t.receive : t.paySup,
            icon: 'wallet',
            kind: BtnKind.pri,
            onTap: () {
              Navigator.pop(context);
              showPay(root, isCustomer ? 'cust' : 'sup', id);
            },
          ),
      ],
    );
  }
}

/// Add or edit a customer / supplier.
Future<void> showPartyEditor(BuildContext context, bool isCustomer, {PartyView? party}) {
  final name = TextEditingController(text: party?.name ?? ''), phone = TextEditingController(text: party?.phone ?? '');
  return showMz(
    context,
    (ctx) => Consumer(
      builder: (ctx, ref, _) {
        final t = ctx.t;
        Future<void> save() async {
          if (name.text.trim().isEmpty) return Toast.show(ctx, t.needName, bad: true);
          final repo = ref.read(peopleRepoProvider);
          if (party != null) {
            await repo.updateParty(isCustomer, party.id, name.text.trim(), phone.text.trim());
          } else if (isCustomer) {
            await repo.addCustomer(name.text, phone.text);
          } else {
            await repo.addSupplier(name.text, phone.text);
          }
          if (ctx.mounted) {
            Navigator.pop(ctx);
            Toast.show(context, t.partySaved);
          }
        }

        return DialogShell(
          title: party != null ? '${t.edit} · ${party.name}' : (isCustomer ? t.addCust : t.addSup),
          body: [
            Field(t.name, child: MzInput(controller: name, autofocus: true)),
            Field(
              t.phone,
              child: MzInput(controller: phone, dir: TextDirection.ltr, onSubmitted: (_) => save()),
            ),
          ],
          actions: [
            MzButton(label: t.cancel, onTap: () => Navigator.pop(ctx)),
            MzButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: save),
          ],
        );
      },
    ),
  );
}
