import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atreaos/data/providers.dart';
import 'package:atreaos/ui/root.dart';

/// Getting a shop back from a backup when its data cannot be opened.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a restored database goes in place and the replaced one is kept', () async {
    final dir = await Directory.systemTemp.createTemp('atreaos_replace');
    addTearDown(() => dir.delete(recursive: true));
    final db = File('${dir.path}/atreaos.db')..writeAsStringSync('damaged');
    File('${db.path}-wal').writeAsStringSync('old wal');

    await replaceDatabase(db, Uint8List.fromList('restored'.codeUnits));
    expect(db.readAsStringSync(), 'restored');
    expect(File('${dir.path}/atreaos-before-restore.db').readAsStringSync(), 'damaged');
    expect(File('${dir.path}/atreaos-before-restore.db-wal').readAsStringSync(), 'old wal');
    expect(File('${db.path}-wal').existsSync(), isFalse);

    // A second restore replaces the kept copy with the newer one.
    await replaceDatabase(db, Uint8List.fromList('again'.codeUnits));
    expect(File('${dir.path}/atreaos-before-restore.db').readAsStringSync(), 'restored');
    expect(File('${dir.path}/atreaos-before-restore.db-wal').existsSync(), isFalse);
  });

  testWidgets('damaged data opens the restore screen instead of a bare error', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = (await tester.runAsync(() => Directory.systemTemp.createTemp('atreaos_bad')))!;
    File('${dir.path}/atreaos.db').writeAsStringSync('this is not a database ' * 200);
    await tester.pumpWidget(
      AtreaOSRoot(
        dirs: AppDirs(support: dir, documents: dir),
      ),
    );
    for (var i = 0; i < 40 && find.byType(StartFailed).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    expect(find.byType(StartFailed), findsOneWidget);
    expect(find.textContaining('Restore from a backup'), findsOneWidget);
    expect(find.textContaining('استعادة من نسخة احتياطية'), findsOneWidget);
    expect(find.textContaining('Try again'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => dir.delete(recursive: true));
  });
}
