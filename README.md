# Mizan — butcher shop POS

Point-of-sale and shop management for chicken and meat butchers. Windows first, fully offline,
English and Arabic (right-to-left). The approved design is `design/mizan-design-preview7.html`;
the project brief is `CLAUDE.md`.

Flutter 3.41 / Dart 3.11. Flutter lives in `C:\flutter\bin` on the development PC.

## Run and test

```powershell
flutter pub get
flutter analyze
flutter test                      # money maths, licenses, backups, repositories, every page and dialog
flutter run -d windows            # the shop app
flutter run -d windows -t lib/main_keygen.dart   # the seller's key generator
```

After changing a table in `lib/data/db/tables.dart`:
`dart run build_runner build --delete-conflicting-outputs`.

After changing strings or icons in the design file: `node tool/convert_design.js design/mizan-design-preview7.html .`
(rewrites the ARB files, `tr_key.dart` and `icon_paths.dart`; extra strings live in the `X` table in that script),
then `flutter gen-l10n`.

## First start on a shop computer

1. **Activation**: the app shows a machine ID (`XXXX-XXXX-XXXX-XXXX`). The shop sends it to you.
2. You make a key with the key generator and send it back. It is checked offline and only works on that computer.
3. **Setup**: shop name and owner account (password, optional 4–6 digit PIN), with or without sample data.
4. **Sign in** with username + password, or tap a user and type the PIN.

## License keys (seller only)

- Keys are `MZN1.<payload>.<signature>`, signed with Ed25519. The app holds only the public key
  (`lib/core/license/public_key.dart`).
- The private key is in **`Documents\Mizan Keygen\keypair.json`** on the seller's PC, made once by
  `dart run tool/gen_keypair.dart`. **Back it up somewhere safe and never commit or share it.** If it is lost,
  no new keys can be made for the current app version; if it leaks, anyone can make keys.
- `lib/main_keygen.dart` reads that file, signs keys for a shop name + machine ID + edition, and logs each key
  to `issued.csv` next to the key pair.
- A new key pair means pasting the new public key into `public_key.dart` and shipping a new build; old keys then stop working.

## Money, VAT, currency

- Prices are stored in USD as integer cents; weights in grams (milli-units; pieces are 1000 per piece).
- Customers can pay part in USD and part in LBP; change can be given in either. The day's rate is set on the Sell
  page (or in Settings). LBP amounts are rounded to 1,000.
- VAT is optional per shop: on/off, rate, and whether prices already include it.
- Customer and supplier payments clear the oldest open invoices first.

## Data and backups

- Database: `%APPDATA%\Mizan\Mizan\mizan.db` (SQLite via Drift). Every table has UUID ids, `created_at`,
  `updated_at`, `deleted_at` and `device_id`, ready for sync later.
- License: `license.key` in the same folder (not inside the database, so restoring a backup on another PC
  does not carry the license over).
- **Daily backup**: an encrypted copy (`.mzb`, AES-256-GCM) in `Documents\Mizan Backups`; the last 30 are kept.
  An optional backup password is needed to restore on another computer.
- **Back up now**, **Restore from file** and **Google Drive** are in Settings → Backups.

### Google Drive

Drive is hidden until the build has an OAuth client:

1. Google Cloud Console → enable the **Google Drive API**.
2. Credentials → Create OAuth client ID → **Desktop app**.
3. Build with
   `flutter build windows --release --dart-define=MIZAN_DRIVE_CLIENT_ID=... --dart-define=MIZAN_DRIVE_CLIENT_SECRET=...`

The shop connects its own Google account (scope `drive.file`: Mizan only sees files it created) and daily backups are
uploaded to a "Mizan Backups" folder.

## Printing and scales

- Invoices: thermal receipt (58/80 mm) or A4, printed through Windows printers or saved as PDF; shared on WhatsApp
  (`wa.me`, default country code 961).
- `lib/core/printing/printer.dart` has an `EscPosTransport` interface for direct ESC/POS printers later.
- Weights are typed on the keypad. `lib/core/scale/scale.dart` has a `WeightSource` interface for a live scale, and
  barcode labels from label scales (EAN-13, prefix 20–27 weight in grams, 28–29 price) are read in the Sell search box.

## Users and permissions

The Owner role has every permission. Other roles (a "Cashier" role is created at setup) get a chosen set:
sell, discounts, sell on account, reservations, invoices, payments, purchases, inventory, reports, settings, users,
backups. Pages and buttons follow these permissions.

## Windows installer

```powershell
flutter build windows --release
iscc installer\mizan.iss          # Inno Setup 6 → installer\Output\MizanSetup-1.0.0.exe
```

The build copies the Visual C++ runtime next to `mizan.exe`, so shops do not need to install it.
Uninstalling never deletes shop data. The app icon is drawn by `flutter test tool/make_icon.dart`.

## Code map

| Folder | What is there |
|---|---|
| `lib/core` | money maths (`calc.dart`), formatting, theme, shared widgets, license, backups, printing, scale, WhatsApp |
| `lib/data` | Drift tables and database, repositories (catalog, people, sales, orders, auth, settings), sample data, analytics |
| `lib/ui` | app shell (sidebar, top bar, quick search), pages, dialogs, sign-in screens |
| `test` | unit, repository and UI smoke tests |
| `tool` | design converter, key-pair maker, icon maker |
