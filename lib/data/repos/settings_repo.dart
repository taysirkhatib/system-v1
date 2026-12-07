import 'package:drift/drift.dart';

import '../../core/calc.dart';
import '../db/database.dart';

/// Shop settings, read from the key/value table with defaults.
class AppSettings {
  const AppSettings(this.raw);
  final Map<String, String> raw;

  static const defaults = <String, String>{
    'shop': 'Mizan Butchery',
    'phone': '',
    'address': '',
    'vatNumber': '',
    'lang': 'en',
    'theme': 'light',
    'cur': '\$',
    'rate': '89500',
    'rateDate': '',
    'showLbp': '1',
    'vatOn': '0',
    'vatBp': '1100',
    'vatIncl': '0',
    'paper': '80',
    'footer': 'Thank you — fresh every day · شكراً لزيارتكم',
    'printer': '',
    'cc': '961',
    'side': '0',
    'tpl.conf.en': 'Hello {name}, your order {id} is booked at {shop}: {items}. Pickup {due}. Total {total}, remaining {remaining}.',
    'tpl.conf.ar': 'مرحباً {name}، تم تسجيل طلبك {id} لدى {shop}: {items}. الاستلام {due}. المجموع {total}، المتبقي {remaining}.',
    'tpl.ready.en': 'Hello {name}, your order {id} is ready for pickup at {shop}. Remaining to pay: {remaining}. See you soon!',
    'tpl.ready.ar': 'مرحباً {name}، طلبك {id} جاهز للاستلام من {shop}. المبلغ المتبقي: {remaining}. بانتظارك!',
    'tpl.debt.en': 'Hello {name}, a friendly reminder from {shop}: your balance is {balance}. Thank you!',
    'tpl.debt.ar': 'مرحباً {name}، تذكير لطيف من {shop}: رصيدك المستحق {balance}. شكراً لك!',
    'seq.inv': '1001',
    'seq.res': '301',
    'seq.pur': '501',
    'backup.password': '',
    'backup.last': '',
    'drive.creds': '',
    'drive.auto': '1',
    'drive.folder': '',
    'drive.lastUpload': '',
  };

  String s(String k) => raw[k] ?? defaults[k] ?? '';
  bool b(String k) => s(k) == '1';
  int i(String k) => int.tryParse(s(k)) ?? int.tryParse(defaults[k] ?? '') ?? 0;

  String get shop => s('shop');
  String get lang => s('lang');
  bool get ar => lang == 'ar';
  String get theme => s('theme');
  String get cur => s('cur');
  int get rate => i('rate').clamp(1, 1 << 40);
  bool get showLbp => b('showLbp');
  String get paper => s('paper');
  String get footer => s('footer');
  String get cc => s('cc');
  bool get sideCollapsed => b('side');
  VatConfig get vat => VatConfig(enabled: b('vatOn'), rateBp: i('vatBp'), included: b('vatIncl'));
  String tpl(String kind, String lang) => s('tpl.$kind.$lang');
}

class SettingsRepo {
  SettingsRepo(this.db);
  final AppDatabase db;

  Future<AppSettings> load() async {
    final rows = await db.select(db.settings).get();
    return AppSettings({for (final r in rows) r.id: r.value});
  }

  Stream<AppSettings> watch() => db.select(db.settings).watch().map((rows) => AppSettings({for (final r in rows) r.id: r.value}));

  Future<void> set(String key, String value) => db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(id: Value(key), value: value, updatedAt: Value(DateTime.now())),
      );

  Future<void> setAll(Map<String, String> m) => db.transaction(() async {
        for (final e in m.entries) {
          await set(e.key, e.value);
        }
      });

  /// Next document number for a sequence (inv, res, pur) and advances it.
  Future<int> nextSeq(String k) async {
    final cur = (await load()).i('seq.$k');
    await set('seq.$k', '${cur + 1}');
    return cur;
  }
}
