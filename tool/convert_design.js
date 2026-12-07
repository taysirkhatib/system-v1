// Converts the prototype's strings (L) and icons (ICON) into ARB files and a Dart icon map.
// usage: node convert.js <prototype.html> <projectRoot>
const fs = require('fs'), path = require('path');
const [, , htmlPath, root] = process.argv;
const h = fs.readFileSync(htmlPath, 'utf8');
const s = h.indexOf('const L={'), e = h.indexOf('const ICON=');
const L = eval('(' + h.slice(s + 8, e).trim().replace(/;$/, '') + ')');
const i2 = h.indexOf('const ICON='), i3 = h.indexOf('};', i2);
const ICON = eval('(' + h.slice(i2 + 11, i3 + 1) + ')');

// Strings added for parts the prototype does not cover, or reworded for the installed app.
const X = {
  tplHint: ['Placeholders:', 'المتغيرات:'],
  sample: ['Sample data is loaded so you can try Mizan. Clear it in Settings before the shop starts selling.', 'تم تحميل بيانات تجريبية لتجربة ميزان. امسحها من الإعدادات قبل بدء البيع الفعلي.'],
  printNote: ['Sent to the printer', 'تم الإرسال إلى الطابعة'],
  activateTitle: ['Activate Mizan', 'تفعيل ميزان'],
  activateSub: ['Enter the license key you received for this computer.', 'أدخل مفتاح الترخيص الخاص بهذا الكمبيوتر.'],
  machineId: ['Machine ID', 'رقم الجهاز'],
  machineIdHint: ['Send this ID to your Mizan seller to receive a key.', 'أرسل هذا الرقم إلى بائع ميزان للحصول على مفتاح.'],
  copyId: ['Copy ID', 'نسخ الرقم'],
  licenseKey: ['License key', 'مفتاح الترخيص'],
  activate: ['Activate', 'تفعيل'],
  licInvalid: ['This key is not valid.', 'هذا المفتاح غير صالح.'],
  licOtherMachine: ['This key belongs to a different computer.', 'هذا المفتاح لجهاز آخر.'],
  licActive: ['Licensed to {shop}', 'مرخّص لـ {shop}'],
  licenseT: ['License', 'الترخيص'],
  edition: ['Edition', 'الإصدار'],
  issued: ['Issued', 'تاريخ الإصدار'],
  setupTitle: ['Set up your shop', 'إعداد المحل'],
  setupSub: ['Create the owner account. You will use it to sign in.', 'أنشئ حساب المالك لتسجيل الدخول.'],
  ownerName: ['Your name', 'اسمك'],
  username: ['Username', 'اسم المستخدم'],
  password: ['Password', 'كلمة المرور'],
  confirmPassword: ['Confirm password', 'تأكيد كلمة المرور'],
  pinOptional: ['PIN, 4–6 digits (optional)', 'رمز PIN من 4 إلى 6 أرقام (اختياري)'],
  loadSample: ['Start with sample data', 'البدء ببيانات تجريبية'],
  loadSampleHint: ['Fills Mizan with realistic items, sales and orders so you can try it. Clear it later in Settings.', 'يملأ ميزان بأصناف ومبيعات وطلبات واقعية للتجربة. يمكنك مسحها لاحقاً من الإعدادات.'],
  createAccount: ['Create account', 'إنشاء الحساب'],
  pwShort: ['Password must be at least 6 characters', 'كلمة المرور 6 أحرف على الأقل'],
  pwMismatch: ['Passwords do not match', 'كلمتا المرور غير متطابقتين'],
  pinBad: ['PIN must be 4 to 6 digits', 'رمز PIN من 4 إلى 6 أرقام'],
  needUsername: ['Enter a username', 'أدخل اسم المستخدم'],
  signIn: ['Sign in', 'تسجيل الدخول'],
  signInSub: ['Welcome back. Sign in to open the till.', 'أهلاً بعودتك. سجّل الدخول لفتح الصندوق.'],
  usePin: ['Use PIN', 'استخدام PIN'],
  usePassword: ['Use password', 'استخدام كلمة المرور'],
  pin: ['PIN', 'رمز PIN'],
  wrongLogin: ['Wrong username or password', 'اسم المستخدم أو كلمة المرور غير صحيحة'],
  wrongPin: ['Wrong PIN', 'رمز PIN غير صحيح'],
  signOut: ['Sign out', 'تسجيل الخروج'],
  noPermission: ['You don’t have permission for this', 'ليست لديك صلاحية لهذا'],
  payUsd: ['USD', 'دولار'],
  payLbp: ['LBP', 'ليرة'],
  changeIn: ['Give change in', 'إعطاء الباقي بـ'],
  rateToday: ['Today’s rate', 'سعر اليوم'],
  rateLine: ['\$1 = {r} LBP', '1\$ = {r} ل.ل'],
  paidUsd: ['Paid in USD', 'مدفوع بالدولار'],
  paidLbp: ['Paid in LBP', 'مدفوع بالليرة'],
  changeGiven: ['Change given', 'الباقي المُعطى'],
  exact: ['Exact', 'المبلغ تماماً'],
  rateUpdated: ['Exchange rate updated', 'تم تحديث سعر الصرف'],
  vat: ['VAT', 'الضريبة'],
  vatLine: ['VAT {p}%', 'الضريبة {p}%'],
  vatEnable: ['Charge VAT', 'احتساب الضريبة'],
  vatRate: ['VAT rate (%)', 'نسبة الضريبة (%)'],
  vatIncl: ['Prices already include VAT', 'الأسعار تشمل الضريبة'],
  vatNo: ['VAT number', 'الرقم الضريبي'],
  taxS: ['Tax', 'الضريبة'],
  backupsT: ['Backups', 'النسخ الاحتياطي'],
  backupNow: ['Back up now', 'نسخ احتياطي الآن'],
  restoreFile: ['Restore from file', 'استعادة من ملف'],
  restoreDrive: ['Restore from Google Drive', 'استعادة من Google Drive'],
  lastBackup: ['Last backup', 'آخر نسخة'],
  never: ['Never', 'أبداً'],
  backupDone: ['Backup saved', 'تم حفظ النسخة الاحتياطية'],
  backupFolder: ['An encrypted copy is saved every day in Documents\\Mizan Backups. The last 30 are kept.', 'تُحفظ نسخة مشفّرة كل يوم في Documents\\Mizan Backups، ويُحتفظ بآخر 30 نسخة.'],
  openFolder: ['Open folder', 'فتح المجلد'],
  restoreQ: ['Restoring replaces all data on this computer with the backup. Continue?', 'الاستعادة تستبدل كل بيانات هذا الكمبيوتر بالنسخة الاحتياطية. هل تريد المتابعة؟'],
  restoreDone: ['Backup restored. Sign in again.', 'تمت الاستعادة. سجّل الدخول من جديد.'],
  restoreBad: ['This file is not a Mizan backup, or the backup password is wrong.', 'هذا الملف ليس نسخة ميزان، أو كلمة مرور النسخ خاطئة.'],
  backupPw: ['Backup password (optional)', 'كلمة مرور النسخ (اختياري)'],
  backupPwHint: ['Needed to restore on another computer. Empty uses Mizan’s built-in key.', 'لازمة للاستعادة على كمبيوتر آخر. إذا تُركت فارغة يُستخدم مفتاح ميزان المدمج.'],
  driveConnect: ['Connect Google Drive', 'ربط Google Drive'],
  driveConnected: ['Connected to Google Drive', 'متصل بـ Google Drive'],
  driveDisconnect: ['Disconnect', 'فصل'],
  driveNotSet: ['Google Drive needs an OAuth client ID in this build (see README).', 'يحتاج Google Drive إلى معرّف OAuth في هذه النسخة (راجع README).'],
  driveAuto: ['Upload each daily backup to Google Drive', 'رفع كل نسخة يومية إلى Google Drive'],
  driveUploaded: ['Uploaded to Google Drive', 'تم الرفع إلى Google Drive'],
  driveFail: ['Google Drive: {e}', 'Google Drive: {e}'],
  driveWait: ['Finish signing in in your browser…', 'أكمل تسجيل الدخول في المتصفح…'],
  pickBackup: ['Choose a backup', 'اختر نسخة'],
  noBackups: ['No backups found', 'لا توجد نسخ'],
  clearAll: ['Delete all shop data', 'حذف كل بيانات المحل'],
  clearAllQ: ['This deletes all items, sales, orders, customers and suppliers. Users, settings and backups stay. Continue?', 'سيتم حذف كل الأصناف والمبيعات والطلبات والزبائن والموردين. يبقى المستخدمون والإعدادات والنسخ. هل تريد المتابعة؟'],
  clearDone: ['All shop data deleted', 'تم حذف بيانات المحل'],
  usersT: ['Users & permissions', 'المستخدمون والصلاحيات'],
  addUser: ['Add user', 'إضافة مستخدم'],
  editUser: ['Edit user', 'تعديل المستخدم'],
  role: ['Role', 'الدور'],
  editRoles: ['Roles', 'الأدوار'],
  addRole: ['Add role', 'إضافة دور'],
  roleName: ['Role name', 'اسم الدور'],
  active: ['Active', 'فعّال'],
  disabled: ['Disabled', 'معطّل'],
  newPassword: ['New password (empty keeps the current one)', 'كلمة مرور جديدة (اتركها فارغة للإبقاء)'],
  userSaved: ['User saved', 'تم حفظ المستخدم'],
  usernameTaken: ['This username is already used', 'اسم المستخدم مستخدم مسبقاً'],
  permissions: ['Permissions', 'الصلاحيات'],
  ownerRoleNote: ['The Owner role always has every permission.', 'دور المالك لديه كل الصلاحيات دائماً.'],
  roleSaved: ['Role saved', 'تم حفظ الدور'],
  perm_sell: ['Sell at the counter', 'البيع'],
  perm_discount: ['Give discounts', 'منح الحسومات'],
  perm_credit: ['Sell on account', 'البيع على الحساب'],
  perm_reservations: ['Manage reservations', 'إدارة الحجوزات'],
  perm_invoices: ['View invoices', 'عرض الفواتير'],
  perm_payments: ['Record payments', 'تسجيل الدفعات'],
  perm_purchases: ['Purchases & suppliers', 'المشتريات والموردون'],
  perm_inventory: ['Edit items & stock', 'تعديل الأصناف والمخزون'],
  perm_reports: ['See reports & profit', 'عرض التقارير والأرباح'],
  perm_settings: ['Change settings', 'تغيير الإعدادات'],
  perm_users: ['Manage users', 'إدارة المستخدمين'],
  perm_backups: ['Backups & restore', 'النسخ والاستعادة'],
  categories: ['Categories', 'الفئات'],
  addCategory: ['Add category', 'إضافة فئة'],
  colour: ['Colour', 'اللون'],
  catSaved: ['Category saved', 'تم حفظ الفئة'],
  plu: ['Scale code (PLU)', 'رمز الميزان (PLU)'],
  noCode: ['No item with code {c}', 'لا يوجد صنف بالرمز {c}'],
  deleteItem: ['Delete item', 'حذف الصنف'],
  deleteItemQ: ['Delete this item? Past invoices keep it.', 'حذف هذا الصنف؟ تبقى الفواتير السابقة كما هي.'],
  itemDeleted: ['Item deleted', 'تم حذف الصنف'],
  noPhone: ['No phone number saved', 'لا يوجد رقم هاتف'],
  savedTo: ['Saved to {p}', 'تم الحفظ في {p}'],
  saveCsv: ['Save CSV', 'حفظ CSV'],
  printFail: ['Could not print: {e}', 'تعذّرت الطباعة: {e}'],
  version: ['Version {v}', 'الإصدار {v}'],
  weekShort: ['This week', 'هذا الأسبوع'],
  errorT: ['Something went wrong', 'حدث خطأ'],
  vatNoLine: ['VAT no. {n}', 'الرقم الضريبي {n}'],
  inLbp: ['In LBP', 'بالليرة'],
  remainingLbp: ['Remaining in LBP', 'المتبقي بالليرة'],
  change2: ['Change', 'الباقي'],
  tooLittle: ['Not enough paid — choose Debt to put the rest on a customer’s account', 'المبلغ غير كافٍ — اختر «دين» لتسجيل الباقي على حساب الزبون'],
  debt: ['Debt', 'دين'],
  checkoutPrint: ['Complete & print', 'إتمام وطباعة'],
  saleSaved: ['Sale saved · {n}', 'تم حفظ البيع · {n}'],
  noPrinter: ['Sale saved · {n} — no printer found. Add a printer in Windows or choose one in Settings.', 'تم حفظ البيع · {n} — لا توجد طابعة. أضف طابعة في ويندوز أو اخترها من الإعدادات.'],
};
Object.assign(L, X);

