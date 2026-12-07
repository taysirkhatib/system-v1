import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';

/// The sale being built at the counter. Kept outside the page so quick search can add to it.
class CartModel extends ChangeNotifier {
  final List<CartLine> lines = [];

  /// '' = walk-in, 'new' = new customer, otherwise a customer id.
  String customer = '';
  String newName = '';
  String newPhone = '';
  String discount = '';

  /// cash or credit (debt: the rest goes on the customer's account)
  String method = 'cash';
  String usd = '';
  String lbp = '';
  String changeCurrency = 'USD';

  bool get isEmpty => lines.isEmpty;

  int inCart(String itemId, {int? skip}) {
    var s = 0;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].itemId == itemId && i != skip) s += lines[i].qtyMilli;
    }
    return s;
  }

  /// Adds a quantity (merging with an existing line), or replaces line [index].
  void put(String itemId, int qtyMilli, int priceCents, {int? index}) {
    if (index != null) {
      lines[index].qtyMilli = qtyMilli;
    } else {
      final ex = lines.where((l) => l.itemId == itemId && l.priceCents == priceCents).firstOrNull;
      if (ex != null) {
        ex.qtyMilli += qtyMilli;
      } else {
        lines.add(CartLine(itemId: itemId, qtyMilli: qtyMilli, priceCents: priceCents));
      }
    }
    notifyListeners();
  }

  void removeAt(int i) {
    lines.removeAt(i);
    notifyListeners();
  }

  void clear() {
    lines.clear();
    discount = '';
    usd = '';
    lbp = '';
    notifyListeners();
  }

  void reset() {
    lines.clear();
    customer = '';
    newName = '';
    newPhone = '';
    discount = '';
    method = 'cash';
    usd = '';
    lbp = '';
    changeCurrency = 'USD';
    notifyListeners();
  }

  void update(void Function(CartModel c) f) {
    f(this);
    notifyListeners();
  }
}

final cartProvider = ChangeNotifierProvider<CartModel>((ref) => CartModel());
