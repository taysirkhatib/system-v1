/// Everything a role can be allowed to do. Roles store a list of these keys,
/// so new rules can be added later without changing the database.
enum Perm {
  sell,
  discount,
  credit,
  reservations,
  invoices,
  payments,
  purchases,
  inventory,
  reports,
  settings,
  users,
  backups;

  static Set<Perm> parse(String csv) =>
      csv.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).map((s) => Perm.values.where((p) => p.name == s)).expand((x) => x).toSet();

  static String encode(Iterable<Perm> ps) => ps.map((p) => p.name).join(',');
}

/// Which pages need which permission (dashboard and settings page are always visible;
/// cards inside settings check their own permissions).
const pagePerm = <String, Perm?>{
  'dashboard': null,
  'pos': Perm.sell,
  'reservations': Perm.reservations,
  'invoices': Perm.invoices,
  'purchases': Perm.purchases,
  'accounts': Perm.payments,
  'inventory': Perm.inventory,
  'reports': Perm.reports,
  'settings': null,
};
