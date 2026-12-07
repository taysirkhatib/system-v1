// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SEn extends S {
  SEn([String locale = 'en']) : super(locale);

  @override
  String get a4 => 'A4 invoice / PDF';

  @override
  String get accounts => 'Debts & payments';

  @override
  String get activate => 'Activate';

  @override
  String get activateSub =>
      'Enter the license key you received for this computer.';

  @override
  String get activateTitle => 'Activate Mizan';

  @override
  String get active => 'Active';

  @override
  String get addCategory => 'Add category';

  @override
  String get addCust => 'Add customer';

  @override
  String get addItem => 'Add item';

  @override
  String get addLine => 'Add item';

  @override
  String get addPay => 'Payment';

  @override
  String get addRole => 'Add role';

  @override
  String get addSup => 'Add supplier';

  @override
  String get addToCart => 'Add to cart';

  @override
  String get addUser => 'Add user';

  @override
  String get added => 'Added';

  @override
  String get address => 'Address';

  @override
  String get adjust => 'Adjust stock';

  @override
  String get alerts => 'Needs attention';

  @override
  String get all => 'All';

  @override
  String get allGood => 'All clear — nothing needs attention';

  @override
  String get amount => 'Amount';

  @override
  String get app => 'Mizan';

  @override
  String get attSub => 'Overdue orders, low stock and supplier balances';

  @override
  String get auto => 'Auto';

  @override
  String get avail => 'Available';

  @override
  String avgTicket(String x) {
    return 'avg sale $x';
  }

  @override
  String get backspace => 'Delete';

  @override
  String get backup => 'Copy backup (JSON)';

  @override
  String get backupDone => 'Backup saved';

  @override
  String get backupFolder =>
      'An encrypted copy is saved every day in Documents\\Mizan Backups. The last 30 are kept.';

  @override
  String get backupNow => 'Back up now';

  @override
  String get backupPw => 'Backup password (optional)';

  @override
  String get backupPwHint =>
      'Needed to restore on another computer. Empty uses Mizan’s built-in key.';

  @override
  String get backupsT => 'Backups';

  @override
  String get balance => 'Balance';

  @override
  String get beef => 'Beef';

  @override
  String get bestOf => 'Best of the period';

  @override
  String get billTo => 'Bill to';

  @override
  String get byAmount => 'By amount';

  @override
  String get byKg => 'Weight (kg)';

  @override
  String get byPc => 'Piece';

  @override
  String get byWeight => 'By weight';

  @override
  String get cancel => 'Cancel';

  @override
  String get cancelRes => 'Cancel reservation';

  @override
  String get card => 'Card';

  @override
  String get cart => 'Cart';

  @override
  String get cash => 'Cash';

  @override
  String get catSaved => 'Category saved';

  @override
  String get categories => 'Categories';

  @override
  String get category => 'Category';

  @override
  String get cc => 'Country code';

  @override
  String get change => 'Change';

  @override
  String get change2 => 'Change';

  @override
  String get changeGiven => 'Change given';

  @override
  String get changeIn => 'Give change in';

  @override
  String get checkout => 'Complete sale';

  @override
  String get checkoutPrint => 'Complete & print';

  @override
  String get chicken => 'Chicken';

  @override
  String get chooseCust => 'Choose a customer';

  @override
  String get chooseSup => 'Choose a supplier';

  @override
  String get clear => 'Clear';

  @override
  String get clearAll => 'Delete all shop data';

  @override
  String get clearAllQ =>
      'This deletes all items, sales, orders, customers and suppliers. Users, settings and backups stay. Continue?';

  @override
  String get clearDone => 'All shop data deleted';

  @override
  String get close => 'Close';

  @override
  String get collapse => 'Collapse sidebar';

  @override
  String get collectNow => 'Collect now';

  @override
  String get collectedPct => 'of sales collected';

  @override
  String get collectedToday => 'Collected today';

  @override
  String get colour => 'Colour';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get copied => 'Copied';

  @override
  String get copyCsv => 'Copy CSV';

  @override
  String get copyId => 'Copy ID';

  @override
  String get createAccount => 'Create account';

  @override
  String get credit => 'On account';

  @override
  String get creditCol => 'Paid';

  @override
  String get curSym => 'Currency symbol';

  @override
  String get custOwe => 'Customers owe you';

  @override
  String get customer => 'Customer';

  @override
  String get customers => 'Customers';

  @override
  String get d30 => '30 days';

  @override
  String get d7 => '7 days';

  @override
  String get daily => 'Daily';

  @override
  String get dark => 'Dark';

  @override
  String get darkMode => 'Dark mode';

  @override
  String dashSub(String n) {
    return '$n pickups due today or overdue. Here is your shop at a glance.';
  }

  @override
  String get dashboard => 'Dashboard';

  @override
  String get data => 'Data';

  @override
  String get date => 'Date';

  @override
  String get debit => 'Charge';

  @override
  String get debt => 'Debt';

  @override
  String debtorsN(String n) {
    return '$n customers with balance';
  }

  @override
  String get deleteItem => 'Delete item';

  @override
  String get deleteItemQ => 'Delete this item? Past invoices keep it.';

  @override
  String get deposit => 'Deposit paid now';

  @override
  String get disabled => 'Disabled';

  @override
  String get discount => 'Discount';

  @override
  String get done => 'Done';

  @override
  String get downFrom => 'down from yesterday';

  @override
  String get driveAuto => 'Upload each daily backup to Google Drive';

  @override
  String get driveConnect => 'Connect Google Drive';

  @override
  String get driveConnected => 'Connected to Google Drive';

  @override
  String get driveDisconnect => 'Disconnect';

  @override
  String driveFail(String e) {
    return 'Google Drive: $e';
  }

  @override
  String get driveNotSet =>
      'Google Drive needs an OAuth client ID in this build (see README).';

  @override
  String get driveUploaded => 'Uploaded to Google Drive';

  @override
  String get driveWait => 'Finish signing in in your browser…';

  @override
  String get dueAmt => 'Due';

  @override
  String get dueToday => 'Pickups today';

  @override
  String get edit => 'Edit';

  @override
  String get editItem => 'Edit item';

  @override
  String get editRes => 'Edit reservation';

  @override
  String get editRoles => 'Roles';

  @override
  String get editUser => 'Edit user';

  @override
  String get edition => 'Edition';

  @override
  String get emptyCart => 'Tap an item to weigh it and add it to the sale';

  @override
  String get enterQty => 'Enter a weight or quantity first';

  @override
  String get errorT => 'Something went wrong';

  @override
  String get exact => 'Exact';

  @override
  String exceeds(String r) {
    return 'More than available — $r is reserved for customers';
  }

  @override
  String get expand => 'Expand sidebar';

  @override
  String get fifoHint => 'Applied to the oldest open invoices first.';

  @override
  String get first150 => 'Showing the latest 150';

  @override
  String get footer => 'Receipt footer';

  @override
  String get fromRes => 'From reservation';

  @override
  String get full => 'Full';

  @override
  String get fullyPaid => 'Fully paid — just hand it over';

  @override
  String get g_money => 'Money';

  @override
  String get g_ops => 'Operations';

  @override
  String get g_stock => 'Stock & insights';

  @override
  String get g_sys => 'System';

  @override
  String get ge => 'Good evening';

  @override
  String get gm => 'Good morning';

  @override
  String get half => 'Half';

  @override
  String get handover => 'Hand over';

  @override
  String get handoverTitle => 'Hand over order';

  @override
  String get hoConfirm => 'Hand over & create invoice';

  @override
  String get inDrawer => 'Cash and card received today';

  @override
  String get inLbp => 'In LBP';

  @override
  String get inStock => 'In stock';

  @override
  String get invNo => 'Invoice';

  @override
  String get invTitle => 'INVOICE';

  @override
  String get inventory => 'Inventory';

  @override
  String get invoices => 'Invoices';

  @override
  String invoicesN(String n) {
    return '$n invoices';
  }

  @override
  String get issued => 'Issued';

  @override
  String get item => 'Item';

  @override
  String get itemDeleted => 'Item deleted';

  @override
  String get itemSaved => 'Item saved';

  @override
  String get items => 'Items';

  @override
  String get itemsCount => 'Items';

  @override
  String get kg => 'kg';

  @override
  String get kgSold => 'Kg sold';

  @override
  String get lamb => 'Lamb';

  @override
  String get langTheme => 'Language & look';

  @override
  String get language => 'Language';

  @override
  String get last7 => 'Sales, last 7 days';

  @override
  String get lastAct => 'Last activity';

  @override
  String get lastBackup => 'Last backup';

  @override
  String lateRes(String id, String name) {
    return '$id · $name has not picked up';
  }

  @override
  String get later => 'Pay later';

  @override
  String get lbp => 'LBP';

  @override
  String leaveDebt(String x) {
    return '$x will be added to the customer’s account';
  }

  @override
  String get left => 'left';

  @override
  String licActive(String shop) {
    return 'Licensed to $shop';
  }

  @override
  String get licInvalid => 'This key is not valid.';

  @override
  String get licOtherMachine => 'This key belongs to a different computer.';

  @override
  String get licenseKey => 'License key';

  @override
  String get licenseT => 'License';

  @override
  String get light => 'Light';

  @override
  String get lightMode => 'Light mode';

  @override
  String get loadSample => 'Start with sample data';

  @override
  String get loadSampleHint =>
      'Fills Mizan with realistic items, sales and orders so you can try it. Clear it later in Settings.';

  @override
  String get lowAt => 'Alert when below';

  @override
  String get lowCount => 'Low or out';

  @override
  String lowMsg(String q) {
    return 'Only $q left';
  }

  @override
  String get machineId => 'Machine ID';

  @override
  String get machineIdHint =>
      'Send this ID to your Mizan seller to receive a key.';

  @override
  String get margin => 'Margin';

  @override
  String marginOf(String p) {
    return '$p% margin';
  }

  @override
  String get markReady => 'Mark ready';

  @override
  String get menu => 'Menu';

  @override
  String get money => 'Currency';

  @override
  String get monthly => 'Monthly';

  @override
  String get more => 'More';

  @override
  String get moveBack => 'Move back a step';

  @override
  String get name => 'Name';

  @override
  String get nameAr => 'Name (Arabic)';

  @override
  String get nameEn => 'Name (English)';

  @override
  String get needCust => 'Choose a customer to leave a balance on account';

  @override
  String get needName => 'Enter the customer name';

  @override
  String get needUsername => 'Enter a username';

  @override
  String get never => 'Never';

  @override
  String get newCust => '+ New customer';

  @override
  String get newPassword => 'New password (empty keeps the current one)';

  @override
  String get newPurchase => 'New purchase';

  @override
  String get newRes => 'New reservation';

  @override
  String get newSale => 'New sale';

  @override
  String get newStock => 'New stock';

  @override
  String get newSup => '+ New supplier';

  @override
  String get noBackups => 'No backups found';

  @override
  String noCode(String c) {
    return 'No item with code $c';
  }

  @override
  String get noData => 'No sales in this period';

  @override
  String get noInv => 'No invoices match';

  @override
  String get noItems => 'Nothing found';

  @override
  String get noMatch => 'No matches';

  @override
  String get noPermission => 'You don’t have permission for this';

  @override
  String get noPhone => 'No phone number saved';

  @override
  String noPrinter(String n) {
    return 'Sale saved · $n — no printer found. Add a printer in Windows or choose one in Settings.';
  }

  @override
  String get noRes => 'No reservations here';

  @override
  String get noWaste => 'No waste recorded';

  @override
  String get notes => 'Notes';

  @override
  String get nothingNow => 'Nothing now';

  @override
  String get notify => 'Notify';

  @override
  String get openFolder => 'Open folder';

  @override
  String openInv(String n) {
    return '$n open invoices';
  }

  @override
  String get openNow => 'Open';

  @override
  String get openOrders => 'Open orders';

  @override
  String get openStock => 'Opening stock';

  @override
  String ordersN(String n) {
    return '$n orders';
  }

  @override
  String get other => 'Other';

  @override
  String get outMsg => 'Out of stock';

  @override
  String get overdue => 'Overdue';

  @override
  String oweSup(String name) {
    return 'You owe $name';
  }

  @override
  String get owes => 'owes';

  @override
  String get owner => 'Owner';

  @override
  String get ownerName => 'Your name';

  @override
  String get ownerRoleNote => 'The Owner role always has every permission.';

  @override
  String get pagesG => 'Pages';

  @override
  String get paid => 'Paid';

  @override
  String get paidLbp => 'Paid in LBP';

  @override
  String get paidNow => 'Paid now';

  @override
  String get paidUsd => 'Paid in USD';

  @override
  String get paper => 'Thermal paper width';

  @override
  String get partial => 'Partly paid';

  @override
  String get partySaved => 'Saved';

  @override
  String get password => 'Password';

  @override
  String get payBreak => 'Payments breakdown';

  @override
  String get payBreakSub => 'Last 7 days, by how customers paid';

  @override
  String get payLbp => 'LBP';

  @override
  String get payMix => 'How it was paid';

  @override
  String get payRecorded => 'Payment recorded';

  @override
  String get paySup => 'Pay supplier';

  @override
  String get payUsd => 'USD';

  @override
  String get payment => 'Payment';

  @override
  String get payments => 'Payments';

  @override
  String get pc => 'pc';

  @override
  String get pdf => 'Save PDF';

  @override
  String get pdfNote =>
      'Choose “Save as PDF” in the print dialog. The full app generates PDFs directly.';

  @override
  String get perKg => ' /kg';

  @override
  String get perPc => ' /pc';

  @override
  String get perm_backups => 'Backups & restore';

  @override
  String get perm_credit => 'Sell on account';

  @override
  String get perm_discount => 'Give discounts';

  @override
  String get perm_inventory => 'Edit items & stock';

  @override
  String get perm_invoices => 'View invoices';

  @override
  String get perm_payments => 'Record payments';

  @override
  String get perm_purchases => 'Purchases & suppliers';

  @override
  String get perm_reports => 'See reports & profit';

  @override
  String get perm_reservations => 'Manage reservations';

  @override
  String get perm_sell => 'Sell at the counter';

  @override
  String get perm_settings => 'Change settings';

  @override
  String get perm_users => 'Manage users';

  @override
  String get permissions => 'Permissions';

  @override
  String get phone => 'Phone';

  @override
  String get pickBackup => 'Choose a backup';

  @override
  String get pickDay => 'Pick a day';

  @override
  String get pickSub => 'Due today or overdue';

  @override
  String get pickupDate => 'Pickup date';

  @override
  String get pickupTime => 'Pickup time';

  @override
  String get pin => 'PIN';

  @override
  String get pinBad => 'PIN must be 4 to 6 digits';

  @override
  String get pinOptional => 'PIN, 4–6 digits (optional)';

  @override
  String get plu => 'Scale code (PLU)';

  @override
  String get pos => 'Sell';

  @override
  String get prep => 'Marinated & ready';

  @override
  String get prepSub => 'New and in-progress orders due by tomorrow';

  @override
  String get prepTitle => 'To prepare';

  @override
  String get preview => 'Preview receipt';

  @override
  String get price => 'Price';

  @override
  String get print => 'Print';

  @override
  String printFail(String e) {
    return 'Could not print: $e';
  }

  @override
  String get printNote => 'Sent to the printer';

  @override
  String get profit => 'Gross profit';

  @override
  String get purList => 'Supplier invoices';

  @override
  String get purMonth => 'Purchases this month';

  @override
  String get purSaved => 'Purchase saved — stock updated';

  @override
  String get purchase => 'Purchase';

  @override
  String get purchases => 'Purchases';

  @override
  String get pwMismatch => 'Passwords do not match';

  @override
  String get pwShort => 'Password must be at least 6 characters';

  @override
  String get qa_pay => 'Collect or pay a balance';

  @override
  String get qa_pur => 'Stock in from a supplier';

  @override
  String get qa_res => 'Hold an order for a customer';

  @override
  String get qa_sale => 'Weigh & sell';

  @override
  String get qty => 'Qty';

  @override
  String get quick => 'Quick amounts';

  @override
  String get quickAct => 'Quick actions';

  @override
  String get rate => 'LBP per \$1';

  @override
  String rateLine(String r) {
    return '\$1 = $r LBP';
  }

  @override
  String get rateToday => 'Today’s rate';

  @override
  String get rateUpdated => 'Exchange rate updated';

  @override
  String readyN(String n) {
    return '$n ready to hand over';
  }

  @override
  String get readyPickup => 'Ready for pickup';

  @override
  String get reason => 'Reason';

  @override
  String get receiptS => 'Receipts & printing';

  @override
  String get receive => 'Receive payment';

  @override
  String get receiveStock => 'Received';

  @override
  String get recent => 'Recent invoices';

  @override
  String get recentSub => 'Latest sales from the counter';

  @override
  String get recordPay => 'Record payment';

  @override
  String get remaining => 'Remaining';

  @override
  String get remainingLbp => 'Remaining in LBP';

  @override
  String get remind => 'Send reminder';

  @override
  String get remove => 'Remove';

  @override
  String get reorder => 'Reorder';

  @override
  String get reports => 'Reports';

  @override
  String get resCancelled => 'Reservation cancelled';

  @override
  String get resSaved => 'Reservation saved';

  @override
  String get resShort => 'reserved';

  @override
  String get reservations => 'Reservations';

  @override
  String get reserved => 'Reserved';

  @override
  String get reservedKg => 'Reserved for customers';

  @override
  String get resetDone => 'Sample data reloaded';

  @override
  String get resetQ => 'Replace everything with fresh sample data?';

  @override
  String get resetSample => 'Reload sample data';

  @override
  String get restoreBad =>
      'This file is not a Mizan backup, or the backup password is wrong.';

  @override
  String get restoreDone => 'Backup restored. Sign in again.';

  @override
  String get restoreDrive => 'Restore from Google Drive';

  @override
  String get restoreFile => 'Restore from file';

  @override
  String get restoreQ =>
      'Restoring replaces all data on this computer with the backup. Continue?';

  @override
  String get revenue => 'Revenue';

  @override
  String get role => 'Role';

  @override
  String get roleName => 'Role name';

  @override
  String get roleSaved => 'Role saved';

  @override
  String get rs_other => 'Other';

  @override
  String get rs_spoiled => 'Spoiled';

  @override
  String get rs_trim => 'Trimming / fat';

  @override
  String get rt_active => 'Active';

  @override
  String get rt_all => 'All';

  @override
  String get rt_cancelled => 'Cancelled';

  @override
  String get rt_collected => 'Collected';

  @override
  String get rt_ready => 'Ready';

  @override
  String get rt_today => 'Today';

  @override
  String get s_low => 'Low';

  @override
  String get s_ok => 'OK';

  @override
  String get s_out => 'Out';

  @override
  String get saleDone => 'Sale completed';

  @override
  String saleSaved(String n) {
    return 'Sale saved · $n';
  }

  @override
  String get salesBy => 'Sales by hour';

  @override
  String get salesByDay => 'Sales by day';

  @override
  String get salesStats => 'Sales statistics';

  @override
  String get salesStatsSub => 'Revenue by hour, day and month';

  @override
  String get sample =>
      'Sample data is loaded so you can try Mizan. Clear it in Settings before the shop starts selling.';

  @override
  String get save => 'Save';

  @override
  String get saveCsv => 'Save CSV';

  @override
  String get saved => 'Saved';

  @override
  String get savedLocal => 'Saved on this device';

  @override
  String savedTo(String p) {
    return 'Saved to $p';
  }

  @override
  String get search => 'Search items…';

  @override
  String get search7 => 'Search';

  @override
  String get searchAll => 'Search items, customers, invoices…';

  @override
  String get searchInv => 'Search invoice number or customer…';

  @override
  String get searchP => 'Search…';

  @override
  String get searchRes => 'Search name, phone or number…';

  @override
  String get sellPrice => 'Selling price';

  @override
  String get sendStmt => 'Send on WhatsApp';

  @override
  String get setCount => 'Stock count';

  @override
  String get settings => 'Settings';

  @override
  String get settled => 'Settled';

  @override
  String get setupSub =>
      'Create the owner account. You will use it to sign in.';

  @override
  String get setupTitle => 'Set up your shop';

  @override
  String get shop => 'Shop details';

  @override
  String get shopName => 'Shop name';

  @override
  String get showLbp => 'Show LBP totals';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInSub => 'Welcome back. Sign in to open the till.';

  @override
  String get signOut => 'Sign out';

  @override
  String get st_cancelled => 'Cancelled';

  @override
  String get st_collected => 'Collected';

  @override
  String get st_pending => 'New';

  @override
  String get st_preparing => 'Preparing';

  @override
  String get st_ready => 'Ready';

  @override
  String get startPrep => 'Start preparing';

  @override
  String get statement => 'Statement';

  @override
  String get status => 'Status';

  @override
  String get statusNow => 'Status updated';

  @override
  String get stillOwed => 'Still owed';

  @override
  String get stockLeft => 'Stock left now';

  @override
  String get stockSaved => 'Stock updated';

  @override
  String stockShort(String q) {
    return 'Only $q in stock';
  }

  @override
  String get stockValue => 'Stock value at cost';

  @override
  String get sub_accounts => 'Who owes you, and whom you owe';

  @override
  String get sub_dashboard => 'Your shop at a glance';

  @override
  String get sub_inventory => 'Stock, reserved and free to sell';

  @override
  String get sub_invoices => 'Every sale, paid or open';

  @override
  String get sub_pos => 'Weigh, sell and print in seconds';

  @override
  String get sub_purchases => 'Supplier invoices and stock in';

  @override
  String get sub_reports => 'Sales, profit and stock by day';

  @override
  String get sub_reservations => 'Held orders from request to pickup';

  @override
  String get sub_settings => 'Shop, receipts and messages';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get supplier => 'Supplier';

  @override
  String get suppliers => 'Suppliers';

  @override
  String suppliersN(String n) {
    return '$n suppliers';
  }

  @override
  String get tagline => 'Butcher shop manager';

  @override
  String get taxS => 'Tax';

  @override
  String get templates => 'WhatsApp messages';

  @override
  String get tendered => 'Cash given';

  @override
  String get thanks => 'Thank you!';

  @override
  String get theme => 'Theme';

  @override
  String get thermal => 'Thermal receipt';

  @override
  String get today => 'Today';

  @override
  String get todaySales => 'Sales today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get tooLittle =>
      'Not enough paid — choose Debt to put the rest on a customer’s account';

  @override
  String get topItems => 'Best sellers';

  @override
  String get total => 'Total';

  @override
  String get tplHint => 'Placeholders:';

  @override
  String get tpl_conf => 'Order confirmation';

  @override
  String get tpl_debt => 'Payment reminder';

  @override
  String get tpl_ready => 'Order ready';

  @override
  String get trend7 => '7-day trend';

  @override
  String get unit => 'Sold by';

  @override
  String get unitCost => 'Cost';

  @override
  String get unpaid => 'Unpaid';

  @override
  String get unpaidAmt => 'Unpaid';

  @override
  String get upFrom => 'up from yesterday';

  @override
  String get update => 'Update';

  @override
  String get usePassword => 'Use password';

  @override
  String get usePin => 'Use PIN';

  @override
  String get userSaved => 'User saved';

  @override
  String get username => 'Username';

  @override
  String get usernameTaken => 'This username is already used';

  @override
  String get usersT => 'Users & permissions';

  @override
  String get vat => 'VAT';

  @override
  String get vatEnable => 'Charge VAT';

  @override
  String get vatIncl => 'Prices already include VAT';

  @override
  String vatLine(String p) {
    return 'VAT $p%';
  }

  @override
  String get vatNo => 'VAT number';

  @override
  String vatNoLine(String n) {
    return 'VAT no. $n';
  }

  @override
  String get vatRate => 'VAT rate (%)';

  @override
  String version(String v) {
    return 'Version $v';
  }

  @override
  String get viewAll => 'View all';

  @override
  String get viewDetails => 'View details';

  @override
  String get vsY => 'vs yesterday';

  @override
  String get walkin => 'Walk-in customer';

  @override
  String get wasDue => 'Was due';

  @override
  String get waste => 'Waste';

  @override
  String get wasteRange => 'Waste recorded';

  @override
  String get weekShort => 'This week';

  @override
  String get weekly => 'Weekly';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String get wrongLogin => 'Wrong username or password';

  @override
  String get wrongPin => 'Wrong PIN';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get youOwe => 'You owe suppliers';
}
