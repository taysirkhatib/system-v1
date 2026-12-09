// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class SAr extends S {
  SAr([String locale = 'ar']) : super(locale);

  @override
  String get a4 => 'فاتورة A4 / PDF';

  @override
  String get accounts => 'الديون والتسديد';

  @override
  String get activate => 'تفعيل';

  @override
  String get activateSub => 'أدخل مفتاح الترخيص الخاص بهذا الكمبيوتر.';

  @override
  String get activateTitle => 'تفعيل أتريا أو إس';

  @override
  String get active => 'فعّال';

  @override
  String get addCategory => 'إضافة فئة';

  @override
  String get addCust => 'إضافة زبون';

  @override
  String get addItem => 'إضافة صنف';

  @override
  String get addLine => 'إضافة صنف';

  @override
  String get addPay => 'دفعة';

  @override
  String get addRole => 'إضافة دور';

  @override
  String get addSup => 'إضافة مورد';

  @override
  String get addToCart => 'أضف للسلة';

  @override
  String get addUser => 'إضافة موظف';

  @override
  String get added => 'أُضيف';

  @override
  String get address => 'العنوان';

  @override
  String get adjust => 'تعديل المخزون';

  @override
  String get adjustShort => 'تعديل';

  @override
  String get alerts => 'بحاجة لمتابعة';

  @override
  String get all => 'الكل';

  @override
  String get allCats => 'الكل';

  @override
  String get allGood => 'كل شيء على ما يرام';

  @override
  String get allRes => 'كل الحجوزات';

  @override
  String get allSaved => 'تم حفظ كل التغييرات';

  @override
  String get alsoAllowed => 'ويمكنه أيضاً';

  @override
  String get amount => 'المبلغ';

  @override
  String get app => 'أتريا أو إس';

  @override
  String get arVersion => 'النسخة العربية';

  @override
  String get atGlance => 'لمحة سريعة';

  @override
  String get attSub => 'طلبات متأخرة ومخزون منخفض وأرصدة موردين';

  @override
  String get auto => 'تلقائي';

  @override
  String get avail => 'المتوفر';

  @override
  String get avgSale => 'متوسط البيع';

  @override
  String avgTicket(String x) {
    return 'متوسط الفاتورة $x';
  }

  @override
  String backedUp(String when) {
    return 'آخر نسخة احتياطية $when';
  }

  @override
  String get backspace => 'حذف';

  @override
  String get backup => 'نسخ نسخة احتياطية (JSON)';

  @override
  String get backupDone => 'تم حفظ النسخة الاحتياطية';

  @override
  String get backupFolder =>
      'تُحفظ نسخة مشفّرة كل يوم في Documents\\AtreaOS Backups، ويُحتفظ بآخر 30 نسخة.';

  @override
  String get backupNow => 'نسخ احتياطي الآن';

  @override
  String get backupPw => 'كلمة مرور النسخ (اختياري)';

  @override
  String get backupPwHint =>
      'لازمة للاستعادة على كمبيوتر آخر. إذا تُركت فارغة يُستخدم مفتاح أتريا أو إس المدمج.';

  @override
  String get backupsT => 'النسخ الاحتياطي';

  @override
  String get balance => 'الرصيد';

  @override
  String get beef => 'بقر';

  @override
  String get bestDay => 'أفضل يوم';

  @override
  String get bestOf => 'الأعلى في الفترة';

  @override
  String get bestToday => 'الأكثر مبيعاً';

  @override
  String get billTo => 'إلى';

  @override
  String get busiestHour => 'ساعة الذروة';

  @override
  String get byAmount => 'بالمبلغ';

  @override
  String get byCategory => 'المبيعات حسب الفئة';

  @override
  String get byKg => 'الوزن (كغ)';

  @override
  String get byPc => 'بالقطعة';

  @override
  String get byWeight => 'بالوزن';

  @override
  String get cancel => 'إلغاء';

  @override
  String get cancelRes => 'إلغاء الحجز';

  @override
  String get card => 'بطاقة';

  @override
  String get cart => 'السلة';

  @override
  String get cash => 'نقدي';

  @override
  String get catSaved => 'تم حفظ الفئة';

  @override
  String get categories => 'الفئات';

  @override
  String get category => 'الفئة';

  @override
  String get cc => 'رمز الدولة';

  @override
  String get change => 'الباقي للزبون';

  @override
  String get change2 => 'الباقي';

  @override
  String get changeGiven => 'الباقي المُعطى';

  @override
  String get changeIn => 'إعطاء الباقي بـ';

  @override
  String get checkout => 'إتمام البيع';

  @override
  String get checkoutPrint => 'إتمام وطباعة';

  @override
  String get chicken => 'دجاج';

  @override
  String get chooseCust => 'اختر زبوناً';

  @override
  String get chooseItems => 'اختر الأصناف';

  @override
  String get chooseSup => 'اختر مورداً';

  @override
  String get clear => 'مسح';

  @override
  String get clearAll => 'حذف كل بيانات المحل';

  @override
  String get clearAllQ =>
      'سيتم حذف كل الأصناف والمبيعات والطلبات والزبائن والموردين. يبقى المستخدمون والإعدادات والنسخ. هل تريد المتابعة؟';

  @override
  String get clearDone => 'تم حذف بيانات المحل';

  @override
  String get close => 'إغلاق';

  @override
  String get collapse => 'طي القائمة الجانبية';

  @override
  String get collectNow => 'المبلغ المقبوض الآن';

  @override
  String get collectedPct => 'من المبيعات محصّل';

  @override
  String get collectedToday => 'المقبوض اليوم';

  @override
  String get colour => 'اللون';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get copied => 'تم النسخ';

  @override
  String get copyCsv => 'نسخ CSV';

  @override
  String get copyId => 'نسخ الرقم';

  @override
  String get createAccount => 'إنشاء الحساب';

  @override
  String get credit => 'على الحساب';

  @override
  String get creditCol => 'دائن';

  @override
  String get curRate => 'العملة وسعر اليوم';

  @override
  String get curSym => 'رمز العملة';

  @override
  String get currentSale => 'البيع الحالي';

  @override
  String get custOwe => 'ديون الزبائن';

  @override
  String get custServed => 'زبائن بأسمائهم';

  @override
  String get customer => 'الزبون';

  @override
  String get customers => 'الزبائن';

  @override
  String get d30 => '30 يوماً';

  @override
  String get d7 => '7 أيام';

  @override
  String get daily => 'يومي';

  @override
  String get dangerHelp => 'امسح بيانات المحل التجريبية قبل أن تبدأ البيع.';

  @override
  String get dangerZone => 'منطقة الخطر';

  @override
  String get dark => 'داكن';

  @override
  String get darkMode => 'الوضع الداكن';

  @override
  String dashSub(String n) {
    return '$n طلبات للاستلام اليوم أو متأخرة. هذه نظرة سريعة على محلك.';
  }

  @override
  String get dashboard => 'الرئيسية';

  @override
  String get data => 'البيانات';

  @override
  String get date => 'التاريخ';

  @override
  String get debit => 'مدين';

  @override
  String get debt => 'دين';

  @override
  String debtorsN(String n) {
    return '$n زبائن عليهم رصيد';
  }

  @override
  String get deleteInv => 'حذف الفاتورة';

  @override
  String deleteInvQ(String n) {
    return 'حذف $n؟ ستعود أصنافها إلى المخزون وتُحذف دفعاتها. لا يمكن التراجع عن ذلك.';
  }

  @override
  String get deleteInvRes => ' وسيُعاد فتح الطلب الذي جاءت منه.';

  @override
  String get deleteItem => 'حذف الصنف';

  @override
  String get deleteItemQ => 'حذف هذا الصنف؟ تبقى الفواتير السابقة كما هي.';

  @override
  String get deposit => 'العربون المدفوع الآن';

  @override
  String get disabled => 'معطّل';

  @override
  String get discGiven => 'الخصومات الممنوحة';

  @override
  String get discount => 'حسم';

  @override
  String get dollarRate => 'سعر الدولار';

  @override
  String get done => 'تم';

  @override
  String get downFrom => 'انخفاض عن الأمس';

  @override
  String get driveAuto => 'رفع كل نسخة يومية إلى Google Drive';

  @override
  String get driveConnect => 'ربط Google Drive';

  @override
  String get driveConnected => 'متصل بـ Google Drive';

  @override
  String get driveDisconnect => 'فصل';

  @override
  String driveFail(String e) {
    return 'Google Drive: $e';
  }

  @override
  String get driveHelp => 'نسخة في حساب Google الخاص بك';

  @override
  String get driveNotSet =>
      'يحتاج Google Drive إلى معرّف OAuth في هذه النسخة (راجع README).';

  @override
  String get driveUploaded => 'تم الرفع إلى Google Drive';

  @override
  String get driveWait => 'أكمل تسجيل الدخول في المتصفح…';

  @override
  String get dueAmt => 'المستحق';

  @override
  String get dueLabel => 'الموعد';

  @override
  String get dueToday => 'استلام اليوم';

  @override
  String get edit => 'تعديل';

  @override
  String editInvT(String n) {
    return 'تعديل الفاتورة $n';
  }

  @override
  String get editItem => 'تعديل الصنف';

  @override
  String get editRes => 'تعديل الحجز';

  @override
  String get editRoles => 'الأدوار';

  @override
  String get editUser => 'تعديل الموظف';

  @override
  String get edition => 'الإصدار';

  @override
  String get emptyCart => 'اضغط على صنف لوزنه وإضافته إلى البيع';

  @override
  String get enVersion => 'النسخة الإنجليزية';

  @override
  String get enterHint => 'Enter';

  @override
  String get enterQty => 'أدخل الوزن أو الكمية أولاً';

  @override
  String get errDetails => 'التفاصيل';

  @override
  String get errorT => 'حدث خطأ';

  @override
  String get exact => 'المبلغ تماماً';

  @override
  String exceeds(String r) {
    return 'الكمية أكبر من المتوفر — $r محجوز للزبائن';
  }

  @override
  String get expand => 'توسيع القائمة الجانبية';

  @override
  String get fifoHint => 'تُخصم من أقدم الفواتير المفتوحة أولاً.';

  @override
  String get first150 => 'عرض آخر 150';

  @override
  String get firstName => 'الاسم';

  @override
  String get footer => 'تذييل الإيصال';

  @override
  String get footerHelp => 'يُطبع أسفل كل إيصال';

  @override
  String get fromRes => 'من الحجز';

  @override
  String get full => 'كامل';

  @override
  String get fullyPaid => 'مدفوع بالكامل — سلّم الطلب';

  @override
  String get g_money => 'المالية';

  @override
  String get g_ops => 'العمليات';

  @override
  String get g_stock => 'المخزون والتقارير';

  @override
  String get g_sys => 'النظام';

  @override
  String get ge => 'مساء الخير';

  @override
  String get genSub =>
      'كيف يظهر محلك على الإيصالات والرسائل، ولغة التطبيق وشكله، وسعر الدولار اليوم.';

  @override
  String giveBack(String a) {
    return 'أعد $a إلى الزبون';
  }

  @override
  String get gm => 'صباح الخير';

  @override
  String get grpCustomers => 'الزبائن';

  @override
  String get grpMoney => 'المال';

  @override
  String get grpSafety => 'الأمان';

  @override
  String get grpShop => 'المحل';

  @override
  String get half => 'النصف';

  @override
  String get handedOver => 'تم التسليم';

  @override
  String get handover => 'تسليم';

  @override
  String get handoverTitle => 'تسليم الطلب';

  @override
  String haveQ(String q) {
    return '$q في المخزون';
  }

  @override
  String hiAfternoon(String name) {
    return 'نهارك سعيد، $name';
  }

  @override
  String hiEvening(String name) {
    return 'مساء الخير، $name';
  }

  @override
  String hiMorning(String name) {
    return 'صباح الخير، $name';
  }

  @override
  String get hoConfirm => 'تسليم وإنشاء فاتورة';

  @override
  String get inCart => 'في السلة';

  @override
  String get inDrawer => 'نقداً وبطاقة اليوم';

  @override
  String get inLbp => 'بالليرة';

  @override
  String get inStock => 'في المخزن';

  @override
  String get insertT => 'إدراج:';

  @override
  String get invDeleted => 'تم حذف الفاتورة';

  @override
  String get invNo => 'فاتورة';

  @override
  String get invTitle => 'فاتورة';

  @override
  String get invUpdated => 'تم تعديل الفاتورة';

  @override
  String get inventory => 'المخزون';

  @override
  String get invoices => 'الفواتير';

  @override
  String invoicesN(String n) {
    return '$n فاتورة';
  }

  @override
  String get issued => 'تاريخ الإصدار';

  @override
  String get item => 'الصنف';

  @override
  String get itemDeleted => 'تم حذف الصنف';

  @override
  String get itemSaved => 'تم حفظ الصنف';

  @override
  String get items => 'الأصناف';

  @override
  String get itemsCount => 'الأصناف';

  @override
  String itemsN(String n) {
    return '$n أصناف';
  }

  @override
  String get kg => 'كغ';

  @override
  String get kgPerSale => 'كغ لكل عملية';

  @override
  String get kgSold => 'الكيلوغرامات المباعة';

  @override
  String get lamb => 'غنم';

  @override
  String get langHelp => 'العربية تجعل التطبيق كله من اليمين إلى اليسار';

  @override
  String get langTheme => 'اللغة والمظهر';

  @override
  String get language => 'اللغة';

  @override
  String get last7 => 'المبيعات آخر 7 أيام';

  @override
  String get lastAct => 'آخر حركة';

  @override
  String get lastBackup => 'آخر نسخة';

  @override
  String get lastName => 'الشهرة';

  @override
  String lateRes(String id, String name) {
    return '$id · $name لم يستلم بعد';
  }

  @override
  String get later => 'الدفع لاحقاً';

  @override
  String get lbp => 'ل.ل';

  @override
  String get lbpHelp => 'تحت كل مجموع بالدولار، في السلة وعلى الإيصالات';

  @override
  String leaveDebt(String x) {
    return 'سيُسجَّل $x ديناً على حساب الزبون';
  }

  @override
  String get left => 'متبقي';

  @override
  String licActive(String shop) {
    return 'مرخّص لـ $shop';
  }

  @override
  String get licInvalid => 'هذا المفتاح غير صالح.';

  @override
  String get licOtherMachine => 'هذا المفتاح لجهاز آخر.';

  @override
  String get licenseKey => 'مفتاح الترخيص';

  @override
  String get licenseT => 'الترخيص';

  @override
  String get licensedTo => 'مرخّص لـ';

  @override
  String get light => 'فاتح';

  @override
  String get lightMode => 'الوضع الفاتح';

  @override
  String get loadSample => 'البدء ببيانات تجريبية';

  @override
  String get loadSampleHint =>
      'يملأ أتريا أو إس بأصناف ومبيعات وطلبات واقعية للتجربة. يمكنك مسحها لاحقاً من الإعدادات.';

  @override
  String get lowAt => 'تنبيه عند أقل من';

  @override
  String get lowCount => 'منخفض أو نافد';

  @override
  String lowMsg(String q) {
    return 'بقي $q فقط';
  }

  @override
  String get machineId => 'رقم الجهاز';

  @override
  String get machineIdHint =>
      'أرسل هذا الرقم إلى بائع أتريا أو إس للحصول على مفتاح.';

  @override
  String get margin => 'الهامش';

  @override
  String marginOf(String p) {
    return 'هامش $p%';
  }

  @override
  String get markReady => 'جاهز للاستلام';

  @override
  String get menu => 'القائمة';

  @override
  String get money => 'العملة';

  @override
  String get monthly => 'شهري';

  @override
  String get more => 'المزيد';

  @override
  String get moveBack => 'إرجاع خطوة';

  @override
  String nCust(String n) {
    return '$n زبائن';
  }

  @override
  String nPages(String n) {
    return '$n صفحات';
  }

  @override
  String get name => 'الاسم';

  @override
  String get nameAr => 'الاسم (عربي)';

  @override
  String get nameEn => 'الاسم (إنجليزي)';

  @override
  String get navReceipts => 'الإيصالات والطباعة';

  @override
  String get navTax => 'الضريبة (TVA)';

  @override
  String get needCust => 'اختر زبوناً لتسجيل المتبقي على حسابه';

  @override
  String get needFirst => 'أدخل اسم الزبون';

  @override
  String get needLine => 'أبقِ صنفاً واحداً على الأقل';

  @override
  String get needName => 'أدخل اسم الزبون';

  @override
  String get needPage => 'اختر صفحة واحدة على الأقل';

  @override
  String get needUsername => 'أدخل اسم المستخدم';

  @override
  String get never => 'أبداً';

  @override
  String get newCust => '+ زبون جديد';

  @override
  String get newPassword => 'كلمة مرور جديدة (اتركها فارغة للإبقاء)';

  @override
  String get newPurchase => 'فاتورة شراء';

  @override
  String get newRes => 'حجز جديد';

  @override
  String get newSale => 'بيع جديد';

  @override
  String get newSaleT => 'بيع جديد';

  @override
  String get newStock => 'المخزون الجديد';

  @override
  String get newSup => '+ مورد جديد';

  @override
  String get newTotal => 'المجموع الجديد';

  @override
  String get noBackupYet => 'لا توجد نسخة احتياطية بعد';

  @override
  String get noBackups => 'لا توجد نسخ';

  @override
  String noCode(String c) {
    return 'لا يوجد صنف بالرمز $c';
  }

  @override
  String get noData => 'لا مبيعات في هذه الفترة';

  @override
  String get noInv => 'لا توجد فواتير مطابقة';

  @override
  String get noItems => 'لا نتائج';

  @override
  String get noMatch => 'لا نتائج';

  @override
  String get noPermission => 'ليست لديك صلاحية لهذا';

  @override
  String get noPhone => 'لا يوجد رقم هاتف';

  @override
  String get noPickups => 'لا استلامات اليوم';

  @override
  String get noPrinter =>
      'لا توجد طابعة. أضف طابعة في ويندوز أو اخترها من الإعدادات.';

  @override
  String get noRes => 'لا توجد حجوزات هنا';

  @override
  String get noSalesYet => 'لا مبيعات في هذه الفترة';

  @override
  String get noWaste => 'لا يوجد تالف';

  @override
  String get nobodyOwes => 'لا ديون على الزبائن';

  @override
  String get notConnected => 'غير متصل';

  @override
  String get notSet => 'غير محدد';

  @override
  String get notes => 'ملاحظات';

  @override
  String get nothingNow => 'لا شيء الآن';

  @override
  String get nothingToSettle => 'لا شيء للتسوية: المجموع لم يتغير';

  @override
  String get notify => 'إبلاغ';

  @override
  String get onBalance => 'أضفها إلى رصيده';

  @override
  String get openFolder => 'فتح المجلد';

  @override
  String openInv(String n) {
    return '$n فواتير مفتوحة';
  }

  @override
  String get openNow => 'مفتوح';

  @override
  String get openOrders => 'فتح الطلبات';

  @override
  String get openRes => 'الحجوزات المفتوحة';

  @override
  String get openResSub => 'اضغط «تم التسليم» عندما يستلم الزبون الطلب.';

  @override
  String get openStock => 'المخزون الافتتاحي';

  @override
  String get optional => 'اختياري';

  @override
  String get orWord => 'أو';

  @override
  String ordersN(String n) {
    return '$n طلبات';
  }

  @override
  String get other => 'أخرى';

  @override
  String get otherCat => 'أخرى';

  @override
  String get outMsg => 'نفد من المخزون';

  @override
  String get overdue => 'متأخر';

  @override
  String get overview => 'نظرة عامة';

  @override
  String oweSup(String name) {
    return 'عليك لـ $name';
  }

  @override
  String get owes => 'عليه';

  @override
  String get ownAccess =>
      'لا يمكنك تغيير صلاحياتك بنفسك. يمكن لحساب آخر لديه صلاحية «إضافة الموظفين وتعديلهم» ذلك.';

  @override
  String get owner => 'المالك';

  @override
  String get ownerAll => 'المالك يمكنه فتح كل شيء.';

  @override
  String get ownerName => 'اسمك';

  @override
  String get ownerRoleNote => 'دور المالك لديه كل الصلاحيات دائماً.';

  @override
  String get pagesG => 'الصفحات';

  @override
  String get pagesTitle => 'الصفحات التي يمكنه فتحها';

  @override
  String get paid => 'مدفوع';

  @override
  String get paidLbp => 'مدفوع بالليرة';

  @override
  String get paidNow => 'المدفوع الآن';

  @override
  String get paidSoFar => 'المدفوع حتى الآن';

  @override
  String get paidUsd => 'مدفوع بالدولار';

  @override
  String get paper => 'عرض ورق الطابعة';

  @override
  String get paperHelp => 'عرض لفة الإيصالات';

  @override
  String get partial => 'مدفوع جزئياً';

  @override
  String get partySaved => 'تم الحفظ';

  @override
  String get password => 'كلمة المرور';

  @override
  String get payBreak => 'تفصيل الدفعات';

  @override
  String get payBreakSub => 'آخر 7 أيام حسب طريقة الدفع';

  @override
  String get payLbp => 'ليرة';

  @override
  String get payMix => 'طرق الدفع';

  @override
  String get payRecorded => 'تم تسجيل الدفعة';

  @override
  String get paySup => 'دفع للمورد';

  @override
  String get payUsd => 'دولار';

  @override
  String get payment => 'دفعة';

  @override
  String get payments => 'الدفعات';

  @override
  String get pc => 'قطعة';

  @override
  String get pdf => 'حفظ PDF';

  @override
  String get pdfNote =>
      'اختر «حفظ كـ PDF» من نافذة الطباعة. التطبيق الكامل ينشئ ملف PDF مباشرة.';

  @override
  String get perKg => ' /كغ';

  @override
  String get perPc => ' /قطعة';

  @override
  String get perm_backups => 'النسخ والاستعادة';

  @override
  String get perm_credit => 'البيع على الحساب';

  @override
  String get perm_dashboard => 'الرئيسية والمجاميع اليومية';

  @override
  String get perm_discount => 'منح الحسومات';

  @override
  String get perm_editInvoices => 'تعديل الفواتير أو حذفها';

  @override
  String get perm_inventory => 'تعديل الأصناف والمخزون';

  @override
  String get perm_invoices => 'عرض الفواتير';

  @override
  String get perm_payments => 'تسجيل الدفعات';

  @override
  String get perm_purchases => 'المشتريات والموردون';

  @override
  String get perm_reports => 'عرض التقارير والأرباح';

  @override
  String get perm_reservations => 'إدارة الحجوزات';

  @override
  String get perm_sell => 'البيع';

  @override
  String get perm_settings => 'تغيير الإعدادات';

  @override
  String get perm_users => 'إضافة الموظفين وتعديلهم';

  @override
  String get permissions => 'الصلاحيات';

  @override
  String get ph_balance => 'الرصيد';

  @override
  String get ph_due => 'وقت الاستلام';

  @override
  String get ph_id => 'رقم الطلب';

  @override
  String get ph_items => 'الأصناف';

  @override
  String get ph_name => 'الاسم';

  @override
  String get ph_remaining => 'المتبقي';

  @override
  String get ph_shop => 'المحل';

  @override
  String get ph_total => 'المجموع';

  @override
  String get phone => 'الهاتف';

  @override
  String get phoneHelp => 'يتواصل الزبائن معك على هذا الرقم';

  @override
  String get pickBackup => 'اختر نسخة';

  @override
  String get pickDay => 'اختر يوماً';

  @override
  String get pickSub => 'اليوم أو متأخرة';

  @override
  String get pickupDate => 'تاريخ الاستلام';

  @override
  String get pickupTime => 'وقت الاستلام';

  @override
  String get pin => 'رمز PIN';

  @override
  String get pinBad => 'رمز PIN من 4 إلى 6 أرقام';

  @override
  String get pinOptional => 'رمز PIN من 4 إلى 6 أرقام (اختياري)';

  @override
  String get plu => 'رمز الميزان (PLU)';

  @override
  String get pos => 'بيع';

  @override
  String get preAll => 'كل الصفحات';

  @override
  String get preCashier => 'كاشير';

  @override
  String get preManager => 'مدير';

  @override
  String get prep => 'متبّل وجاهز';

  @override
  String get prepSub => 'طلبات جديدة وقيد التحضير حتى الغد';

  @override
  String get prepTitle => 'للتحضير';

  @override
  String get preview => 'معاينة الإيصال';

  @override
  String get previewCap => 'معاينة';

  @override
  String get previewHelp => 'يعرض آخر فاتورة';

  @override
  String get price => 'السعر';

  @override
  String get print => 'طباعة';

  @override
  String printFail(String e) {
    return 'تعذّرت الطباعة: $e';
  }

  @override
  String get printNote => 'تم الإرسال إلى الطابعة';

  @override
  String get printerHelp => 'الطابعة التي تُطبع عليها الإيصالات';

  @override
  String get printerL => 'الطابعة';

  @override
  String get profit => 'الربح الإجمالي';

  @override
  String get purList => 'فواتير الموردين';

  @override
  String get purMonth => 'مشتريات هذا الشهر';

  @override
  String get purNone => 'لا أصناف بعد';

  @override
  String get purPick => 'اضغط على صنف لإضافته، أو ابحث واضغط Enter.';

  @override
  String get purSaved => 'تم حفظ الشراء وتحديث المخزون';

  @override
  String get purchase => 'شراء';

  @override
  String get purchases => 'المشتريات';

  @override
  String get pwMismatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get pwShort => 'كلمة المرور 6 أحرف على الأقل';

  @override
  String get qa_pay => 'قبض أو دفع رصيد';

  @override
  String get qa_pur => 'إدخال بضاعة من مورد';

  @override
  String get qa_res => 'احجز طلباً لزبون';

  @override
  String get qa_sale => 'وزن وبيع';

  @override
  String get qty => 'الكمية';

  @override
  String get quick => 'مبالغ سريعة';

  @override
  String get quickAct => 'إجراءات سريعة';

  @override
  String get quickFill => 'تعبئة سريعة:';

  @override
  String get rate => 'ليرة لكل دولار';

  @override
  String get rateHelp => 'يُستخدم لكل مبلغ بالليرة اليوم';

  @override
  String rateLine(String r) {
    return '1\$ = $r ل.ل';
  }

  @override
  String get rateToday => 'سعر اليوم';

  @override
  String get rateUpdated => 'تم تحديث سعر الصرف';

  @override
  String readyN(String n) {
    return '$n جاهز للتسليم';
  }

  @override
  String get readyPickup => 'جاهز للاستلام';

  @override
  String get reason => 'السبب';

  @override
  String get receiptL => 'الإيصال';

  @override
  String get receiptS => 'الإيصالات والطباعة';

  @override
  String get receive => 'قبض دفعة';

  @override
  String get receiveStock => 'استلام';

  @override
  String get recent => 'آخر الفواتير';

  @override
  String get recentBackups => 'آخر النسخ';

  @override
  String get recentSub => 'آخر المبيعات';

  @override
  String get recordPay => 'تسجيل دفعة';

  @override
  String get refundL => 'مبلغ مُعاد';

  @override
  String get remaining => 'المتبقي';

  @override
  String get remainingLbp => 'المتبقي بالليرة';

  @override
  String get remind => 'إرسال تذكير';

  @override
  String get remindShort => 'تذكير';

  @override
  String get remove => 'حذف';

  @override
  String get reorder => 'طلب شراء';

  @override
  String get reports => 'التقارير';

  @override
  String get resCancelled => 'تم إلغاء الحجز';

  @override
  String get resSaved => 'تم حفظ الحجز';

  @override
  String get resShort => 'محجوز';

  @override
  String get reservations => 'الحجوزات';

  @override
  String get reserved => 'محجوز';

  @override
  String get reservedKg => 'محجوز للزبائن';

  @override
  String get resetDefault => 'إعادة النص الأصلي';

  @override
  String get resetDone => 'تمت إعادة البيانات';

  @override
  String get resetQ => 'استبدال كل البيانات ببيانات تجريبية جديدة؟';

  @override
  String get resetSample => 'إعادة البيانات التجريبية';

  @override
  String get restoreBackup => 'استعادة من نسخة احتياطية';

  @override
  String get restoreBad =>
      'هذا الملف ليس نسخة أتريا أو إس، أو كلمة مرور النسخ خاطئة.';

  @override
  String get restoreDone => 'تمت الاستعادة. سجّل الدخول من جديد.';

  @override
  String get restoreDrive => 'استعادة من Google Drive';

  @override
  String get restoreFile => 'استعادة من ملف';

  @override
  String get restoreQ =>
      'الاستعادة تستبدل كل بيانات هذا الكمبيوتر بالنسخة الاحتياطية. هل تريد المتابعة؟';

  @override
  String get restoreShort => 'استعادة';

  @override
  String revDays(String n) {
    return 'الإيرادات · آخر $n يوم';
  }

  @override
  String get revToday => 'الإيرادات · اليوم حسب الساعة';

  @override
  String get revenue => 'الإيرادات';

  @override
  String get rl_accounts => 'الديون';

  @override
  String get rl_dashboard => 'الرئيسية';

  @override
  String get rl_inventory => 'المخزون';

  @override
  String get rl_invoices => 'الفواتير';

  @override
  String get rl_pos => 'بيع';

  @override
  String get rl_purchases => 'الشراء';

  @override
  String get rl_reports => 'التقارير';

  @override
  String get rl_reservations => 'الطلبات';

  @override
  String get rl_settings => 'الإعدادات';

  @override
  String get role => 'الدور';

  @override
  String get roleName => 'اسم الدور';

  @override
  String get roleSaved => 'تم حفظ الدور';

  @override
  String get rs_other => 'أخرى';

  @override
  String get rs_spoiled => 'فاسد';

  @override
  String get rs_trim => 'تشذيب ودهن';

  @override
  String get rt_active => 'النشطة';

  @override
  String get rt_all => 'الكل';

  @override
  String get rt_cancelled => 'ملغاة';

  @override
  String get rt_collected => 'مستلمة';

  @override
  String get rt_ready => 'جاهزة';

  @override
  String get rt_today => 'اليوم';

  @override
  String get runLow => 'مخزون منخفض';

  @override
  String get s_low => 'منخفض';

  @override
  String get s_ok => 'جيد';

  @override
  String get s_out => 'نفد';

  @override
  String get saleDone => 'تمت عملية البيع';

  @override
  String saleSaved(String n) {
    return 'تم حفظ البيع · $n';
  }

  @override
  String get salesBy => 'المبيعات حسب الساعة';

  @override
  String get salesByDay => 'المبيعات حسب اليوم';

  @override
  String get salesCount => 'عمليات البيع';

  @override
  String get salesStats => 'إحصاءات المبيعات';

  @override
  String get salesStatsSub => 'الإيرادات حسب الساعة واليوم والشهر';

  @override
  String get sample =>
      'تم تحميل بيانات تجريبية لتجربة أتريا أو إس. امسحها من الإعدادات قبل بدء البيع الفعلي.';

  @override
  String get save => 'حفظ';

  @override
  String get saveChanges => 'حفظ التعديلات';

  @override
  String get saveCsv => 'حفظ CSV';

  @override
  String get saved => 'تم الحفظ';

  @override
  String get savedLocal => 'محفوظ على هذا الجهاز';

  @override
  String savedTo(String p) {
    return 'تم الحفظ في $p';
  }

  @override
  String get search => 'ابحث عن صنف…';

  @override
  String get search7 => 'بحث';

  @override
  String get searchAll => 'ابحث عن صنف أو زبون أو فاتورة…';

  @override
  String get searchInv => 'ابحث برقم الفاتورة أو الزبون…';

  @override
  String get searchP => 'بحث…';

  @override
  String get searchRes => 'ابحث بالاسم أو الهاتف أو الرقم…';

  @override
  String get sellPrice => 'سعر البيع';

  @override
  String get sendStmt => 'إرسال عبر واتساب';

  @override
  String get setCount => 'جرد';

  @override
  String get setGeneral => 'عام';

  @override
  String get settings => 'الإعدادات';

  @override
  String get settled => 'مسدّد';

  @override
  String get setupRestoreHint =>
      'تنتقل من كمبيوتر آخر؟ استعد نسخته الاحتياطية بدل البدء من الصفر.';

  @override
  String get setupSub => 'أنشئ حساب المالك لتسجيل الدخول.';

  @override
  String get setupTitle => 'إعداد المحل';

  @override
  String shareOf(String p) {
    return '$p% من المبيعات';
  }

  @override
  String get shop => 'بيانات المحل';

  @override
  String get shopName => 'اسم المحل';

  @override
  String get shopNameHelp => 'على الإيصالات والرسائل';

  @override
  String get shopSettingsPg => 'إعدادات المحل';

  @override
  String get showLbp => 'إظهار المجموع بالليرة';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signInSub => 'أهلاً بعودتك. سجّل الدخول لفتح الصندوق.';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String sinceN(String d) {
    return 'مدين منذ $d';
  }

  @override
  String get st_cancelled => 'ملغى';

  @override
  String get st_collected => 'تم الاستلام';

  @override
  String get st_open => 'مفتوح';

  @override
  String get st_pending => 'جديد';

  @override
  String get st_preparing => 'قيد التحضير';

  @override
  String get st_ready => 'جاهز';

  @override
  String get startFailSub =>
      'استعد آخر نسخة احتياطية للمتابعة. النسخ اليومية محفوظة في مجلد AtreaOS Backups داخل المستندات.';

  @override
  String get startFailT => 'تعذّر على أتريا أو إس فتح البيانات';

  @override
  String get startPrep => 'بدء التحضير';

  @override
  String get statement => 'كشف حساب';

  @override
  String get status => 'الحالة';

  @override
  String get statusNow => 'تم تحديث الحالة';

  @override
  String get stillOwed => 'غير مسدد';

  @override
  String get stockFine => 'المخزون بحالة جيدة';

  @override
  String get stockLeft => 'المخزون المتبقي الآن';

  @override
  String get stockSaved => 'تم تحديث المخزون';

  @override
  String stockShort(String q) {
    return 'المتوفر $q فقط';
  }

  @override
  String get stockValue => 'قيمة المخزون بالتكلفة';

  @override
  String get sub_accounts => 'من عليه لك، ولمن عليك';

  @override
  String get sub_dashboard => 'نظرة سريعة على المحل';

  @override
  String get sub_inventory => 'المخزون والمحجوز والمتاح للبيع';

  @override
  String get sub_invoices => 'كل المبيعات، مدفوعة أو مفتوحة';

  @override
  String get sub_pos => 'وزن وبيع وطباعة بثوانٍ';

  @override
  String get sub_purchases => 'فواتير الموردين ودخول المخزون';

  @override
  String get sub_reports => 'المبيعات والأرباح والمخزون يومياً';

  @override
  String get sub_reservations => 'الطلبات المحجوزة من الطلب حتى الاستلام';

  @override
  String get sub_settings => 'المحل والإيصالات والرسائل';

  @override
  String get subtotal => 'المجموع';

  @override
  String get supplier => 'المورد';

  @override
  String get suppliers => 'الموردون';

  @override
  String suppliersN(String n) {
    return '$n موردين';
  }

  @override
  String get symHelp => 'يظهر مع كل سعر';

  @override
  String get tabBooked => 'تأكيد الطلب';

  @override
  String get tagline => 'إدارة الملحمة';

  @override
  String takeMore(String a) {
    return 'خذ $a إضافية من الزبون';
  }

  @override
  String get takeNow => 'خذها الآن';

  @override
  String get taxS => 'الضريبة';

  @override
  String get templates => 'رسائل واتساب';

  @override
  String get tendered => 'المبلغ المستلم';

  @override
  String get thanks => 'شكراً لكم!';

  @override
  String get theme => 'المظهر';

  @override
  String get themeHelp => 'تلقائي يتبع إعدادات ويندوز';

  @override
  String get thermal => 'إيصال حراري';

  @override
  String get thisPurchase => 'هذه الفاتورة';

  @override
  String get today => 'اليوم';

  @override
  String get todaySales => 'مبيعات اليوم';

  @override
  String get tomorrow => 'غداً';

  @override
  String get tooLittle =>
      'المبلغ غير كافٍ — اختر «دين» لتسجيل الباقي على حساب الزبون';

  @override
  String get topItems => 'الأكثر مبيعاً';

  @override
  String totAvg(String total, String avg) {
    return 'المجموع $total · المعدل $avg يومياً';
  }

  @override
  String get total => 'الإجمالي';

  @override
  String get tplHint => 'المتغيرات:';

  @override
  String get tpl_conf => 'تأكيد الطلب';

  @override
  String get tpl_debt => 'تذكير بالدفع';

  @override
  String get tpl_ready => 'الطلب جاهز';

  @override
  String get trend7 => 'اتجاه 7 أيام';

  @override
  String get tryAgain => 'حاول مجدداً';

  @override
  String get unit => 'طريقة البيع';

  @override
  String get unitCost => 'التكلفة';

  @override
  String get unpaid => 'غير مدفوع';

  @override
  String get unpaidAmt => 'غير مسدد';

  @override
  String get upFrom => 'ارتفاع عن الأمس';

  @override
  String get update => 'تحديث';

  @override
  String get usePassword => 'استخدام كلمة المرور';

  @override
  String get usePin => 'استخدام PIN';

  @override
  String get userSaved => 'تم حفظ المستخدم';

  @override
  String get username => 'اسم المستخدم';

  @override
  String get usernameTaken => 'اسم المستخدم مستخدم مسبقاً';

  @override
  String get usersT => 'الموظفون والصلاحيات';

  @override
  String get vat => 'الضريبة';

  @override
  String get vatEnable => 'احتساب الضريبة';

  @override
  String get vatHelp => 'تُضاف الضريبة إلى كل عملية بيع';

  @override
  String get vatIncl => 'الأسعار تشمل الضريبة';

  @override
  String vatLine(String p) {
    return 'الضريبة $p%';
  }

  @override
  String get vatNo => 'الرقم الضريبي';

  @override
  String get vatNoHelp => 'فقط إذا كنت تفرض الضريبة';

  @override
  String vatNoLine(String n) {
    return 'الرقم الضريبي $n';
  }

  @override
  String get vatRate => 'نسبة الضريبة (%)';

  @override
  String get vatRateL => 'نسبة الضريبة';

  @override
  String version(String v) {
    return 'الإصدار $v';
  }

  @override
  String get viewAll => 'عرض الكل';

  @override
  String get viewDetails => 'عرض التفاصيل';

  @override
  String get vsPrev => 'مقارنة بالسابق';

  @override
  String get vsY => 'مقارنة بالأمس';

  @override
  String get walkin => 'زبون عابر';

  @override
  String get wasDue => 'كان موعده';

  @override
  String get waste => 'تالف';

  @override
  String get wasteRange => 'التالف المسجّل';

  @override
  String get weekShort => 'هذا الأسبوع';

  @override
  String get weekly => 'أسبوعي';

  @override
  String get whatsapp => 'واتساب';

  @override
  String get whoOwes => 'الأعلى ديناً';

  @override
  String get wrongLogin => 'اسم المستخدم أو كلمة المرور غير صحيحة';

  @override
  String get wrongPin => 'رمز PIN غير صحيح';

  @override
  String get yesterday => 'أمس';

  @override
  String get youOwe => 'ديون للموردين';
}
