import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'domain.dart';

class Board extends ChangeNotifier {
  Board(this.demo);
  final bool demo;
  String person = 'Ali';
  String get uid => demo ? person : account.uid;
  late final User account;
  FirebaseFirestore get cloud => FirebaseFirestore.instance;
  late Database db;
  String get scope => demo ? 'demo' : uid;
  final Map<String, RowData> items = {}, claims = {};
  final Map<String, String> queue = {};
  final subs = <StreamSubscription>[];
  Timer? timer;
  bool ready = false, active = true, sending = false, online = false;
  String? error;
  @override
  void dispose() {
    active = false;
    timer?.cancel();
    for (final s in subs) {
      s.cancel();
    }
    super.dispose();
  }

  void refresh() {
    if (active) notifyListeners();
  }

  Future<void> init() async {
    try {
      if (!demo) account = FirebaseAuth.instance.currentUser!;
      db = await openDatabase(
        'campusfind.db',
        version: 1,
        onCreate: (d, v) => d.execute(
          'CREATE TABLE records(scope TEXT,id TEXT,body TEXT,mail TEXT,PRIMARY KEY(scope,id))',
        ),
      );
      for (final row in await db.query(
        'records',
        where: 'scope=?',
        whereArgs: [scope],
      )) {
        final data = jsonDecode(row['body'] as String) as RowData;
        remember(data);
        if (row['mail'] != null) queue[data['id']] = row['mail'] as String;
      }
      if (demo && items.isEmpty) {
        for (final s in [
          [
            'Scientific calculator',
            'Electronics',
            'Lab 3',
            'Found',
            'Which model is printed above the display?',
            'Black calculator left near the window.',
          ],
          [
            'Navy backpack',
            'Bags',
            'Central Library',
            'Lost',
            'Where did you see it?',
            'Canvas bag with a front pocket.',
          ],
          [
            'Student card',
            'Cards',
            'Cafeteria',
            'Found',
            'What are the last four digits?',
            'Collected after the lunch break.',
          ],
          [
            'Silver keys',
            'Keys',
            'Main Gate',
            'Found',
            'Describe the keyring.',
            'A small set of keys.',
          ],
        ]) {
          await save({
            'id': 'sample${items.length}',
            'owner': items.length == 1 ? 'Ali' : 'Sara',
            'title': s[0],
            'category': s[1],
            'place': s[2],
            'kind': s[3],
            'question': s[4],
            'description': s[5],
            'photo': '',
            'status': 'Open',
            'winner': '',
            'time': DateTime.now()
                .subtract(Duration(hours: 1 + items.length * 3))
                .millisecondsSinceEpoch,
          });
        }
      }
      if (!active) return;
      ready = true;
      refresh();
      if (!demo) {
        watch(cloud.collection('cfReports'), true);
        for (final k in ['owner', 'by']) {
          watch(cloud.collection('cfClaims').where(k, isEqualTo: uid), false);
        }
        timer = Timer.periodic(const Duration(seconds: 15), (_) => sync());
        sync();
      }
    } catch (e) {
      error = e.toString();
      refresh();
    }
  }

  void remember(RowData d) {
    (d.containsKey('by') ? claims : items)[d['id']] = d;
  }

  Future<void> save(RowData d, [String? mail]) async {
    await db.insert('records', {
      'scope': scope,
      'id': d['id'],
      'body': jsonEncode(d),
      'mail': mail,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    remember(d);
    if (mail != null) queue[d['id']] = mail;
    refresh();
  }

  void watch(Query<RowData> query, bool feed) {
    subs.add(
      query
          .snapshots(includeMetadataChanges: true)
          .listen(
            (snap) {
              if (feed) online = !snap.metadata.isFromCache;
              for (final change in snap.docChanges) {
                final doc = change.doc;
                if (doc.metadata.hasPendingWrites ||
                    queue.containsKey(doc.id)) {
                  continue;
                }
                if (change.type == DocumentChangeType.removed) {
                  (feed ? items : claims).remove(doc.id);
                  db.delete(
                    'records',
                    where: 'scope=? AND id=?',
                    whereArgs: [scope, doc.id],
                  );
                } else {
                  save(doc.data()!);
                }
              }
              refresh();
            },
            onError: (Object e) {
              error = 'Cloud access failed. Check Firebase rules and sign in again.';
              refresh();
            },
          ),
    );
  }

  Future<void> resetDemo() async {
    if (!demo) return;
    await db.delete('records', where: 'scope=?', whereArgs: [scope]);
    items.clear();
    claims.clear();
    queue.clear();
    person = 'Ali';
    ready = false;
    refresh();
    await init();
  }

  Future<void> post(RowData fields) async {
    final id = demo
        ? 'local${DateTime.now().microsecondsSinceEpoch}_${items.length}'
        : cloud.collection('cfReports').doc().id;
    await save({
      ...fields,
      'owner': uid,
      'id': id,
      'time': DateTime.now().millisecondsSinceEpoch,
      'status': 'Open',
      'winner': '',
    }, demo ? null : account.email!);
    sync();
  }

  Future<void> sync() async {
    if (demo || sending || !active) return;
    sending = true;
    for (final id in queue.keys.toList()) {
      if (!active) break;
      try {
        final ref = cloud.collection('cfReports').doc(id);
        final existing = await cloud.runTransaction<RowData?>((tx) async {
          final current = await tx.get(ref);
          if (!current.exists) {
            tx.set(ref, items[id]!);
            tx.set(cloud.collection('cfReportMail').doc(id), {
              'email': queue[id],
            });
          }
          return current.data();
        });
        if (existing != null) {
          await save(existing);
        }
        await db.update(
          'records',
          {'mail': null},
          where: 'scope=? AND id=?',
          whereArgs: [scope, id],
        );
        queue.remove(id);
        error = null;
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          error = 'Upload denied. Check Firestore rules.';
          continue;
        }
        break;
      } catch (_) {
        error = 'Sync interrupted. Will retry.';
        break;
      }
    }
    sending = false;
    refresh();
  }

  Future<void> claim(RowData r, String answer) async {
    final id = claimId(r['id'], uid);
    final c = {
      'id': id,
      'report': r['id'],
      'owner': r['owner'],
      'by': uid,
      'answer': answer,
      'status': 'Waiting',
    };
    if (demo) {
      await save(c);
      return;
    }
    final batch = cloud.batch();
    batch.set(cloud.collection('cfClaims').doc(id), c);
    batch.set(cloud.collection('cfClaimMail').doc(id), {
      'email': account.email,
    });
    await batch.commit();
  }

  Future<void> decide(RowData r, RowData? c, String status) async {
    final update = {
      'status': status == 'Approved' ? 'Matched' : status,
      if (c != null) 'winner': c['by'],
    };
    if (demo) {
      if (c != null) await save({...c, 'status': status});
      if (status != 'Rejected') await save({...r, ...update});
      return;
    }
    final batch = cloud.batch();
    if (c != null) {
      batch.update(cloud.collection('cfClaims').doc(c['id']), {
        'status': status,
      });
    }
    if (status != 'Rejected') {
      batch.update(cloud.collection('cfReports').doc(r['id']), update);
    }
    await batch.commit();
  }

  Future<String> contact(RowData r) async {
    final mine = r['owner'] == uid;
    if (demo) return '${mine ? r['winner'] : r['owner']}@example.org';
    final doc = await cloud
        .collection(mine ? 'cfClaimMail' : 'cfReportMail')
        .doc(mine ? claimId(r['id'], r['winner']) : r['id'])
        .get(const GetOptions(source: Source.server));
    return doc['email'];
  }
}
