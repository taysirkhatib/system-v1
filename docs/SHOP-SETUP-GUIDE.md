# AtreaOS: Setting Up a New Shop

Install AtreaOS on a shop's laptop, activate it with a license key, and keep its data backed up.

| Part | Where you do it |
|---|---|
| 1. Prepare your computer (one time) | Your computer |
| 2. Build the installer | Your computer |
| 3. Copy it to a USB stick | Your computer |
| 4. Install on the shop laptop | Shop laptop |
| 5. Make and enter the license key | Both |
| 6. Create the shop | Shop laptop |
| 7. Settings | Shop laptop |
| 8. Backups | Shop laptop |
| 9. Restore a backup | Shop laptop |
| 10. When a shop needs a new key | Reference |
| 11. Update a shop to a new version | Both |

---

## 1. Prepare your computer (one time)

1. Install **Inno Setup 6**. Download it from https://jrsoftware.org/isdl.php, or run in PowerShell:
   ```powershell
   winget install --id JRSoftware.InnoSetup -e
   ```
2. Check that this file exists: `Documents\AtreaOS Keygen\keypair.json`
3. Copy `keypair.json` to a second USB stick and keep that stick somewhere safe at home.

> **Never** give `keypair.json` or the key generator to anyone. Anyone who has it can make license keys.
> If you lose it, you cannot make new keys.

---

## 2. Build the installer

1. Open **PowerShell** in the project folder (`Flutter Projects\system`).
2. Run:
   ```powershell
   C:\flutter\bin\flutter build windows --release
   ```
   With Google Drive backups (see part 8), run this instead:
   ```powershell
   C:\flutter\bin\flutter build windows --release --dart-define=ATREAOS_DRIVE_CLIENT_ID=YOUR_ID --dart-define=ATREAOS_DRIVE_CLIENT_SECRET=YOUR_SECRET
   ```
3. Open **Inno Setup**, choose **File → Open** and pick `installer\atreaos.iss`.
4. Press **Build → Compile** (Ctrl+F9).
5. The installer is created here: `installer\Output\AtreaOSSetup-1.0.0.exe`

One installer works for every shop. Build it again only when the app changes.

---

## 3. Copy it to a USB stick

1. Plug a USB stick into your computer.
2. Copy `installer\Output\AtreaOSSetup-1.0.0.exe` onto the USB stick.
3. Eject the USB stick safely.

---

## 4. Install on the shop laptop

1. Plug the USB stick into the shop laptop.
2. Copy `AtreaOSSetup-1.0.0.exe` to the laptop's Desktop.
3. Double-click it.
4. If Windows shows **"Windows protected your PC"**, click **More info**, then **Run anyway**.
5. When Windows asks "Do you want to allow this app to make changes?", click **Yes**.
6. Choose the language and click **OK**.
7. Click **Next** on each page. Make sure **Create a desktop shortcut** is ticked.
8. Click **Install**, then **Finish**. AtreaOS opens.
9. Delete the setup file from the Desktop.

---

## 5. Make and enter the license key

### On the shop laptop

1. AtreaOS opens on **Activate AtreaOS** and shows a **Machine ID** like `ABCD-EFGH-JKLM-NPQR`.
2. Click **Copy ID** and send it to yourself on WhatsApp, or take a photo of it.

### On your computer

1. Open **PowerShell** in the project folder.
2. Run:
   ```powershell
   C:\flutter\bin\flutter run -d windows -t lib/main_keygen.dart
   ```
3. The **AtreaOS Key Generator** opens and loads `Documents\AtreaOS Keygen\keypair.json`.
   If it cannot find it, click **Choose file…** and pick `keypair.json`.
4. Under **New license**, fill in:
   - **Shop name**: the shop's name.
   - **Machine ID**: the ID from the shop laptop.
   - **Edition**: **Standard** or **Pro**.
5. If an orange line says **"Check this machine ID for a typo"**, the ID was typed wrong. Fix it.
6. Click **Generate key**.
7. Click **Copy key** and send the key to the shop on WhatsApp.
8. Close the key generator.

Every key you make is saved in `Documents\AtreaOS Keygen\issued.csv`.

### Back on the shop laptop

1. Paste the key into **License key**.
2. Click **Activate**.

The key works only on that laptop. If AtreaOS is copied to another computer, it asks for a new key.

