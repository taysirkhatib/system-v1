/// Names from the app's first version, Mizan. They are used only to find and open what was made
/// before the rename to AtreaOS: the old data folder and database file, old backups, license keys
/// already issued, and the seller's key folder. Everything new uses the AtreaOS names.
/// Keep these exactly as they are: changing one stops that old data or key from opening.
abstract final class Legacy {
  /// The data folder under %APPDATA%.
  static const appData = ['Mizan', 'Mizan'];

  static const database = 'mizan.db';

  /// The database a restore replaced, kept in case the wrong backup was chosen.
  static const beforeRestore = 'mizan-before-restore.db';

  /// The daily backups folder in Documents.
  static const backupsFolder = 'Mizan Backups';
  static const backupExtension = 'mzb';
  static const backupMagic = 'MZNB';

  /// Encrypts backups made without a shop password.
  static const backupKey = 'mizan-backup-v1|7c1e0f3a-46b2-4f0e-9a51-b8f3d2c4e6a9';

  static const licensePrefix = 'MZN1';

  /// Makes the machine ID that versions before the hardware lock showed.
  static const machineSalt = 'mizan-machine|';

  /// The seller's folder in Documents with keypair.json and issued.csv.
  static const keygenFolder = 'Mizan Keygen';
}
