import 'package:flutter/services.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart' hide matches;
import 'package:provider/provider.dart';
import 'package:campusfind/main.dart';
import 'package:campusfind/domain.dart';
import 'package:campusfind/data.dart';

class MemoryBoard extends Board {
  MemoryBoard() : super(true);
  @override
  Future<void> save(RowData d, [String? mail]) async {
    remember(d);
    refresh();
  }
}

void main() {
  test('search combines words, place, category, kind and open state', () {
    final row = {
      'title': 'Blue Bag',
      'description': 'Canvas',
      'place': 'Lab',
      'kind': 'Lost',
      'category': 'Bags',
      'status': 'Open',
    };
    expect(matches(row, 'canvas BLUE', 'Lost', 'Bags', 'Lab'), true);
    expect(matches(row, '', 'Found', 'All', 'All'), false);
    expect(matches(row, '', 'All', 'All', 'Gym'), false);
    expect(matches(row, '', 'All', 'Keys', 'Lab'), false);
    row['status'] = 'Returned';
    expect(matches(row, '', 'All', 'All', 'All'), false);
  });
  test(
    'matches rank shared title above location and exclude closed reports',
    () {
      final a = {
        'kind': 'Lost',
        'status': 'Open',
        'title': 'Navy bag',
        'place': 'Lab',
        'category': 'Bags',
      };
      final b = {...a, 'kind': 'Found', 'title': 'Backpack'};
      final c = {...b, 'place': 'Cafe', 'title': 'Navy bag'};
      expect(
        suggestions(a, [
          a,
          b,
          c,
          {...c, 'status': 'Returned'},
        ]),
        [c, b],
      );
      expect(
        responseStatus({...a, 'status': 'Matched'}, {'status': 'Waiting'}),
        'Closed',
      );
    },
  );
  testWidgets('claim, approve, reveal and return', (t) async {
    t.view.physicalSize = const Size(412, 915);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final b = MemoryBoard()..ready = true;
    b.person = 'Sara';
    await b.post({
      'title': 'Scientific calculator',
      'place': 'Lab 3',
      'kind': 'Found',
      'description': 'Black calculator left near the window.',
      'category': 'Electronics',
      'photo': '',
      'question': 'Which model is printed above the display?',
    });
    final r = b.items.values.first;
    b.person = 'Ali';
    await b.post({
      'title': 'Navy backpack',
      'place': 'Central Library',
      'kind': 'Lost',
      'description': 'Canvas bag',
      'category': 'Bags',
      'photo': '',
      'question': 'Where did you find it?',
    });
    b.items.values.last['time'] -= 100000;
    await t.runAsync(() async {
      final root = Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter';
      for (final name in ['Roboto', 'MaterialIcons']) {
        final loader = FontLoader(name);
        for (final file
            in name == 'Roboto'
                ? ['roboto-regular.ttf', 'roboto-bold.ttf', 'roboto-black.ttf']
                : ['materialicons-regular.otf']) {
          final font = File('$root/bin/cache/artifacts/material_fonts/$file');
          if (font.existsSync()) {
            loader.addFont(
              Future.value(ByteData.sublistView(font.readAsBytesSync())),
            );
          }
        }
        await loader.load();
      }
    });
    final key = GlobalKey();
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme.copyWith(
            textTheme: theme.textTheme.apply(fontFamily: 'Roboto'),
          ),
          home: ChangeNotifierProvider<Board>.value(
            value: b,
            child: Home(exit: () {}),
          ),
        ),
      ),
    );
    Future<void> shot(String name) async {
      await t.pumpAndSettle();
      if (!const bool.fromEnvironment('CAPTURE')) return;
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
        File('../Report/$name.png').writeAsBytesSync(
          (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer
              .asUint8List(),
        );
      });
    }

    Future<void> tap(String label) async {
      await t.ensureVisible(find.text(label));
      await t.pumpAndSettle();
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }

    await shot('board');
    await tap('Report item');
    await tap('Save report');
    expect(find.text('Required'), findsNWidgets(3));
    await tap('I lost it');
    final inputs = find.byType(TextFormField);
    await t.enterText(inputs.at(0), 'Graphing calculator');
    await t.enterText(inputs.at(1), 'Lab 3');
    await t.enterText(inputs.at(3), 'What colour is it?');
    await tap('Save report');
    expect(b.items.values.last['kind'], 'Lost');
    expect(b.items.values.last['title'], 'Graphing calculator');
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    await tap('Scientific calculator');
    await shot('claim');
    expect(find.text('Show contact'), findsNothing);
    await t.enterText(find.byType(TextField), 'fx-991EX');
    await tap('Claim item');
    expect(b.claims.length, 1);
    await t.pageBack();
    await t.pumpAndSettle();
    await tap('Switch to Sara');
    await tap('Scientific calculator');
    await shot('review');
    await tap('Approve & share email');
    expect(r['id'], b.claims.values.first['report']);
    await tap('Show contact');
    expect(find.textContaining('Ali@example.org'), findsOneWidget);
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    await tap('Mark returned');
    expect(b.items[r['id']]!['status'], 'Returned');
  });
}
