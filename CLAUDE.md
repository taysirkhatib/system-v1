# AtreaOS — Butcher Shop POS (Flutter)

Project brief for Claude Code. Read this first, then open `design/atreaos-design-preview7.html` in a browser: it is the approved, working UI prototype. Match its look, layout, features and behaviour.

## What AtreaOS is
A point-of-sale and shop-management app for chicken and meat butcher shops (and similar shops). It will be **sold to many shops**. Each shop runs it on its own computer, fully offline.

Core problems it solves:
- **Selling by weight:** a keypad works like a scale display. The cashier types the weight or the money amount, and the app works out the other.
- **Every sale makes an invoice:** printable as an A4 PDF now, on a thermal printer later, and shareable on WhatsApp.
- **Reservations:** e.g. "hold 5 kg of chicken breast for Rana". The order moves through New → Preparing → Ready → Collected (or Cancelled), with deposit and partial payment tracking. Handing an order over creates the invoice and takes the meat out of stock. Reserved quantity is held back from what's available to sell.
- **Debts:** customers owe the shop, and the shop owes suppliers. Payments clear the oldest open invoices first. Each customer and supplier has a statement, and debt reminders go out on WhatsApp.
- **Purchases:** supplier invoices add to stock.
- **Inventory:** stock, reserved, available, low-stock alerts, waste (spoiled or trimmed), and stock counts.
- **Reports:** today, yesterday, 7 days, 30 days or any chosen day. Revenue, gross profit, kg sold, best sellers, how customers paid, stock left, waste, CSV export.
- **Dashboard:** summary cards with trends, sales chart (daily/weekly/monthly), today's pickups, payments gauge, alerts, recent invoices.
- **Settings:** shop details, language, light/dark/auto, currency and exchange rate, VAT, receipt options, WhatsApp message wording, backups.

## Decisions made with the owner
| Topic | Decision |
|---|---|
| Name and logo | **AtreaOS** (Arabic: أتريا أو إس), first named Mizan. Logo: the "Layers" mark (a red diamond on two stacked layers). Everything uses the new name (package `atreaos`, `atreaos.db`, `AOS1` keys, `.aosb` backups, `AtreaOS Keygen` folder). The old names live only in `lib/core/legacy.dart`, to open data, backups and keys made before the rename. |
| Framework | Flutter |
| Platforms | **Windows first.** Android later from the same code. Leave the phone app until the Windows app is finished. |
| Offline | Must work 100% offline |
| Data sharing | Later: devices sync when online. **Don't build sync now**, but make every table ready for it (see Data). |
| Business model | Sold to many shops. **One-time license key**, bound to the computer, checked offline. Also build a separate key-generator tool for the owner. |
| Cloud | Not needed for version 1. Choose one (likely Supabase) when phone sync starts. |
| Login | Login is required (username plus password or PIN, hashed). **Roles decided later.** Build a flexible permissions system now, and start with an Owner account. |
| Currency | **USD + LBP mixed payments.** Prices are stored in USD. A customer can pay part in USD and part in LBP, and change can be given in either. The owner sets the day's exchange rate. Show totals in both currencies. |
| Tax | **Optional VAT per shop** (on/off and rate, e.g. 11%) |
| Weight entry | Keypad for now. Build the weight input so a digital scale or barcode-label scale can be added later. |
| Printer | Not decided yet. A4 PDF now. Build a printer layer so thermal printers (ESC/POS over USB, Bluetooth or network, 58/80 mm) can be added later. |
| Backup | (1) **Automatic daily backup file** on the computer: an encrypted copy of the database in `Documents\AtreaOS Backups`, keeping the last 30. (2) **Google Drive** upload to the shop's own Google account when online. Plus a "Backup now" button and **Restore** from a file or from Drive. |
| Languages | English and Arabic, full right-to-left layout |

## Suggested technical choices
- **State:** Riverpod. **Navigation:** go_router.
- **Database:** Drift (SQLite) on the computer.
- **Data (sync-ready):** every table uses UUID ids plus `created_at`, `updated_at`, `deleted_at` (soft delete) and `device_id`.
- **Money:** store as integer cents. Never use floats for money. Weights in grams (int) or decimal kg with fixed precision.
- **Localization:** flutter_localizations with ARB files (en, ar), right-to-left aware.
- **PDF:** the `pdf` and `printing` packages. **Sharing:** WhatsApp `wa.me` links with the country code (default 961).
- **Security:** passwords and PINs hashed (argon2 or bcrypt). Encrypted backups.
- **License keys:** Ed25519-signed keys containing shop name, machine ID and edition, verified offline with a public key built into the app.
- **Google Drive:** Google sign-in for desktop (OAuth) with the Drive API, uploading to the app's own folder.
- **Windows installer:** MSIX or Inno Setup.

## Design (from preview 7)
- **Layout:** a collapsible left sidebar (the slide button folds it to an icon strip) with groups Operations, Money, Stock & insights and System. The active item is a white highlighted row with a red round icon, and Reservations has a count badge. At the bottom: a "Ready for pickup" card and the account.
- **App bar:** a round outlined shop logo with the shop name in stacked bold capitals (deep butcher red) | the page name with its icon, and today's date in red underneath | on the right only a white rounded **Search** button (Ctrl+K quick search) and a round **notification bell** with a red badge.
- **Content:** a large rounded light-grey panel. Each page has a header with a big title, a description, and actions on the right (dark rounded main button with a round + icon, white rounded secondary buttons).
- **Visual style:** white cards (radius 20, thin border, soft shadow), summary cards with trend arrows and "View details" links, status pills, initials avatars, and a grey-track tab control.
- **Colours:** brand red #E5483F→#B3261F, ink #15171C, canvas #F6F6F7. Light and dark mode.
- **Fonts:** Plus Jakarta Sans for English, IBM Plex Sans Arabic for Arabic.
- **Shortcuts:** Alt+1…9 for pages, Ctrl+K for search, and number keys on the weighing keypad.

## Build stages (each one runnable and testable)
1. **Foundation:** project setup, theme (light/dark), English/Arabic, sidebar and app bar, database, login, license activation, key-generator tool.
2. **Items & stock:** categories, items, inventory, waste and counts, suppliers, purchases.
3. **Sell:** weighing keypad, cart, customers, USD+LBP mixed payments, VAT, invoices, PDF, WhatsApp.
4. **Reservations:** full workflow, prep list, deposits, hand-over to invoice.
5. **Debts & payments:** customer and supplier balances, oldest-first payments, statements, reminders.
6. **Dashboard & reports:** charts, gauge, CSV export.
7. **Backups:** daily encrypted file, Google Drive, restore.
8. **Finish:** polish, testing, Windows installer.

Later: Android app and cloud sync, thermal printers, scale integration, role rules.

## Working rules
- Finish one stage at a time. Run `flutter analyze` and the tests, and make sure `flutter run -d windows` starts before saying a stage is done.
- Add sample data for testing (the prototype has a realistic set).
- Don't change the approved design without asking.
