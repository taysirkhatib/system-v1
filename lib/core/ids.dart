import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// New random UUID (v4). Every row uses one so devices can sync later without clashes.
String newId() => _uuid.v4();

/// A stable id for this installation, written once to the app data folder.
/// Stored on every row as `device_id` so a future sync can tell where a change came from.
class DeviceInfo {
  static String id = 'unknown-device';

  static Future<void> load(Directory appDir) async {
    final f = File(p.join(appDir.path, 'device.id'));
    if (await f.exists()) {
      final v = (await f.readAsString()).trim();
      if (v.isNotEmpty) {
        id = v;
        return;
      }
    }
    id = newId();
    await f.writeAsString(id);
  }
}