const keyOk = k => /^[a-z][A-Za-z0-9_]*$/.test(k);
function arb(li, locale) {
  const o = { '@@locale': locale };
  for (const k of Object.keys(L).sort()) {
    if (!keyOk(k)) throw new Error('bad key ' + k);
    const v = L[k][li];
    o[k] = v;
    const ph = [...new Set((L[k][0].match(/\{(\w+)\}/g) || []).map(x => x.slice(1, -1)))];
    if (ph.length) o['@' + k] = { placeholders: Object.fromEntries(ph.map(p => [p, { type: 'String' }])) };
  }
  return JSON.stringify(o, null, 2) + '\n';
}
const l10n = path.join(root, 'lib', 'l10n');
fs.mkdirSync(l10n, { recursive: true });
fs.writeFileSync(path.join(l10n, 'app_en.arb'), arb(0, 'en'));
fs.writeFileSync(path.join(l10n, 'app_ar.arb'), arb(1, 'ar'));

const extraIcons = {
  lock: '<rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/>',
  key: '<circle cx="8" cy="15" r="4"/><path d="M11 12l9-9M17 6l3 3M15 8l2 2"/>',
  cloud: '<path d="M7 18h10a4 4 0 0 0 .6-8A6 6 0 0 0 6.2 9.2 4.5 4.5 0 0 0 7 18z"/>',
  upload: '<path d="M12 16V4M7 9l5-5 5 5M4 20h16"/>',
  download: '<path d="M12 4v12M7 11l5 5 5-5M4 20h16"/>',
  users: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.5-5.5 6.5-5.5s5.7 2 6.5 5.5"/><path d="M16 4.5a3.5 3.5 0 0 1 0 7M18 14.5c1.8.6 3 2.6 3.5 5.5"/>',
  shield: '<path d="M12 3l8 3v6c0 4.5-3.4 8-8 9-4.6-1-8-4.5-8-9V6z"/><path d="M9 12l2 2 4-4"/>',
  logout: '<path d="M15 4h3a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-3"/><path d="M10 8l-4 4 4 4M6 12h10"/>',
  eye: '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
  tag: '<path d="M3 12V4h8l10 10-8 8z"/><circle cx="7.5" cy="8.5" r="1.5"/>',
  barcode: '<path d="M4 6v12M7 6v12M11 6v12M14 6v12M17 6v12M20 6v12"/>',
  refresh: '<path d="M20 11a8 8 0 0 0-14.8-4M4 4v4h4M4 13a8 8 0 0 0 14.8 4M20 20v-4h-4"/>',
  folder: '<path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',
};
const all = { ...ICON, ...extraIcons };
let d = '// GENERATED from design/mizan-design-preview7.html by the conversion script. Stroke icons, 24x24.\n// ignore_for_file: lines_longer_than_80_chars\n\nconst Map<String, String> kIconPaths = {\n';
for (const [k, v] of Object.entries(all)) d += `  '${k}': '${v.replace(/'/g, "\\'")}',\n`;
d += '};\n';
const uiDir = path.join(root, 'lib', 'core', 'ui');
fs.mkdirSync(uiDir, { recursive: true });
fs.writeFileSync(path.join(uiDir, 'icon_paths.dart'), d);
console.log('strings', Object.keys(L).length, 'icons', Object.keys(all).length);

// Runtime lookup for keys picked dynamically (statuses, categories, permissions…).
const simple = Object.keys(L).filter(k => !/\{\w+\}/.test(L[k][0])).sort();
let tk = "// GENERATED by tool/convert_design.js — do not edit.\nimport 'app_localizations.dart';\n\n/// Looks up a translation by key name (only keys without placeholders).\nString trKey(S t, String key) {\n  switch (key) {\n";
for (const k of simple) tk += `    case '${k}':\n      return t.${k};\n`;
tk += "    default:\n      return key;\n  }\n}\n";
fs.writeFileSync(path.join(l10n, 'tr_key.dart'), tk);
