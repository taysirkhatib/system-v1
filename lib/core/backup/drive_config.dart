/// Google Drive OAuth client for "Desktop app" (create it in Google Cloud Console:
/// APIs & Services > Credentials > Create OAuth client ID > Desktop app, and enable the Drive API).
/// Google documents that desktop client secrets ship inside apps and are not truly secret.
/// Left empty, Google Drive features are hidden.
///
/// Supply them at build time:
///   flutter build windows --dart-define=MIZAN_DRIVE_CLIENT_ID=... --dart-define=MIZAN_DRIVE_CLIENT_SECRET=...
const kDriveClientId = String.fromEnvironment('MIZAN_DRIVE_CLIENT_ID');
const kDriveClientSecret = String.fromEnvironment('MIZAN_DRIVE_CLIENT_SECRET');

bool get driveConfigured => kDriveClientId.isNotEmpty;
