import '../core/calc.dart';
import 'db/database.dart';

export 'db/database.dart';

String nm(bool ar, String en, String arName) => ar ? (arName.isNotEmpty ? arName : en) : (en.isNotEmpty ? en : arName);

const activeStatuses = ['pending', 'preparing', 'ready'];

class ItemView {
  ItemView(this.item, this.cat, this.reserved);
  final Item item;
  final ItemCategory? cat;

  /// Held for active reservations (milli).
  final int reserved;

  String get id => item.id;
  int get avail => item.stockMilli - reserved;
  String get level => avail <= 0 ? 'out' : (avail <= item.lowMilli ? 'low' : 'ok');
  String get tone => cat?.tone ?? 'blue';
  String name(bool ar) => nm(ar, item.nameEn, item.nameAr);
  String other(bool ar) => ar ? item.nameEn : item.nameAr;
  String letter(bool ar) {
    final n = name(ar).trim();
    return n.isEmpty ? '?' : n.characters1;
  }
}

extension on String {
  String get characters1 => runes.isEmpty ? '?' : String.fromCharCode(runes.first);
}

class InvoiceView {
  InvoiceView(this.inv, this.lines, this.cust, this.payments);
  final Invoice inv;
  final List<InvoiceLine> lines;
  final Customer? cust;
  final List<Payment> payments;

  String get id => inv.id;
  String get status => payStatus(inv.totalCents, inv.paidCents);
  int get due => inv.totalCents - inv.paidCents;
}

class ResView {
  ResView(this.r, this.lines, this.cust);
  final Reservation r;
  final List<ReservationLine> lines;
  final Customer? cust;

  String get id => r.id;
  bool get active => activeStatuses.contains(r.status);
  bool get late => active && r.dueAt.isBefore(DateTime.now());
  int get due => r.totalCents - r.paidCents;
  String get payState => payStatus(r.totalCents, r.paidCents);
}

class PurchaseView {
  PurchaseView(this.p, this.lines, this.sup);
  final Purchase p;
  final List<PurchaseLine> lines;
  final Supplier? sup;
  String get status => payStatus(p.totalCents, p.paidCents);
  int get due => p.totalCents - p.paidCents;
}

/// A customer or supplier with their balance.
class PartyView {
  PartyView({required this.id, required this.name, required this.phone, required this.balance, required this.last, required this.open, required this.isCustomer});
  final String id, name, phone;
  final int balance;
  final DateTime? last;
  final int open;
  final bool isCustomer;
}

/// One line of a customer/supplier statement.
class StatementLine {
  StatementLine({required this.date, required this.label, this.debit = 0, this.credit = 0, this.docId});
  final DateTime date;
  final String label;
  final int debit, credit;
  final String? docId;
  int balance = 0;
}

/// What the customer paid with.
class PayIn {
  const PayIn({this.usdCents = 0, this.lbp = 0, this.method = 'cash'});
  final int usdCents;
  final int lbp;

  /// cash or card
  final String method;
}

class CartLine {
  CartLine({required this.itemId, required this.qtyMilli, required this.priceCents});
  final String itemId;
  int qtyMilli;
  final int priceCents;
  int get total => lineTotal(qtyMilli, priceCents);
}
