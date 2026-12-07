/// Money and quantity maths. Money is always integer cents (USD), quantities are
/// integer milli-units (grams for kg items, 1/1000 piece for piece items).
library;

/// Line total in cents for a quantity (milli-units) at a unit price (cents per kg / per piece).
int lineTotal(int qtyMilli, int priceCents) => (qtyMilli * priceCents / 1000).round();

/// Quantity (milli) that a money amount buys at a unit price.
int qtyForAmount(int amountCents, int priceCents) =>
    priceCents <= 0 ? 0 : (amountCents * 1000 / priceCents).round();

/// LBP amount -> USD cents at a rate (LBP per 1 USD).
int lbpToCents(int lbp, int rate) => rate <= 0 ? 0 : (lbp * 100 / rate).round();

/// USD cents -> LBP, rounded to the nearest 1,000 LBP (smallest note in practical use).
int centsToLbp(int cents, int rate) => ((cents * rate / 100) / 1000).round() * 1000;

/// Payment status of a document with a total and an amount paid.
String payStatus(int totalCents, int paidCents) {
  if (paidCents >= totalCents) return 'paid';
  if (paidCents > 0) return 'partial';
  return 'unpaid';
}

class VatConfig {
  final bool enabled;
  final int rateBp; // basis points: 1100 = 11%
  final bool included; // prices already include VAT
  const VatConfig({this.enabled = false, this.rateBp = 1100, this.included = false});
  static const off = VatConfig();
}

class Totals {
  final int subtotal, discount, vat, total;
  const Totals(this.subtotal, this.discount, this.vat, this.total);
}

/// Totals for a sale: subtotal - discount, then VAT added on top (or extracted when prices include it).
Totals saleTotals(int subtotal, int discountCents, VatConfig vat) {
  final disc = discountCents.clamp(0, subtotal);
  final net = subtotal - disc;
  if (!vat.enabled || vat.rateBp <= 0) return Totals(subtotal, disc, 0, net);
  if (vat.included) {
    final ex = (net * 10000 / (10000 + vat.rateBp)).round();
    return Totals(subtotal, disc, net - ex, net);
  }
  final v = (net * vat.rateBp / 10000).round();
  return Totals(subtotal, disc, v, net + v);
}

/// What the customer handed over (USD and/or LBP), and how it settles a total.
class Tender {
  final int usdCents;
  final int lbp;
  final int rate;
  const Tender({this.usdCents = 0, this.lbp = 0, required this.rate});

  int get valueCents => usdCents + lbpToCents(lbp, rate);
}

class Settlement {
  /// Amount applied to the invoice (never more than the total).
  final int applied;

  /// Still owed after this payment (goes on the customer's account).
  final int remaining;

  /// Change owed back to the customer, in USD cents.
  final int changeCents;

  /// The same change expressed in LBP (rounded to 1,000).
  final int changeLbp;

  const Settlement(this.applied, this.remaining, this.changeCents, this.changeLbp);
}

Settlement settle(int total, Tender t) {
  final v = t.valueCents;
  final applied = v < total ? v : total;
  final change = v > total ? v - total : 0;
  return Settlement(applied, total - applied, change, centsToLbp(change, t.rate));
}

/// Allocates [amount] to open documents, oldest first. Returns (docId, amount) pairs.
/// [open] must be (id, date, total, paid).
List<(String, int)> allocateOldestFirst(
    List<(String id, DateTime date, int total, int paid)> open, int amount) {
  final sorted = [...open]..sort((a, b) => a.$2.compareTo(b.$2));
  final out = <(String, int)>[];
  var left = amount;
  for (final d in sorted) {
    if (left <= 0) break;
    final due = d.$3 - d.$4;
    if (due <= 0) continue;
    final take = due < left ? due : left;
    out.add((d.$1, take));
    left -= take;
  }
  return out;
}
