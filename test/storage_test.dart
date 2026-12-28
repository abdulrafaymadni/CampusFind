import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:campusfind/data.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'SQLite restores pending reports, isolates accounts and persists decisions',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final dir = await Directory.systemTemp.createTemp('campusfind-test-');
      await databaseFactory.setDatabasesPath(dir.path);
      final b = Board(true);
      await b.init();
      expect(b.error, isNull);
      final report = b.items['sample0']!;
      await b.claim(report, 'fx-991EX');
      b.person = 'Sara';
      await b.decide(report, b.claims.values.single, 'Rejected');
      await b.save({
        ...report,
        'id': 'pending1',
        'photo': 'YWJj',
      }, 'demo@example.org');
      await b.db.insert('records', {
        'scope': 'a-different-user',
        'id': 'hidden',
        'body': '{"id":"hidden"}',
      });
      await b.db.close();
      b.dispose();
      final restored = Board(true);
      await restored.init();
      expect(restored.items.containsKey('hidden'), false);
      expect(restored.queue, {'pending1': 'demo@example.org'});
      expect(restored.items['pending1']!['photo'], 'YWJj');
      expect(restored.items['sample0']!['status'], 'Open');
      expect(restored.claims.values.single['status'], 'Rejected');
      await restored.db.close();
      restored.dispose();
      await dir.delete(recursive: true);
    },
  );
}
