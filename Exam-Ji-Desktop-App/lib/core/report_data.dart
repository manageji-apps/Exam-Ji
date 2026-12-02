import 'db.dart';
import 'store.dart';
import 'util.dart';

class ReportTable {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;
  final List<String> notes;
  ReportTable(this.title, this.headers, this.rows, {this.notes = const []});
}

class DateRange {
  final DateTime from, to; // inclusive
  const DateRange(this.from, this.to);
  bool has(String? s) {
    final d = parseDate(s);
    return d != null && !d.isBefore(from) && !d.isAfter(to);
  }

  String get label => '${fmtDate(dateStr(from))} to ${fmtDate(dateStr(to))}';
}

String _n(num v) => v % 1 == 0 ? '${v.toInt()}' : v.toStringAsFixed(1);
String d(Rec x, String k) => x.s(k).isEmpty ? '' : fmtDate(x.s(k));

/// The reports of the requirements document. Every figure is calculated from the recorded data, not typed in.
const reportNames = ['Exam schedule', 'Marks entry status', 'Result analysis', 'Pass percentage', 'Subject-wise performance', 'Seating plan', 'Invigilation roster', 'Revaluation requests'];

Future<ReportTable> buildReport(String name, DateRange r) async {
  switch (name) {
    case 'Exam schedule':
      final rows = [for (final x in await Store.sorted(tExam)) if (r.has(x.s('date'))) [d(x, 'date'), x.s('startTime'), x.s('name'), x.s('subject'), x.s('className'), x.s('venue'), x.s('status')]];
      return ReportTable(name, ['Date', 'Time', 'Exam', 'Subject', 'Class', 'Venue', 'Status'], rows, notes: []);
    case 'Marks entry status':
      final exams = [for (final e in await Store.list(tExam)) if (e.s('status') != 'Cancelled' && r.has(e.s('date'))) e];
      final marks = await Store.list(tMark);
      final seats = await Store.list(tSeat);
      final rows = [for (final e in exams) [e.s('name'), e.s('subject'), fmtDate(e.s('date')), '${seats.where((s) => s.s('examId') == e.id).length}', '${marks.where((m) => m.s('examId') == e.id).length}', fmtDate(e.s('marksDue')), e.s('status')]];
      rows.sort((a, b) => a[2].compareTo(b[2]));
      return ReportTable(name, ['Exam', 'Subject', 'Date', 'Candidates (hall tickets)', 'Marks entered', 'Marks due', 'Status'], rows, notes: [r.label]);
    case 'Result analysis':
      final rows = [for (final x in await Store.sorted(tMark)) if ((x.s('attendance') == 'Present')) [x.s('examName'), x.s('candidateName'), x.s('marks'), x.s('maxMarks'), x.s('percentage'), x.s('grade'), x.s('result'), x.s('rank')]];
      return ReportTable(name, ['Exam', 'Candidate', 'Marks', 'Out of', '%', 'Grade', 'Result', 'Rank'], rows, notes: []);
    case 'Pass percentage':
      final by = <String, List<Rec>>{};
      for (final m in await Store.list(tMark)) {
        if (m.s('attendance') != 'Present') continue;
        by.putIfAbsent(m.s('examName'), () => []).add(m);
      }
      final rows = [for (final e in by.entries) [e.key, '${e.value.length}', '${e.value.where((m) => m.s('result') == 'Pass').length}', '${(e.value.where((m) => m.s('result') == 'Pass').length * 100 / e.value.length).toStringAsFixed(1)}%']];
      rows.sort((a, b) => a[0].compareTo(b[0]));
      return ReportTable(name, ['Exam', 'Appeared', 'Passed', 'Pass %'], rows, notes: [r.label]);
    case 'Subject-wise performance':
      final exams = {for (final e in await Store.list(tExam)) e.id: e};
      final by = <String, List<double>>{};
      for (final m in await Store.list(tMark)) {
        if (m.s('attendance') != 'Present' || m.s('percentage').isEmpty) continue;
        final sub = exams[m.s('examId')]?.s('subject') ?? '';
        by.putIfAbsent(sub.isEmpty ? '(no subject)' : sub, () => []).add(num_(m, 'percentage'));
      }
      final rows = [for (final e in by.entries) [e.key, '${e.value.length}', (e.value.reduce((a, b) => a + b) / e.value.length).toStringAsFixed(1), e.value.reduce((a, b) => a > b ? a : b).toStringAsFixed(1), e.value.reduce((a, b) => a < b ? a : b).toStringAsFixed(1)]];
      rows.sort((a, b) => a[0].compareTo(b[0]));
      return ReportTable(name, ['Subject', 'Candidates', 'Average %', 'Highest %', 'Lowest %'], rows, notes: [r.label]);
    case 'Seating plan':
      final rows = [for (final x in await Store.sorted(tSeat)) if (true) [x.s('no'), x.s('examName'), x.s('candidateName'), x.s('room'), x.s('seatNo')]];
      return ReportTable(name, ['Hall ticket', 'Exam', 'Candidate', 'Room', 'Seat'], rows, notes: []);
    case 'Invigilation roster':
      final rows = [for (final x in await Store.sorted(tDuty)) if (true) [x.s('examName'), x.s('room'), x.s('invigilator'), x.s('mobile')]];
      return ReportTable(name, ['Exam', 'Room', 'Invigilator', 'Mobile'], rows, notes: []);
    case 'Revaluation requests':
      final rows = [for (final x in await Store.sorted(tReval)) if (r.has(x.s('requestedOn'))) [d(x, 'requestedOn'), x.s('markName'), x.s('reason'), x.s('newMarks'), x.s('status')]];
      return ReportTable(name, ['Requested', 'Result', 'Reason', 'New marks', 'Status'], rows, notes: []);
  }
  return ReportTable(name, ['Report'], const [], notes: ['Unknown report']);
}
