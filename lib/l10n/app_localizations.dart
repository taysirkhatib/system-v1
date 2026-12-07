import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of S
/// returned by `S.of(context)`.
///
/// Applications need to include `S.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: S.localizationsDelegates,
///   supportedLocales: S.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the S.supportedLocales
/// property.
abstract class S {
  S(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static S of(BuildContext context) {
    return Localizations.of<S>(context, S)!;
  }

  static const LocalizationsDelegate<S> delegate = _SDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @a4.
  ///
  /// In en, this message translates to:
  /// **'A4 invoice / PDF'**
  String get a4;

  /// No description provided for @accounts.
  ///
  /// In en, this message translates to:
  /// **'Debts & payments'**
  String get accounts;

  /// No description provided for @activate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get activate;

  /// No description provided for @activateSub.
  ///
  /// In en, this message translates to:
  /// **'Enter the license key you received for this computer.'**
  String get activateSub;

  /// No description provided for @activateTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate Mizan'**
  String get activateTitle;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @addCust.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get addCust;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @addLine.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addLine;

  /// No description provided for @addPay.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get addPay;

  /// No description provided for @addRole.
  ///
  /// In en, this message translates to:
  /// **'Add role'**
  String get addRole;

  /// No description provided for @addSup.
  ///
  /// In en, this message translates to:
  /// **'Add supplier'**
  String get addSup;

  /// No description provided for @addToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to cart'**
  String get addToCart;

  /// No description provided for @addUser.
  ///
  /// In en, this message translates to:
  /// **'Add user'**
  String get addUser;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get added;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @adjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust stock'**
  String get adjust;

  /// No description provided for @alerts.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get alerts;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @allGood.
  ///
  /// In en, this message translates to:
  /// **'All clear — nothing needs attention'**
  String get allGood;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @app.
  ///
  /// In en, this message translates to:
  /// **'Mizan'**
  String get app;

  /// No description provided for @attSub.
  ///
  /// In en, this message translates to:
  /// **'Overdue orders, low stock and supplier balances'**
  String get attSub;

  /// No description provided for @auto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get auto;

  /// No description provided for @avail.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get avail;

  /// No description provided for @avgTicket.
  ///
  /// In en, this message translates to:
  /// **'avg sale {x}'**
  String avgTicket(String x);

  /// No description provided for @backspace.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get backspace;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Copy backup (JSON)'**
  String get backup;

  /// No description provided for @backupDone.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupDone;

  /// No description provided for @backupFolder.
  ///
  /// In en, this message translates to:
  /// **'An encrypted copy is saved every day in Documents\\Mizan Backups. The last 30 are kept.'**
  String get backupFolder;

  /// No description provided for @backupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupNow;

  /// No description provided for @backupPw.
  ///
  /// In en, this message translates to:
  /// **'Backup password (optional)'**
  String get backupPw;

  /// No description provided for @backupPwHint.
  ///
  /// In en, this message translates to:
  /// **'Needed to restore on another computer. Empty uses Mizan’s built-in key.'**
  String get backupPwHint;

  /// No description provided for @backupsT.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get backupsT;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @beef.
  ///
  /// In en, this message translates to:
  /// **'Beef'**
  String get beef;

  /// No description provided for @bestOf.
  ///
  /// In en, this message translates to:
  /// **'Best of the period'**
  String get bestOf;

  /// No description provided for @billTo.
  ///
  /// In en, this message translates to:
  /// **'Bill to'**
  String get billTo;

  /// No description provided for @byAmount.
  ///
  /// In en, this message translates to:
  /// **'By amount'**
  String get byAmount;

  /// No description provided for @byKg.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get byKg;

  /// No description provided for @byPc.
  ///
  /// In en, this message translates to:
  /// **'Piece'**
  String get byPc;

  /// No description provided for @byWeight.
  ///
  /// In en, this message translates to:
  /// **'By weight'**
  String get byWeight;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @cancelRes.
  ///
  /// In en, this message translates to:
  /// **'Cancel reservation'**
  String get cancelRes;

  /// No description provided for @card.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get card;

  /// No description provided for @cart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cart;

  /// No description provided for @cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cash;

  /// No description provided for @catSaved.
  ///
  /// In en, this message translates to:
  /// **'Category saved'**
  String get catSaved;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @cc.
  ///
  /// In en, this message translates to:
  /// **'Country code'**
  String get cc;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @change2.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change2;

  /// No description provided for @changeGiven.
  ///
  /// In en, this message translates to:
  /// **'Change given'**
  String get changeGiven;

  /// No description provided for @changeIn.
  ///
  /// In en, this message translates to:
  /// **'Give change in'**
  String get changeIn;

  /// No description provided for @checkout.
  ///
  /// In en, this message translates to:
  /// **'Complete sale'**
  String get checkout;

  /// No description provided for @checkoutPrint.
  ///
  /// In en, this message translates to:
  /// **'Complete & print'**
  String get checkoutPrint;

  /// No description provided for @chicken.
  ///
  /// In en, this message translates to:
  /// **'Chicken'**
  String get chicken;

  /// No description provided for @chooseCust.
  ///
  /// In en, this message translates to:
  /// **'Choose a customer'**
  String get chooseCust;

  /// No description provided for @chooseSup.
  ///
  /// In en, this message translates to:
  /// **'Choose a supplier'**
  String get chooseSup;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all shop data'**
  String get clearAll;

  /// No description provided for @clearAllQ.
  ///
  /// In en, this message translates to:
  /// **'This deletes all items, sales, orders, customers and suppliers. Users, settings and backups stay. Continue?'**
  String get clearAllQ;

  /// No description provided for @clearDone.
  ///
  /// In en, this message translates to:
  /// **'All shop data deleted'**
  String get clearDone;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @collapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get collapse;

  /// No description provided for @collectNow.
  ///
  /// In en, this message translates to:
  /// **'Collect now'**
  String get collectNow;

  /// No description provided for @collectedPct.
  ///
  /// In en, this message translates to:
  /// **'of sales collected'**
  String get collectedPct;

  /// No description provided for @collectedToday.
  ///
  /// In en, this message translates to:
  /// **'Collected today'**
  String get collectedToday;

  /// No description provided for @colour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get colour;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @copyCsv.
  ///
  /// In en, this message translates to:
  /// **'Copy CSV'**
  String get copyCsv;

  /// No description provided for @copyId.
  ///
  /// In en, this message translates to:
  /// **'Copy ID'**
  String get copyId;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @credit.
  ///
  /// In en, this message translates to:
  /// **'On account'**
  String get credit;

  /// No description provided for @creditCol.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get creditCol;

  /// No description provided for @curSym.
  ///
  /// In en, this message translates to:
  /// **'Currency symbol'**
  String get curSym;

  /// No description provided for @custOwe.
  ///
  /// In en, this message translates to:
  /// **'Customers owe you'**
  String get custOwe;

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @customers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customers;

  /// No description provided for @d30.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get d30;

  /// No description provided for @d7.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get d7;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @dashSub.
  ///
  /// In en, this message translates to:
  /// **'{n} pickups due today or overdue. Here is your shop at a glance.'**
  String dashSub(String n);

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @data.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get data;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @debit.
  ///
  /// In en, this message translates to:
  /// **'Charge'**
  String get debit;

  /// No description provided for @debt.
  ///
  /// In en, this message translates to:
  /// **'Debt'**
  String get debt;

  /// No description provided for @debtorsN.
  ///
  /// In en, this message translates to:
  /// **'{n} customers with balance'**
  String debtorsN(String n);

  /// No description provided for @deleteItem.
  ///
  /// In en, this message translates to:
  /// **'Delete item'**
  String get deleteItem;

  /// No description provided for @deleteItemQ.
  ///
  /// In en, this message translates to:
  /// **'Delete this item? Past invoices keep it.'**
  String get deleteItemQ;

  /// No description provided for @deposit.
  ///
  /// In en, this message translates to:
  /// **'Deposit paid now'**
  String get deposit;

  /// No description provided for @disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discount;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @downFrom.
  ///
  /// In en, this message translates to:
  /// **'down from yesterday'**
  String get downFrom;

  /// No description provided for @driveAuto.
  ///
  /// In en, this message translates to:
  /// **'Upload each daily backup to Google Drive'**
  String get driveAuto;

  /// No description provided for @driveConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive'**
  String get driveConnect;

  /// No description provided for @driveConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to Google Drive'**
  String get driveConnected;

  /// No description provided for @driveDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get driveDisconnect;

  /// No description provided for @driveFail.
  ///
  /// In en, this message translates to:
  /// **'Google Drive: {e}'**
  String driveFail(String e);

  /// No description provided for @driveNotSet.
  ///
  /// In en, this message translates to:
  /// **'Google Drive needs an OAuth client ID in this build (see README).'**
  String get driveNotSet;

  /// No description provided for @driveUploaded.
  ///
  /// In en, this message translates to:
  /// **'Uploaded to Google Drive'**
  String get driveUploaded;

  /// No description provided for @driveWait.
  ///
  /// In en, this message translates to:
  /// **'Finish signing in in your browser…'**
  String get driveWait;

  /// No description provided for @dueAmt.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get dueAmt;

  /// No description provided for @dueToday.
  ///
  /// In en, this message translates to:
  /// **'Pickups today'**
  String get dueToday;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @editItem.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get editItem;

  /// No description provided for @editRes.
  ///
  /// In en, this message translates to:
  /// **'Edit reservation'**
  String get editRes;

  /// No description provided for @editRoles.
  ///
  /// In en, this message translates to:
  /// **'Roles'**
  String get editRoles;

  /// No description provided for @editUser.
  ///
  /// In en, this message translates to:
  /// **'Edit user'**
  String get editUser;

  /// No description provided for @edition.
  ///
  /// In en, this message translates to:
  /// **'Edition'**
  String get edition;

  /// No description provided for @emptyCart.
  ///
  /// In en, this message translates to:
  /// **'Tap an item to weigh it and add it to the sale'**
  String get emptyCart;

  /// No description provided for @enterQty.
  ///
  /// In en, this message translates to:
  /// **'Enter a weight or quantity first'**
  String get enterQty;

  /// No description provided for @errorT.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorT;

  /// No description provided for @exact.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get exact;

  /// No description provided for @exceeds.
  ///
  /// In en, this message translates to:
  /// **'More than available — {r} is reserved for customers'**
  String exceeds(String r);

  /// No description provided for @expand.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get expand;

  /// No description provided for @fifoHint.
  ///
  /// In en, this message translates to:
  /// **'Applied to the oldest open invoices first.'**
  String get fifoHint;

  /// No description provided for @first150.
  ///
  /// In en, this message translates to:
  /// **'Showing the latest 150'**
  String get first150;

  /// No description provided for @footer.
  ///
  /// In en, this message translates to:
  /// **'Receipt footer'**
  String get footer;

  /// No description provided for @fromRes.
  ///
  /// In en, this message translates to:
  /// **'From reservation'**
  String get fromRes;

  /// No description provided for @full.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get full;

  /// No description provided for @fullyPaid.
  ///
  /// In en, this message translates to:
  /// **'Fully paid — just hand it over'**
  String get fullyPaid;

  /// No description provided for @g_money.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get g_money;

  /// No description provided for @g_ops.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get g_ops;

  /// No description provided for @g_stock.
  ///
  /// In en, this message translates to:
  /// **'Stock & insights'**
  String get g_stock;

  /// No description provided for @g_sys.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get g_sys;

  /// No description provided for @ge.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get ge;

  /// No description provided for @gm.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get gm;

  /// No description provided for @half.
  ///
  /// In en, this message translates to:
  /// **'Half'**
  String get half;

  /// No description provided for @handover.
  ///
  /// In en, this message translates to:
  /// **'Hand over'**
  String get handover;

  /// No description provided for @handoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Hand over order'**
  String get handoverTitle;

  /// No description provided for @hoConfirm.
  ///
  /// In en, this message translates to:
  /// **'Hand over & create invoice'**
  String get hoConfirm;

  /// No description provided for @inDrawer.
  ///
  /// In en, this message translates to:
  /// **'Cash and card received today'**
  String get inDrawer;

  /// No description provided for @inLbp.
  ///
  /// In en, this message translates to:
  /// **'In LBP'**
  String get inLbp;

  /// No description provided for @inStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get inStock;

  /// No description provided for @invNo.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get invNo;

  /// No description provided for @invTitle.
  ///
  /// In en, this message translates to:
  /// **'INVOICE'**
  String get invTitle;

  /// No description provided for @inventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get inventory;

  /// No description provided for @invoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get invoices;

  /// No description provided for @invoicesN.
  ///
  /// In en, this message translates to:
  /// **'{n} invoices'**
  String invoicesN(String n);

  /// No description provided for @issued.
  ///
  /// In en, this message translates to:
  /// **'Issued'**
  String get issued;

  /// No description provided for @item.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get item;

  /// No description provided for @itemDeleted.
  ///
  /// In en, this message translates to:
  /// **'Item deleted'**
  String get itemDeleted;

  /// No description provided for @itemSaved.
  ///
  /// In en, this message translates to:
  /// **'Item saved'**
  String get itemSaved;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get itemsCount;

  /// No description provided for @kg.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get kg;

  /// No description provided for @kgSold.
  ///
  /// In en, this message translates to:
  /// **'Kg sold'**
  String get kgSold;

  /// No description provided for @lamb.
  ///
  /// In en, this message translates to:
  /// **'Lamb'**
  String get lamb;

  /// No description provided for @langTheme.
  ///
  /// In en, this message translates to:
  /// **'Language & look'**
  String get langTheme;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @last7.
  ///
  /// In en, this message translates to:
  /// **'Sales, last 7 days'**
  String get last7;

  /// No description provided for @lastAct.
  ///
  /// In en, this message translates to:
  /// **'Last activity'**
  String get lastAct;

  /// No description provided for @lastBackup.
  ///
  /// In en, this message translates to:
  /// **'Last backup'**
  String get lastBackup;

  /// No description provided for @lateRes.
  ///
  /// In en, this message translates to:
  /// **'{id} · {name} has not picked up'**
  String lateRes(String id, String name);

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Pay later'**
  String get later;

  /// No description provided for @lbp.
  ///
  /// In en, this message translates to:
  /// **'LBP'**
  String get lbp;

  /// No description provided for @leaveDebt.
  ///
  /// In en, this message translates to:
  /// **'{x} will be added to the customer’s account'**
  String leaveDebt(String x);

  /// No description provided for @left.
  ///
  /// In en, this message translates to:
  /// **'left'**
  String get left;

  /// No description provided for @licActive.
  ///
  /// In en, this message translates to:
  /// **'Licensed to {shop}'**
  String licActive(String shop);

  /// No description provided for @licInvalid.
  ///
  /// In en, this message translates to:
  /// **'This key is not valid.'**
  String get licInvalid;

  /// No description provided for @licOtherMachine.
  ///
  /// In en, this message translates to:
  /// **'This key belongs to a different computer.'**
  String get licOtherMachine;

  /// No description provided for @licenseKey.
  ///
  /// In en, this message translates to:
  /// **'License key'**
  String get licenseKey;

  /// No description provided for @licenseT.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get licenseT;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @lightMode.
  ///
  /// In en, this message translates to:
  /// **'Light mode'**
  String get lightMode;

  /// No description provided for @loadSample.
  ///
  /// In en, this message translates to:
  /// **'Start with sample data'**
  String get loadSample;

  /// No description provided for @loadSampleHint.
  ///
  /// In en, this message translates to:
  /// **'Fills Mizan with realistic items, sales and orders so you can try it. Clear it later in Settings.'**
  String get loadSampleHint;

  /// No description provided for @lowAt.
  ///
  /// In en, this message translates to:
  /// **'Alert when below'**
  String get lowAt;

  /// No description provided for @lowCount.
  ///
  /// In en, this message translates to:
  /// **'Low or out'**
  String get lowCount;

  /// No description provided for @lowMsg.
  ///
  /// In en, this message translates to:
  /// **'Only {q} left'**
  String lowMsg(String q);

  /// No description provided for @machineId.
  ///
  /// In en, this message translates to:
  /// **'Machine ID'**
  String get machineId;

  /// No description provided for @machineIdHint.
  ///
  /// In en, this message translates to:
  /// **'Send this ID to your Mizan seller to receive a key.'**
  String get machineIdHint;

  /// No description provided for @margin.
  ///
  /// In en, this message translates to:
  /// **'Margin'**
  String get margin;

  /// No description provided for @marginOf.
  ///
  /// In en, this message translates to:
  /// **'{p}% margin'**
  String marginOf(String p);

  /// No description provided for @markReady.
  ///
  /// In en, this message translates to:
  /// **'Mark ready'**
  String get markReady;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @money.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get money;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @moveBack.
  ///
  /// In en, this message translates to:
  /// **'Move back a step'**
  String get moveBack;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @nameAr.
  ///
  /// In en, this message translates to:
  /// **'Name (Arabic)'**
  String get nameAr;

  /// No description provided for @nameEn.
  ///
  /// In en, this message translates to:
  /// **'Name (English)'**
  String get nameEn;

  /// No description provided for @needCust.
  ///
  /// In en, this message translates to:
  /// **'Choose a customer to leave a balance on account'**
  String get needCust;

  /// No description provided for @needName.
  ///
  /// In en, this message translates to:
  /// **'Enter the customer name'**
  String get needName;

  /// No description provided for @needUsername.
  ///
  /// In en, this message translates to:
  /// **'Enter a username'**
  String get needUsername;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @newCust.
  ///
  /// In en, this message translates to:
  /// **'+ New customer'**
  String get newCust;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password (empty keeps the current one)'**
  String get newPassword;

  /// No description provided for @newPurchase.
  ///
  /// In en, this message translates to:
  /// **'New purchase'**
  String get newPurchase;

  /// No description provided for @newRes.
  ///
  /// In en, this message translates to:
  /// **'New reservation'**
  String get newRes;

  /// No description provided for @newSale.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get newSale;

  /// No description provided for @newStock.
  ///
  /// In en, this message translates to:
  /// **'New stock'**
  String get newStock;

  /// No description provided for @newSup.
  ///
  /// In en, this message translates to:
  /// **'+ New supplier'**
  String get newSup;

  /// No description provided for @noBackups.
  ///
  /// In en, this message translates to:
  /// **'No backups found'**
  String get noBackups;

  /// No description provided for @noCode.
  ///
  /// In en, this message translates to:
  /// **'No item with code {c}'**
  String noCode(String c);

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No sales in this period'**
  String get noData;

  /// No description provided for @noInv.
  ///
  /// In en, this message translates to:
  /// **'No invoices match'**
  String get noInv;

  /// No description provided for @noItems.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get noItems;

  /// No description provided for @noMatch.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get noMatch;

  /// No description provided for @noPermission.
  ///
  /// In en, this message translates to:
  /// **'You don’t have permission for this'**
  String get noPermission;

  /// No description provided for @noPhone.
  ///
  /// In en, this message translates to:
  /// **'No phone number saved'**
  String get noPhone;

  /// No description provided for @noPrinter.
  ///
  /// In en, this message translates to:
  /// **'Sale saved · {n} — no printer found. Add a printer in Windows or choose one in Settings.'**
  String noPrinter(String n);

  /// No description provided for @noRes.
  ///
  /// In en, this message translates to:
  /// **'No reservations here'**
  String get noRes;

  /// No description provided for @noWaste.
  ///
  /// In en, this message translates to:
  /// **'No waste recorded'**
  String get noWaste;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @nothingNow.
  ///
  /// In en, this message translates to:
  /// **'Nothing now'**
  String get nothingNow;

  /// No description provided for @notify.
  ///
  /// In en, this message translates to:
  /// **'Notify'**
  String get notify;

  /// No description provided for @openFolder.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get openFolder;

  /// No description provided for @openInv.
  ///
  /// In en, this message translates to:
  /// **'{n} open invoices'**
  String openInv(String n);

  /// No description provided for @openNow.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openNow;

  /// No description provided for @openOrders.
  ///
  /// In en, this message translates to:
  /// **'Open orders'**
  String get openOrders;

  /// No description provided for @openStock.
  ///
  /// In en, this message translates to:
  /// **'Opening stock'**
  String get openStock;

  /// No description provided for @ordersN.
  ///
  /// In en, this message translates to:
  /// **'{n} orders'**
  String ordersN(String n);

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @outMsg.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outMsg;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @oweSup.
  ///
  /// In en, this message translates to:
  /// **'You owe {name}'**
  String oweSup(String name);

  /// No description provided for @owes.
  ///
  /// In en, this message translates to:
  /// **'owes'**
  String get owes;

  /// No description provided for @owner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get owner;

  /// No description provided for @ownerName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get ownerName;

  /// No description provided for @ownerRoleNote.
  ///
  /// In en, this message translates to:
  /// **'The Owner role always has every permission.'**
  String get ownerRoleNote;

  /// No description provided for @pagesG.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get pagesG;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @paidLbp.
  ///
  /// In en, this message translates to:
  /// **'Paid in LBP'**
  String get paidLbp;

  /// No description provided for @paidNow.
  ///
  /// In en, this message translates to:
  /// **'Paid now'**
  String get paidNow;

  /// No description provided for @paidUsd.
  ///
  /// In en, this message translates to:
  /// **'Paid in USD'**
  String get paidUsd;

  /// No description provided for @paper.
  ///
  /// In en, this message translates to:
  /// **'Thermal paper width'**
  String get paper;

  /// No description provided for @partial.
  ///
  /// In en, this message translates to:
  /// **'Partly paid'**
  String get partial;

  /// No description provided for @partySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get partySaved;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @payBreak.
  ///
  /// In en, this message translates to:
  /// **'Payments breakdown'**
  String get payBreak;

  /// No description provided for @payBreakSub.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days, by how customers paid'**
  String get payBreakSub;

  /// No description provided for @payLbp.
  ///
  /// In en, this message translates to:
  /// **'LBP'**
  String get payLbp;

  /// No description provided for @payMix.
  ///
  /// In en, this message translates to:
  /// **'How it was paid'**
  String get payMix;

  /// No description provided for @payRecorded.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded'**
  String get payRecorded;

  /// No description provided for @paySup.
  ///
  /// In en, this message translates to:
  /// **'Pay supplier'**
  String get paySup;

  /// No description provided for @payUsd.
  ///
  /// In en, this message translates to:
  /// **'USD'**
  String get payUsd;

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// No description provided for @payments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get payments;

  /// No description provided for @pc.
  ///
  /// In en, this message translates to:
  /// **'pc'**
  String get pc;

  /// No description provided for @pdf.
  ///
  /// In en, this message translates to:
  /// **'Save PDF'**
  String get pdf;

  /// No description provided for @pdfNote.
  ///
  /// In en, this message translates to:
  /// **'Choose “Save as PDF” in the print dialog. The full app generates PDFs directly.'**
  String get pdfNote;

  /// No description provided for @perKg.
  ///
  /// In en, this message translates to:
  /// **' /kg'**
  String get perKg;

  /// No description provided for @perPc.
  ///
  /// In en, this message translates to:
  /// **' /pc'**
  String get perPc;

  /// No description provided for @perm_backups.
  ///
  /// In en, this message translates to:
  /// **'Backups & restore'**
  String get perm_backups;

  /// No description provided for @perm_credit.
  ///
  /// In en, this message translates to:
  /// **'Sell on account'**
  String get perm_credit;

  /// No description provided for @perm_discount.
  ///
  /// In en, this message translates to:
  /// **'Give discounts'**
  String get perm_discount;

  /// No description provided for @perm_inventory.
  ///
  /// In en, this message translates to:
  /// **'Edit items & stock'**
  String get perm_inventory;

  /// No description provided for @perm_invoices.
  ///
  /// In en, this message translates to:
  /// **'View invoices'**
  String get perm_invoices;

  /// No description provided for @perm_payments.
  ///
  /// In en, this message translates to:
  /// **'Record payments'**
  String get perm_payments;

  /// No description provided for @perm_purchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases & suppliers'**
  String get perm_purchases;

  /// No description provided for @perm_reports.
  ///
  /// In en, this message translates to:
  /// **'See reports & profit'**
  String get perm_reports;

  /// No description provided for @perm_reservations.
  ///
  /// In en, this message translates to:
  /// **'Manage reservations'**
  String get perm_reservations;

  /// No description provided for @perm_sell.
  ///
  /// In en, this message translates to:
  /// **'Sell at the counter'**
  String get perm_sell;

  /// No description provided for @perm_settings.
  ///
  /// In en, this message translates to:
  /// **'Change settings'**
  String get perm_settings;

  /// No description provided for @perm_users.
  ///
  /// In en, this message translates to:
  /// **'Manage users'**
  String get perm_users;

  /// No description provided for @permissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissions;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @pickBackup.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup'**
  String get pickBackup;

  /// No description provided for @pickDay.
  ///
  /// In en, this message translates to:
  /// **'Pick a day'**
  String get pickDay;

  /// No description provided for @pickSub.
  ///
  /// In en, this message translates to:
  /// **'Due today or overdue'**
  String get pickSub;

  /// No description provided for @pickupDate.
  ///
  /// In en, this message translates to:
  /// **'Pickup date'**
  String get pickupDate;

  /// No description provided for @pickupTime.
  ///
  /// In en, this message translates to:
  /// **'Pickup time'**
  String get pickupTime;

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get pin;

  /// No description provided for @pinBad.
  ///
  /// In en, this message translates to:
  /// **'PIN must be 4 to 6 digits'**
  String get pinBad;

  /// No description provided for @pinOptional.
  ///
  /// In en, this message translates to:
  /// **'PIN, 4–6 digits (optional)'**
  String get pinOptional;

  /// No description provided for @plu.
  ///
  /// In en, this message translates to:
  /// **'Scale code (PLU)'**
  String get plu;

  /// No description provided for @pos.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get pos;

  /// No description provided for @prep.
  ///
  /// In en, this message translates to:
  /// **'Marinated & ready'**
  String get prep;

  /// No description provided for @prepSub.
  ///
  /// In en, this message translates to:
  /// **'New and in-progress orders due by tomorrow'**
  String get prepSub;

  /// No description provided for @prepTitle.
  ///
  /// In en, this message translates to:
  /// **'To prepare'**
  String get prepTitle;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview receipt'**
  String get preview;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @print.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get print;

  /// No description provided for @printFail.
  ///
  /// In en, this message translates to:
  /// **'Could not print: {e}'**
  String printFail(String e);

  /// No description provided for @printNote.
  ///
  /// In en, this message translates to:
  /// **'Sent to the printer'**
  String get printNote;

  /// No description provided for @profit.
  ///
  /// In en, this message translates to:
  /// **'Gross profit'**
  String get profit;

  /// No description provided for @purList.
  ///
  /// In en, this message translates to:
  /// **'Supplier invoices'**
  String get purList;

  /// No description provided for @purMonth.
  ///
  /// In en, this message translates to:
  /// **'Purchases this month'**
  String get purMonth;

  /// No description provided for @purSaved.
  ///
  /// In en, this message translates to:
  /// **'Purchase saved — stock updated'**
  String get purSaved;

  /// No description provided for @purchase.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get purchase;

  /// No description provided for @purchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get purchases;

  /// No description provided for @pwMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get pwMismatch;

  /// No description provided for @pwShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get pwShort;

  /// No description provided for @qa_pay.
  ///
  /// In en, this message translates to:
  /// **'Collect or pay a balance'**
  String get qa_pay;

  /// No description provided for @qa_pur.
  ///
  /// In en, this message translates to:
  /// **'Stock in from a supplier'**
  String get qa_pur;

  /// No description provided for @qa_res.
  ///
  /// In en, this message translates to:
  /// **'Hold an order for a customer'**
  String get qa_res;

  /// No description provided for @qa_sale.
  ///
  /// In en, this message translates to:
  /// **'Weigh & sell'**
  String get qa_sale;

  /// No description provided for @qty.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get qty;

  /// No description provided for @quick.
  ///
  /// In en, this message translates to:
  /// **'Quick amounts'**
  String get quick;

  /// No description provided for @quickAct.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get quickAct;

  /// No description provided for @rate.
  ///
  /// In en, this message translates to:
  /// **'LBP per \$1'**
  String get rate;

  /// No description provided for @rateLine.
  ///
  /// In en, this message translates to:
  /// **'\$1 = {r} LBP'**
  String rateLine(String r);

  /// No description provided for @rateToday.
  ///
  /// In en, this message translates to:
  /// **'Today’s rate'**
  String get rateToday;

  /// No description provided for @rateUpdated.
  ///
  /// In en, this message translates to:
  /// **'Exchange rate updated'**
  String get rateUpdated;

  /// No description provided for @readyN.
  ///
  /// In en, this message translates to:
  /// **'{n} ready to hand over'**
  String readyN(String n);

  /// No description provided for @readyPickup.
  ///
  /// In en, this message translates to:
  /// **'Ready for pickup'**
  String get readyPickup;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @receiptS.
  ///
  /// In en, this message translates to:
  /// **'Receipts & printing'**
  String get receiptS;

  /// No description provided for @receive.
  ///
  /// In en, this message translates to:
  /// **'Receive payment'**
  String get receive;

  /// No description provided for @receiveStock.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get receiveStock;

  /// No description provided for @recent.
  ///
  /// In en, this message translates to:
  /// **'Recent invoices'**
  String get recent;

  /// No description provided for @recentSub.
  ///
  /// In en, this message translates to:
  /// **'Latest sales from the counter'**
  String get recentSub;

  /// No description provided for @recordPay.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get recordPay;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @remainingLbp.
  ///
  /// In en, this message translates to:
  /// **'Remaining in LBP'**
  String get remainingLbp;

  /// No description provided for @remind.
  ///
  /// In en, this message translates to:
  /// **'Send reminder'**
  String get remind;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @reorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get reorder;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @resCancelled.
  ///
  /// In en, this message translates to:
  /// **'Reservation cancelled'**
  String get resCancelled;

  /// No description provided for @resSaved.
  ///
  /// In en, this message translates to:
  /// **'Reservation saved'**
  String get resSaved;

  /// No description provided for @resShort.
  ///
  /// In en, this message translates to:
  /// **'reserved'**
  String get resShort;

  /// No description provided for @reservations.
  ///
  /// In en, this message translates to:
  /// **'Reservations'**
  String get reservations;

  /// No description provided for @reserved.
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get reserved;

  /// No description provided for @reservedKg.
  ///
  /// In en, this message translates to:
  /// **'Reserved for customers'**
  String get reservedKg;

  /// No description provided for @resetDone.
  ///
  /// In en, this message translates to:
  /// **'Sample data reloaded'**
  String get resetDone;

  /// No description provided for @resetQ.
  ///
  /// In en, this message translates to:
  /// **'Replace everything with fresh sample data?'**
  String get resetQ;

  /// No description provided for @resetSample.
  ///
  /// In en, this message translates to:
  /// **'Reload sample data'**
  String get resetSample;

  /// No description provided for @restoreBad.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Mizan backup, or the backup password is wrong.'**
  String get restoreBad;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Backup restored. Sign in again.'**
  String get restoreDone;

  /// No description provided for @restoreDrive.
  ///
  /// In en, this message translates to:
  /// **'Restore from Google Drive'**
  String get restoreDrive;

  /// No description provided for @restoreFile.
  ///
  /// In en, this message translates to:
  /// **'Restore from file'**
  String get restoreFile;

  /// No description provided for @restoreQ.
  ///
  /// In en, this message translates to:
  /// **'Restoring replaces all data on this computer with the backup. Continue?'**
  String get restoreQ;

  /// No description provided for @revenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get revenue;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @roleName.
  ///
  /// In en, this message translates to:
  /// **'Role name'**
  String get roleName;

  /// No description provided for @roleSaved.
  ///
  /// In en, this message translates to:
  /// **'Role saved'**
  String get roleSaved;

  /// No description provided for @rs_other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get rs_other;

  /// No description provided for @rs_spoiled.
  ///
  /// In en, this message translates to:
  /// **'Spoiled'**
  String get rs_spoiled;

  /// No description provided for @rs_trim.
  ///
  /// In en, this message translates to:
  /// **'Trimming / fat'**
  String get rs_trim;

  /// No description provided for @rt_active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get rt_active;

  /// No description provided for @rt_all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get rt_all;

  /// No description provided for @rt_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get rt_cancelled;

  /// No description provided for @rt_collected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get rt_collected;

  /// No description provided for @rt_ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get rt_ready;

  /// No description provided for @rt_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get rt_today;

  /// No description provided for @s_low.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get s_low;

  /// No description provided for @s_ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get s_ok;

  /// No description provided for @s_out.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get s_out;

  /// No description provided for @saleDone.
  ///
  /// In en, this message translates to:
  /// **'Sale completed'**
  String get saleDone;

  /// No description provided for @saleSaved.
  ///
  /// In en, this message translates to:
  /// **'Sale saved · {n}'**
  String saleSaved(String n);

  /// No description provided for @salesBy.
  ///
  /// In en, this message translates to:
  /// **'Sales by hour'**
  String get salesBy;

  /// No description provided for @salesByDay.
  ///
  /// In en, this message translates to:
  /// **'Sales by day'**
  String get salesByDay;

  /// No description provided for @salesStats.
  ///
  /// In en, this message translates to:
  /// **'Sales statistics'**
  String get salesStats;

  /// No description provided for @salesStatsSub.
  ///
  /// In en, this message translates to:
  /// **'Revenue by hour, day and month'**
  String get salesStatsSub;

  /// No description provided for @sample.
  ///
  /// In en, this message translates to:
  /// **'Sample data is loaded so you can try Mizan. Clear it in Settings before the shop starts selling.'**
  String get sample;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saveCsv.
  ///
  /// In en, this message translates to:
  /// **'Save CSV'**
  String get saveCsv;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @savedLocal.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device'**
  String get savedLocal;

  /// No description provided for @savedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {p}'**
  String savedTo(String p);

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search items…'**
  String get search;

  /// No description provided for @search7.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search7;

  /// No description provided for @searchAll.
  ///
  /// In en, this message translates to:
  /// **'Search items, customers, invoices…'**
  String get searchAll;

  /// No description provided for @searchInv.
  ///
  /// In en, this message translates to:
  /// **'Search invoice number or customer…'**
  String get searchInv;

  /// No description provided for @searchP.
  ///
  /// In en, this message translates to:
  /// **'Search…'**
  String get searchP;

  /// No description provided for @searchRes.
  ///
  /// In en, this message translates to:
  /// **'Search name, phone or number…'**
  String get searchRes;

  /// No description provided for @sellPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get sellPrice;

  /// No description provided for @sendStmt.
  ///
  /// In en, this message translates to:
  /// **'Send on WhatsApp'**
  String get sendStmt;

  /// No description provided for @setCount.
  ///
  /// In en, this message translates to:
  /// **'Stock count'**
  String get setCount;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get settled;

  /// No description provided for @setupSub.
  ///
  /// In en, this message translates to:
  /// **'Create the owner account. You will use it to sign in.'**
  String get setupSub;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your shop'**
  String get setupTitle;

  /// No description provided for @shop.
  ///
  /// In en, this message translates to:
  /// **'Shop details'**
  String get shop;

  /// No description provided for @shopName.
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get shopName;

  /// No description provided for @showLbp.
  ///
  /// In en, this message translates to:
  /// **'Show LBP totals'**
  String get showLbp;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signInSub.
  ///
  /// In en, this message translates to:
  /// **'Welcome back. Sign in to open the till.'**
  String get signInSub;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @st_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get st_cancelled;

  /// No description provided for @st_collected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get st_collected;

  /// No description provided for @st_pending.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get st_pending;

  /// No description provided for @st_preparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get st_preparing;

  /// No description provided for @st_ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get st_ready;

  /// No description provided for @startPrep.
  ///
  /// In en, this message translates to:
  /// **'Start preparing'**
  String get startPrep;

  /// No description provided for @statement.
  ///
  /// In en, this message translates to:
  /// **'Statement'**
  String get statement;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @statusNow.
  ///
  /// In en, this message translates to:
  /// **'Status updated'**
  String get statusNow;

  /// No description provided for @stillOwed.
  ///
  /// In en, this message translates to:
  /// **'Still owed'**
  String get stillOwed;

  /// No description provided for @stockLeft.
  ///
  /// In en, this message translates to:
  /// **'Stock left now'**
  String get stockLeft;

  /// No description provided for @stockSaved.
  ///
  /// In en, this message translates to:
  /// **'Stock updated'**
  String get stockSaved;

  /// No description provided for @stockShort.
  ///
  /// In en, this message translates to:
  /// **'Only {q} in stock'**
  String stockShort(String q);

  /// No description provided for @stockValue.
  ///
  /// In en, this message translates to:
  /// **'Stock value at cost'**
  String get stockValue;

  /// No description provided for @sub_accounts.
  ///
  /// In en, this message translates to:
  /// **'Who owes you, and whom you owe'**
  String get sub_accounts;

  /// No description provided for @sub_dashboard.
  ///
  /// In en, this message translates to:
  /// **'Your shop at a glance'**
  String get sub_dashboard;

  /// No description provided for @sub_inventory.
  ///
  /// In en, this message translates to:
  /// **'Stock, reserved and free to sell'**
  String get sub_inventory;

  /// No description provided for @sub_invoices.
  ///
  /// In en, this message translates to:
  /// **'Every sale, paid or open'**
  String get sub_invoices;

  /// No description provided for @sub_pos.
  ///
  /// In en, this message translates to:
  /// **'Weigh, sell and print in seconds'**
  String get sub_pos;

  /// No description provided for @sub_purchases.
  ///
  /// In en, this message translates to:
  /// **'Supplier invoices and stock in'**
  String get sub_purchases;

  /// No description provided for @sub_reports.
  ///
  /// In en, this message translates to:
  /// **'Sales, profit and stock by day'**
  String get sub_reports;

  /// No description provided for @sub_reservations.
  ///
  /// In en, this message translates to:
  /// **'Held orders from request to pickup'**
  String get sub_reservations;

  /// No description provided for @sub_settings.
  ///
  /// In en, this message translates to:
  /// **'Shop, receipts and messages'**
  String get sub_settings;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @supplier.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplier;

  /// No description provided for @suppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get suppliers;

  /// No description provided for @suppliersN.
  ///
  /// In en, this message translates to:
  /// **'{n} suppliers'**
  String suppliersN(String n);

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Butcher shop manager'**
  String get tagline;

  /// No description provided for @taxS.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get taxS;

  /// No description provided for @templates.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp messages'**
  String get templates;

  /// No description provided for @tendered.
  ///
  /// In en, this message translates to:
  /// **'Cash given'**
  String get tendered;

  /// No description provided for @thanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you!'**
  String get thanks;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @thermal.
  ///
  /// In en, this message translates to:
  /// **'Thermal receipt'**
  String get thermal;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @todaySales.
  ///
  /// In en, this message translates to:
  /// **'Sales today'**
  String get todaySales;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @tooLittle.
  ///
  /// In en, this message translates to:
  /// **'Not enough paid — choose Debt to put the rest on a customer’s account'**
  String get tooLittle;

  /// No description provided for @topItems.
  ///
  /// In en, this message translates to:
  /// **'Best sellers'**
  String get topItems;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @tplHint.
  ///
  /// In en, this message translates to:
  /// **'Placeholders:'**
  String get tplHint;

  /// No description provided for @tpl_conf.
  ///
  /// In en, this message translates to:
  /// **'Order confirmation'**
  String get tpl_conf;

  /// No description provided for @tpl_debt.
  ///
  /// In en, this message translates to:
  /// **'Payment reminder'**
  String get tpl_debt;

  /// No description provided for @tpl_ready.
  ///
  /// In en, this message translates to:
  /// **'Order ready'**
  String get tpl_ready;

  /// No description provided for @trend7.
  ///
  /// In en, this message translates to:
  /// **'7-day trend'**
  String get trend7;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Sold by'**
  String get unit;

  /// No description provided for @unitCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get unitCost;

  /// No description provided for @unpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get unpaid;

  /// No description provided for @unpaidAmt.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get unpaidAmt;

  /// No description provided for @upFrom.
  ///
  /// In en, this message translates to:
  /// **'up from yesterday'**
  String get upFrom;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @usePassword.
  ///
  /// In en, this message translates to:
  /// **'Use password'**
  String get usePassword;

  /// No description provided for @usePin.
  ///
  /// In en, this message translates to:
  /// **'Use PIN'**
  String get usePin;

  /// No description provided for @userSaved.
  ///
  /// In en, this message translates to:
  /// **'User saved'**
  String get userSaved;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @usernameTaken.
  ///
  /// In en, this message translates to:
  /// **'This username is already used'**
  String get usernameTaken;

  /// No description provided for @usersT.
  ///
  /// In en, this message translates to:
  /// **'Users & permissions'**
  String get usersT;

  /// No description provided for @vat.
  ///
  /// In en, this message translates to:
  /// **'VAT'**
  String get vat;

  /// No description provided for @vatEnable.
  ///
  /// In en, this message translates to:
  /// **'Charge VAT'**
  String get vatEnable;

  /// No description provided for @vatIncl.
  ///
  /// In en, this message translates to:
  /// **'Prices already include VAT'**
  String get vatIncl;

  /// No description provided for @vatLine.
  ///
  /// In en, this message translates to:
  /// **'VAT {p}%'**
  String vatLine(String p);

  /// No description provided for @vatNo.
  ///
  /// In en, this message translates to:
  /// **'VAT number'**
  String get vatNo;

  /// No description provided for @vatNoLine.
  ///
  /// In en, this message translates to:
  /// **'VAT no. {n}'**
  String vatNoLine(String n);

  /// No description provided for @vatRate.
  ///
  /// In en, this message translates to:
  /// **'VAT rate (%)'**
  String get vatRate;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {v}'**
  String version(String v);

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get viewDetails;

  /// No description provided for @vsY.
  ///
  /// In en, this message translates to:
  /// **'vs yesterday'**
  String get vsY;

  /// No description provided for @walkin.
  ///
  /// In en, this message translates to:
  /// **'Walk-in customer'**
  String get walkin;

  /// No description provided for @wasDue.
  ///
  /// In en, this message translates to:
  /// **'Was due'**
  String get wasDue;

  /// No description provided for @waste.
  ///
  /// In en, this message translates to:
  /// **'Waste'**
  String get waste;

  /// No description provided for @wasteRange.
  ///
  /// In en, this message translates to:
  /// **'Waste recorded'**
  String get wasteRange;

  /// No description provided for @weekShort.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get weekShort;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @whatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get whatsapp;

  /// No description provided for @wrongLogin.
  ///
  /// In en, this message translates to:
  /// **'Wrong username or password'**
  String get wrongLogin;

  /// No description provided for @wrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN'**
  String get wrongPin;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @youOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe suppliers'**
  String get youOwe;
}

class _SDelegate extends LocalizationsDelegate<S> {
  const _SDelegate();

  @override
  Future<S> load(Locale locale) {
    return SynchronousFuture<S>(lookupS(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_SDelegate old) => false;
}

S lookupS(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return SAr();
    case 'en':
      return SEn();
  }

  throw FlutterError(
    'S.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
