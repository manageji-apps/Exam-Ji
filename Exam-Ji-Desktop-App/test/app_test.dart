import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exam_ji/core/app_state.dart';
import 'package:exam_ji/core/db.dart';
import 'package:exam_ji/core/report_data.dart';
import 'package:exam_ji/core/store.dart';
import 'package:exam_ji/core/util.dart';
import 'package:exam_ji/screens/dashboard.dart';
import 'package:exam_ji/screens/forms.dart';
import 'package:exam_ji/screens/notifications_screen.dart';
import 'package:exam_ji/screens/reports_screen.dart';
import 'package:exam_ji/ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final ids = <String, String>{};
final samples = <String, Map<String, dynamic>>{
    tExam: {"name": "Term 1", "className": "Class 10", "subject": "Maths", "date": "2030-12-10", "startTime": "10:00", "venue": "Hall A", "maxMarks": 100, "passMarks": 35, "marksDue": "2030-12-20", "status": "Scheduled"},
    tCandidate: {"rollNo": "R-1001", "name": "Arjun Menon", "className": "Class 10", "mobile": "9444444441", "feeStatus": "Paid"},
    tSeat: {"no": "HTK-2026-0001", "examName": "Term 1 - Maths", "candidateName": "Arjun Menon", "room": "Hall A", "seatNo": "12"},
    tDuty: {"examName": "Term 1 - Maths", "room": "Hall A", "invigilator": "Ms Rao", "mobile": "9444444449"},
    tMark: {"examName": "Term 1 - Maths", "candidateName": "Arjun Menon", "attendance": "Present", "marks": 82, "maxMarks": 100, "percentage": 82, "grade": "A", "result": "Pass", "rank": 1},
    tReval: {"markName": "Arjun Menon - Term 1 - Maths", "reason": "Total check", "requestedOn": "2026-11-25", "status": "Requested"},
    tQuestion: {"subject": "Maths", "topic": "Algebra", "level": "Medium", "marks": 5, "text": "Solve x^2 - 5x + 6 = 0", "answer": "x = 2 or 3"},
};

Future<void> show(WidgetTester t, Widget w, {Size size = const Size(420, 900)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  await t.runAsync(() async {
    await t.pumpWidget(MaterialApp(theme: buildTheme(Brightness.light), builder: (c, child) => SkyBackground(child: child!), home: KeyedSubtree(key: UniqueKey(), child: w)));
    for (var i = 0; i < 3; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 100));
    }
  });
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('ji_test');
    await databaseFactory.setDatabasesPath(dir.path);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    final a = AppState.instance;
    a.session = {'mobile': '9000000001', 'name': 'Admin One', 'role': 'admin', 'status': 'approved', 'orgId': 'org1', 'local': true};
    a.org = {'id': 'org1', 'name': 'Grace Org', 'code': 'ABCDEFGH'};
    final u = await Store.save(tUnit, data: {'name': 'Main branch'});
    ids[tUnit] = u.id;
    for (final e in samples.entries) {
      final d = {...e.value};
      if (specs[e.key]!.field('unitId') != null) d['unitId'] = u.id;
      ids[e.key] = (await Store.save(e.key, data: d)).id;
    }
  });

  testWidgets('dashboard on a phone and on a wide window', (t) async {
    await show(t, Scaffold(body: DashboardBody(open: (_) {})));
    expect(find.text('At a Glance'), findsOneWidget);
    await show(t, Scaffold(body: DashboardBody(open: (_) {}, showTools: false)), size: const Size(1280, 800));
    expect(find.text('At a Glance'), findsOneWidget);
  });

  testWidgets('every list, detail and form renders', (t) async {
    for (final spec in specs.values) {
      await show(t, EntityListScreen(spec: spec));
      expect(find.byType(RecordRow), findsWidgets, reason: spec.plural);
      await show(t, EntityDetailScreen(id: ids[spec.type]!, spec: spec));
      expect(find.text(spec.title), findsWidgets, reason: spec.title);
      await show(t, EntityEditScreen(spec: spec, id: ids[spec.type]));
      expect(find.byType(TextFormField), findsWidgets, reason: spec.title);
    }
  });

  testWidgets('alerts and reports', (t) async {
    await show(t, const NotificationsScreen());
    await show(t, const ReportsScreen());
    for (final n in reportNames) {
      final r = await t.runAsync(() => buildReport(n, DateRange(DateTime(2000), DateTime(2100))));
      expect(r!.headers, isNotEmpty, reason: n);
    }
  });

  test('exam: marks, grade, rank, fee check and result visibility', () async {
    final ex = await Store.save(tExam, data: {'name': 'T9', 'subject': 'Sci', 'date': '2030-01-01', 'maxMarks': 100, 'passMarks': 35, 'status': 'Held'});
    final a = await Store.save(tCandidate, data: {'rollNo': 'X-1', 'name': 'Anu', 'mobile': '9444444481', 'feeStatus': 'Paid'});
    final b = await Store.save(tCandidate, data: {'rollNo': 'X-2', 'name': 'Bala', 'mobile': '9444444482', 'feeStatus': 'Pending'});
    expect(await seatBefore({'examId': ex.id, 'candidateId': b.id}, null), isNull);
    expect(await seatBefore({'examId': ex.id, 'candidateId': a.id, 'room': 'H', 'seatNo': '1'}, null), isNotNull);
    expect(await candidateBefore({'rollNo': 'x-1', 'name': 'Dup'}, null), isNull);
    Future<Rec> sm(Rec c, int marks) async => Store.save(tMark, data: (await markBefore({'examId': ex.id, 'candidateId': c.id, 'attendance': 'Present', 'marks': marks}, null))!);
    final m1 = await sm(a, 80);
    final m2 = await sm(b, 30);
    final r1 = (await Store.get(m1.id))!, r2 = (await Store.get(m2.id))!;
    expect(r1.s('grade'), 'A');
    expect(r1.s('result'), 'Pass');
    expect(r1.s('rank'), '1');
    expect(r2.s('result'), 'Fail');
    expect(r1.s('mobile'), '');
    expect(await markBefore({'examId': ex.id, 'candidateId': a.id, 'attendance': 'Present', 'marks': 150}, r1), isNull);
    await Store.save(tExam, id: ex.id, data: {...ex.data, 'status': 'Published'});
    expect((await Store.get(m1.id))!.s('mobile'), '9444444481');
  });
}
