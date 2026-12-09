import 'package:flutter_test/flutter_test.dart';
import 'package:atreaos/core/calc.dart';
import 'package:atreaos/core/format.dart';
import 'package:atreaos/core/scale/scale.dart';

void main() {
  group('weights and money', () {
    test('line total rounds to the cent', () {
      expect(lineTotal(1500, 650), 975); // 1.5 kg x $6.50
      expect(lineTotal(333, 1000), 333);
      expect(lineTotal(1000, 1), 1);
    });

    test('quantity for an amount (sell by money)', () {
      expect(qtyForAmount(1000, 500), 2000); // $10 of $5/kg = 2 kg
      expect(qtyForAmount(0, 500), 0);
    });

    test('LBP conversions round to 1,000 LBP', () {
      expect(centsToLbp(100, 89500), 90000); // $1 = 89,500 -> 90,000
      expect(centsToLbp(1000, 89500), 895000);
      expect(lbpToCents(895000, 89500), 1000);
      expect(lbpToCents(100000, 89500), 112); // 1.117 -> $1.12
    });
  });

  group('VAT', () {
    test('off', () {
      final t = saleTotals(10000, 500, VatConfig.off);
      expect((t.subtotal, t.discount, t.vat, t.total), (10000, 500, 0, 9500));
    });
    test('added on top', () {
      final t = saleTotals(10000, 0, const VatConfig(enabled: true, rateBp: 1100));
      expect((t.vat, t.total), (1100, 11100));
    });
    test('included in prices', () {
      final t = saleTotals(11100, 0, const VatConfig(enabled: true, rateBp: 1100, included: true));
      expect((t.vat, t.total), (1100, 11100));
    });
    test('discount never exceeds the subtotal', () {
      final t = saleTotals(1000, 5000, VatConfig.off);
      expect((t.discount, t.total), (1000, 0));
    });
  });

  group('mixed USD + LBP tender', () {
    test('exact USD', () {
      final s = settle(2500, const Tender(usdCents: 2500, rate: 89500));
      expect((s.applied, s.remaining, s.changeCents), (2500, 0, 0));
    });
    test('part USD, part LBP, change back', () {
      // $25 total; customer gives $20 + 500,000 LBP (= $5.59) -> change $0.59
      final s = settle(2500, const Tender(usdCents: 2000, lbp: 500000, rate: 89500));
      expect(s.applied, 2500);
      expect(s.remaining, 0);
      expect(s.changeCents, 59);
      expect(s.changeLbp, centsToLbp(59, 89500));
    });
    test('not enough paid leaves a balance', () {
      final s = settle(2500, const Tender(usdCents: 1000, rate: 89500));
      expect((s.applied, s.remaining, s.changeCents), (1000, 1500, 0));
    });
  });

  test('payments clear the oldest open invoices first', () {
    final open = [
      ('b', DateTime(2026, 3, 2), 3000, 0),
      ('a', DateTime(2026, 3, 1), 2000, 500),
      ('c', DateTime(2026, 3, 3), 1000, 1000), // already paid
    ];
    expect(allocateOldestFirst(open, 4000), [('a', 1500), ('b', 2500)]);
    expect(allocateOldestFirst(open, 100000), [('a', 1500), ('b', 3000)]);
    expect(allocateOldestFirst(open, 0), isEmpty);
  });

  test('pay status', () {
    expect(payStatus(1000, 1000), 'paid');
    expect(payStatus(1000, 0), 'unpaid');
    expect(payStatus(1000, 400), 'partial');
  });

  group('parsing and formatting', () {
    test('parses decimal commas, grouping and Arabic digits', () {
      expect(parseCents('12.5'), 1250);
      expect(parseCents('12,5'), 1250);
      expect(parseCents('1,250.00'), 125000);
      expect(parseInt('250,000'), 250000);
      expect(parseMilli('١٫٥'), 1500);
      expect(parseCents(''), isNull);
      expect(parseCents('abc'), isNull);
    });
    test('formats money and quantities', () {
      const f = Fmt(cur: '\$', rate: 89500);
      expect(f.money(123450), '\$1,234.50');
      expect(f.money(-5), '-\$0.05');
      expect(f.qty(1500, 'kg'), '1.5 kg');
      expect(f.qty(2000, 'pc'), '2 pc');
      expect(f.lbp(100), '90,000 LBP');
    });
  });

  group('scale labels', () {
    test('weight label round trip', () {
      final code = ScaleLabel.build(prefix: 21, plu: 123, value: 1250);
      final l = ScaleLabel.parse(code)!;
      expect((l.plu, l.grams, l.priceCents), (123, 1250, null));
    });
    test('price label', () {
      final l = ScaleLabel.parse(ScaleLabel.build(prefix: 28, plu: 7, value: 899))!;
      expect((l.plu, l.grams, l.priceCents), (7, null, 899));
    });
    test('rejects bad check digit and other codes', () {
      final code = ScaleLabel.build(prefix: 21, plu: 123, value: 1250);
      final bad = code.substring(0, 12) + ((int.parse(code[12]) + 1) % 10).toString();
      expect(ScaleLabel.parse(bad), isNull);
      expect(ScaleLabel.parse('5901234123457'), isNull);
      expect(ScaleLabel.parse('123'), isNull);
    });
  });
}