---

## 6. Create the shop

### A new shop

1. On **Set up your shop**, fill in:
   - **Shop name**
   - **Your name** (the owner)
   - **Username**
   - **Password** and **Confirm password**
   - **PIN, 4–6 digits (optional)**, for fast sign-in
2. Leave **Start with sample data** off.
3. Click **Create account**.
4. Sign in with the username and password.

### A shop moving from an old computer

1. On **Set up your shop**, click **Restore from a backup**.
2. Choose the backup file (`.aosb`) from the USB stick.
3. Type the backup password if asked.
4. Sign in with the shop's old username and password.

---

## 7. Settings

Open **Settings** in the sidebar.

| Section | What to set |
|---|---|
| **General** | Shop name, phone, address, language (English or Arabic), theme, dollar rate (LBP per $1) |
| **Receipts and printing** | Paper size (receipt or A4), printer, receipt footer text |
| **Tax (VAT)** | Charge VAT on or off, VAT rate, prices already include VAT, VAT number |
| **WhatsApp messages** | Country code (961 for Lebanon) and the message wording |
| **Backups** | Backup password, Back up now, Google Drive, Restore |
| **Employees and access** | Add each cashier with their own username and the pages they may open |
| **License** | Shows the shop name, edition and Machine ID |

Every morning, set **Today's rate** on the **Sell** page.

---

## 8. Backups

### Daily backup (automatic)

- AtreaOS saves an encrypted copy of all data every day.
- The copies are in `Documents\AtreaOS Backups` on the shop laptop.
- The last 30 days are kept. Older copies are deleted automatically.

### Backup password

1. Go to **Settings → Backups → Backup password (optional)**.
2. Type a password.
3. Write it on paper and give it to the shop owner.

Without this password, a backup made with it cannot be restored.

### Back up now

1. Go to **Settings → Backups**.
2. Click **Back up now**.

### Copy to a USB stick (once a week)

1. Open `Documents\AtreaOS Backups`.
2. Copy the newest file to a USB stick.
3. Keep the USB stick away from the shop laptop.

### Google Drive (optional)

One time, on your computer:

1. Go to https://console.cloud.google.com and create a project.
2. Turn on the **Google Drive API**.
3. Go to **Credentials → Create credentials → OAuth client ID → Desktop app**.
4. Copy the **Client ID** and **Client secret**.
5. Build the installer with them (part 2, the Google Drive command).

On the shop laptop:

1. Go to **Settings → Backups**.
2. Click **Connect Google Drive**.
3. Sign in to the shop's Google account in the browser and click **Allow**.
4. Turn on **Upload each daily backup to Google Drive**.

The backups go to an **AtreaOS Backups** folder in the shop's Google Drive.

---

## 9. Restore a backup

Restoring replaces all data on the laptop with the backup.

### AtreaOS will not open ("AtreaOS could not open its data")

1. Click **Restore from a backup**.
2. Open `Documents\AtreaOS Backups` and choose the newest file.
3. Type the backup password if asked.
4. Sign in.

### Go back to an earlier day

1. Go to **Settings → Backups**.
2. Click **Restore from file** (or **Restore from Google Drive**).
3. Choose the backup.
4. Click **Restore**, then sign in again.

### A new laptop

1. Install AtreaOS on the new laptop (part 4).
2. Send its new Machine ID and make a new key (part 5).
3. On **Set up your shop**, click **Restore from a backup** (part 6).

---

## 10. When a shop needs a new key

| What happened | New key? |
|---|---|
| AtreaOS updated to a new version | No |
| Hard disk (SSD) replaced | No |
| Windows reinstalled | No |
| Motherboard replaced | No |
| Hard disk replaced **and** Windows reinstalled | Yes |
| A new laptop | Yes |
| AtreaOS copied to another computer | Yes |

To make a new key, follow part 5 with the new Machine ID.

---

## 11. Update a shop to a new version

1. In `installer\atreaos.iss`, raise the version number on the line `#define AppVersion "1.0.0"` (for example `1.0.1`).
2. Build the installer (part 2).
3. Copy the new `AtreaOSSetup-1.0.1.exe` to a USB stick.
4. On the shop laptop, close AtreaOS and run the new setup file.

The shop's data, license and backups stay as they are.
