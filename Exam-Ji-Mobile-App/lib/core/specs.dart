import 'package:flutter/material.dart';

import 'app_state.dart';
import 'db.dart';
import 'perms.dart';
import 'store.dart';
import 'util.dart';
import '../widgets.dart';

// ====================================================================== record types
const tUnit = 'unit'; // branch / department: the scope a person is assigned to
const tExam = 'exam';
const tCandidate = 'candidate';
const tSeat = 'seat';
const tDuty = 'duty';
const tMark = 'mark';
const tReval = 'reval';
const tQuestion = 'question';
const tAudit = 'audit';
const tSettings = 'settings';
const entityTypes = {tUnit, tExam, tCandidate, tSeat, tDuty, tMark, tReval, tQuestion, tAudit, tSettings};
/// Types where the newest write simply wins (no conflict dialog).
const lastWriterWinsTypes = {tAudit, tSettings};
/// Types that must reach a new device before the records that refer to them.
const syncFirstTypes = {tUnit, tExam, tCandidate};

// ====================================================================== field model
enum FT { text, multiline, number, money, date, time, choice, ref, multiref, flag, phone, email }

class Fld {
  final String key, label;
  final FT t;
  final List<String> opts;
  final String? ref; // record type this field points to
  final bool req;
  final String? hint;
  final String? def;
  const Fld(this.key, this.label, this.t, {this.opts = const [], this.ref, this.req = false, this.hint, this.def});
}

/// A one-tap workflow button on a record (Approve, Resolve, Check out ...): sets fields and saves.
class RecAction {
  final String label;
  final IconData icon;
  final Set<String>? roles; // null = anyone who may edit the record
  final bool Function(Rec) visible;
  final Map<String, dynamic> Function(Rec) apply;
  final String? confirm;
  const RecAction(this.label, this.icon, this.visible, this.apply, {this.roles, this.confirm});
}

/// Records of another type that point to this one (replies of a ticket, movements of an item ...), shown on the detail screen.
class ChildDef {
  final String type, refKey, label;
  const ChildDef(this.type, this.refKey, this.label);
}

typedef SpecBefore = Future<Map<String, dynamic>?> Function(Map<String, dynamic> data, Rec? existing);
typedef SpecAfter = Future<void> Function(Rec rec);

/// 0 = none, 1 = fine (green), 2 = soon (orange), 3 = overdue / expired (light red).
Color? alertTint(int level) => switch (level) { 3 => const Color(0xFFFFDADA), 2 => const Color(0xFFFFE8CC), 1 => const Color(0xFFDDF3E1), _ => null };
Color alertColor(int level) => switch (level) { 3 => const Color(0xFFE5484D), 2 => const Color(0xFFF08A24), _ => const Color(0xFF2EA66B) };

class Spec {
  final String type, title, plural;
  final IconData icon;
  final Color color;
  final List<Fld> fields;
  final String Function(Rec) titleOf;
  final String Function(Rec) subtitleOf;
  final String? statusKey; // field shown as a coloured chip
  final String? numberPrefix; // e.g. 'TKT' -> TKT-2026-001 in field `no`
  final String? dateKey; // used to sort
  final bool descending;
  final int Function(Rec)? alert; // colour coding of a row (see alertTint)
  final List<RecAction> actions;
  final List<ChildDef> children;
  final SpecBefore? beforeSave;
  final SpecAfter? afterSave;
  final int? alertRecent; // the Alerts screen only lists records of the last N days (history types)
  final String? privType; // (not used by the generated apps)
  final List<Fld> privFields;
  const Spec({
    required this.type, required this.title, required this.plural, required this.icon, required this.color, required this.fields,
    required this.titleOf, required this.subtitleOf, this.statusKey, this.numberPrefix, this.dateKey, this.descending = false,
    this.alert, this.actions = const [], this.children = const [], this.beforeSave, this.afterSave, this.alertRecent, this.privType, this.privFields = const [],
  });

  Fld? field(String k) {
    for (final f in [...fields, ...privFields]) {
      if (f.key == k) return f;
    }
    return null;
  }
}

String _s(Rec r, String k) => r.s(k);

/// 1234567.5 -> "12,34,567.50" (Indian digit grouping).
String money(num v) {
  final neg = v < 0;
  final parts = v.abs().toStringAsFixed(2).split('.');
  var i = parts[0];
  if (i.length > 3) {
    final last3 = i.substring(i.length - 3);
    var rest = i.substring(0, i.length - 3);
    final g = <String>[];
    while (rest.length > 2) {
      g.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) g.insert(0, rest);
    i = '${g.join(',')},$last3';
  }
  return '${neg ? '-' : ''}$i.${parts[1]}';
}

/// Colour of a status chip.
Color statusColor(String s) {
  const green = {'Active', 'Approved', 'Completed', 'Resolved', 'Closed', 'Done', 'Present', 'Received', 'Valid', 'Delivered', 'Paid', 'Available', 'Verified', 'Passed', 'Fixed'};
  const orange = {'Pending', 'Planned', 'Requested', 'Submitted', 'New', 'Open', 'In progress', 'In Progress', 'On hold', 'On Hold', 'Assigned', 'Waiting', 'Late', 'Half day', 'Draft', 'Scheduled', 'Due soon', 'Low stock'};
  const red = {'Rejected', 'Cancelled', 'Inactive', 'Absent', 'Overdue', 'Expired', 'Breached', 'Urgent', 'Failed', 'Out of stock', 'Suspended'};
  if (green.contains(s)) return const Color(0xFF2E9E5B);
  if (orange.contains(s)) return const Color(0xFFE08A00);
  if (red.contains(s)) return const Color(0xFFD64545);
  return const Color(0xFF3F7FEA);
}

double num_(Rec r, String k) => double.tryParse(r.s(k)) ?? 0;
String _joinNonEmpty(Iterable<String> a, [String sep = ' · ']) => a.where((x) => x.trim().isNotEmpty).join(sep);
int daysTo(String? date) {
  final d = parseDate(date);
  return d == null ? 99999 : d.difference(today()).inDays;
}
/// Light red when the date has passed, orange when it is within [soon] days, green otherwise (0 when there is no date).
int dateAlert(String? date, [int soon = 10]) {
  if (date == null || date.isEmpty) return 0;
  final n = daysTo(date);
  return n < 0 ? 3 : (n <= soon ? 2 : 1);
}

// ====================================================================== choices
const examStatuses = ['Scheduled', 'Held', 'Published', 'Cancelled'];
const yesNo = ['Yes', 'No'];
const feeStatuses = ['Paid', 'Pending'];
const markStatuses = ['Present', 'Absent', 'Malpractice'];
const revalStatuses = ['Requested', 'Accepted', 'Rejected', 'Done'];
const levels = ['Easy', 'Medium', 'Hard'];

final specUnit = Spec(
  type: tUnit, title: 'Centre', plural: 'Centres', icon: Icons.apartment_rounded, color: const Color(0xFF8B6CF0),
  fields: const [
    Fld('name', 'Name', FT.text, req: true),
    Fld('code', 'Code', FT.text),
    Fld('address', 'Address / location', FT.multiline),
    Fld('head', 'Head / in-charge', FT.text),
  ],
  titleOf: (r) => _s(r, 'name'), subtitleOf: (r) => _joinNonEmpty([_s(r, 'code'), _s(r, 'head')]),
);

final specExam = Spec(
  type: tExam, title: 'Exam', plural: 'Exam schedule', icon: Icons.event_note_rounded, color: const Color(0xFF2F6AE0),
  fields: [
    Fld('name', 'Exam', FT.text, req: true),
    Fld('className', 'Class / programme', FT.text),
    Fld('subject', 'Subject', FT.text, req: true),
    Fld('date', 'Date', FT.date, req: true),
    Fld('startTime', 'Start time', FT.time),
    Fld('venue', 'Venue', FT.text),
    Fld('maxMarks', 'Maximum marks', FT.number, req: true, def: '100'),
    Fld('passMarks', 'Pass marks', FT.number, req: true, def: '35'),
    Fld('marksDue', 'Marks to be entered by', FT.date),
    Fld('status', 'Status', FT.choice, opts: examStatuses, def: 'Scheduled'),
    Fld('unitId', 'Centre', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('name'), r.s('subject')], ' - '),
  subtitleOf: (r) => _joinNonEmpty([r.s('className'), fmtDate(r.s('date')), r.s('venue'), r.s('status')]),
  statusKey: 'status',
  dateKey: 'date',
  alert: (r) => examAlert(r),
  afterSave: examAfter,
  actions: [
      RecAction('Mark as held', Icons.event_available_rounded, (r) => r.s('status') == 'Scheduled', (r) => {'status': 'Held'}, roles: {'org_admin', 'controller'}, ),
      RecAction('Publish results', Icons.campaign_rounded, (r) => r.s('status') == 'Held', (r) => {'status': 'Published'}, roles: {'org_admin', 'controller'}, confirm: 'Publish the results? Students will see their marks.', ),
    ],
  children: [ChildDef(tSeat, 'examId', 'Hall tickets and seating'), ChildDef(tDuty, 'examId', 'Invigilation duty'), ChildDef(tMark, 'examId', 'Marks')],
);

final specCandidate = Spec(
  type: tCandidate, title: 'Candidate', plural: 'Candidates', icon: Icons.badge_rounded, color: const Color(0xFF2EA66B),
  fields: [
    Fld('rollNo', 'Roll number', FT.text, req: true),
    Fld('name', 'Name', FT.text, req: true),
    Fld('className', 'Class / programme', FT.text),
    Fld('mobile', 'Mobile (student logs in with this)', FT.phone),
    Fld('feeStatus', 'Exam fee', FT.choice, opts: feeStatuses, def: 'Pending'),
    Fld('unitId', 'Centre', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('rollNo'), r.s('name')]),
  subtitleOf: (r) => _joinNonEmpty([r.s('className'), 'fee ' + r.s('feeStatus').toLowerCase()]),
  alert: (r) => r.s('feeStatus') == 'Paid' ? 1 : 2,
  beforeSave: candidateBefore,
  children: [ChildDef(tSeat, 'candidateId', 'Hall tickets'), ChildDef(tMark, 'candidateId', 'Marks')],
);

final specSeat = Spec(
  type: tSeat, title: 'Hall ticket', plural: 'Hall tickets and seating', icon: Icons.event_seat_rounded, color: const Color(0xFFF08A24),
  fields: [
    Fld('examId', 'Exam', FT.ref, ref: tExam, req: true),
    Fld('candidateId', 'Candidate', FT.ref, ref: tCandidate, req: true),
    Fld('room', 'Room', FT.text),
    Fld('seatNo', 'Seat number', FT.text),
    Fld('unitId', 'Centre', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('no'), r.s('candidateName')], ' - '),
  subtitleOf: (r) => _joinNonEmpty([r.s('examName'), r.s('room'), r.s('seatNo').isEmpty ? '' : 'seat ${r.s('seatNo')}']),
  numberPrefix: 'HTK',
  beforeSave: seatBefore,
);

final specDuty = Spec(
  type: tDuty, title: 'Invigilation duty', plural: 'Invigilation roster', icon: Icons.assignment_ind_rounded, color: const Color(0xFF8B6CF0),
  fields: [
    Fld('examId', 'Exam', FT.ref, ref: tExam, req: true),
    Fld('room', 'Room', FT.text, req: true),
    Fld('invigilator', 'Invigilator', FT.text, req: true),
    Fld('mobile', 'Invigilator mobile', FT.phone),
    Fld('unitId', 'Centre', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('examName'), r.s('room')], ' - '),
  subtitleOf: (r) => _joinNonEmpty([r.s('invigilator'), r.s('mobile')]),
  beforeSave: dutyBefore,
);

final specMark = Spec(
  type: tMark, title: 'Marks entry', plural: 'Marks and results', icon: Icons.grading_rounded, color: const Color(0xFFE5484D),
  fields: [
    Fld('examId', 'Exam', FT.ref, ref: tExam, req: true),
    Fld('candidateId', 'Candidate', FT.ref, ref: tCandidate, req: true),
    Fld('attendance', 'Attendance', FT.choice, opts: markStatuses, def: 'Present'),
    Fld('marks', 'Marks', FT.number),
    Fld('percentage', 'Percentage', FT.number, hint: 'Worked out for you'),
    Fld('grade', 'Grade', FT.text, hint: 'Worked out for you'),
    Fld('result', 'Result', FT.text, hint: 'Worked out for you'),
    Fld('rank', 'Rank', FT.number, hint: 'Worked out for you'),
    Fld('remarks', 'Remarks', FT.text),
    Fld('unitId', 'Centre', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('candidateName'), r.s('examName')], ' - '),
  subtitleOf: (r) => _joinNonEmpty([r.s('attendance') == 'Present' ? '${r.s('marks')}/${r.s('maxMarks')}' : r.s('attendance'), r.s('grade'), r.s('result'), r.s('rank').isEmpty ? '' : 'rank ${r.s('rank')}']),
  alert: (r) => r.s('result') == 'Fail' || r.s('attendance') == 'Malpractice' ? 3 : (r.s('result') == 'Pass' ? 1 : 0),
  beforeSave: markBefore,
  afterSave: markAfter,
);

final specReval = Spec(
  type: tReval, title: 'Revaluation request', plural: 'Revaluation requests', icon: Icons.rate_review_rounded, color: const Color(0xFFF0668F),
  fields: [
    Fld('markId', 'Marks entry', FT.ref, ref: tMark, req: true, hint: 'Students: choose your result'),
    Fld('reason', 'Reason', FT.text, req: true),
    Fld('requestedOn', 'Requested on', FT.date),
    Fld('newMarks', 'Marks after revaluation', FT.number),
    Fld('status', 'Status', FT.choice, opts: revalStatuses, def: 'Requested'),
    Fld('unitId', 'Centre', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => r.s('markName'),
  subtitleOf: (r) => _joinNonEmpty([r.s('reason'), fmtDate(r.s('requestedOn')), r.s('status')]),
  statusKey: 'status',
  dateKey: 'requestedOn',
  descending: true,
  alert: (r) => r.s('status') == 'Requested' ? 2 : (r.s('status') == 'Rejected' ? 0 : 1),
  beforeSave: revalBefore,
  afterSave: revalAfter,
  actions: [
      RecAction('Accept', Icons.thumb_up_alt_outlined, (r) => r.s('status') == 'Requested', (r) => {'status': 'Accepted'}, roles: {'org_admin', 'controller'}, ),
      RecAction('Reject', Icons.thumb_down_alt_outlined, (r) => r.s('status') == 'Requested', (r) => {'status': 'Rejected'}, roles: {'org_admin', 'controller'}, confirm: 'Reject this request?', ),
    ],
);

final specQuestion = Spec(
  type: tQuestion, title: 'Question', plural: 'Question bank', icon: Icons.quiz_rounded, color: const Color(0xFF2F6AE0),
  fields: [
    Fld('subject', 'Subject', FT.text, req: true),
    Fld('topic', 'Topic', FT.text),
    Fld('level', 'Difficulty', FT.choice, opts: levels, def: 'Medium'),
    Fld('marks', 'Marks', FT.number),
    Fld('text', 'Question', FT.multiline, req: true),
    Fld('answer', 'Answer / key', FT.multiline),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('subject'), r.s('topic')], ' - '),
  subtitleOf: (r) => _joinNonEmpty([r.s('level'), r.s('marks').isEmpty ? '' : '${r.s('marks')} marks', r.s('text')]),
  
);

final Map<String, Spec> specs = {
  tUnit: specUnit,
  tExam: specExam,
  tCandidate: specCandidate,
  tSeat: specSeat,
  tDuty: specDuty,
  tMark: specMark,
  tReval: specReval,
  tQuestion: specQuestion,
};

/// Choices a person may pick (approvals can only be given by the right roles; the spreadsheet script refuses them from anyone else).
List<String> domainOptions(Spec spec, Fld f, Map<String, dynamic> v) {
  if (spec.type == tExam && f.key == 'status' && !Perms.hasAny({'org_admin', 'controller'})) return [for (final o in f.opts) if (o != 'Published') o];
  if (spec.type == tReval && f.key == 'status' && !Perms.hasAny({'org_admin', 'controller'})) return [for (final o in f.opts) if (o != 'Accepted') o];
  if (spec.type == tReval && f.key == 'status' && !Perms.hasAny({'org_admin', 'controller'})) return [for (final o in f.opts) if (o != 'Done') o];
  return f.opts;
}

/// Called when a field changes in a form (dependent choices).
void domainOnChange(Spec spec, String key, Map<String, dynamic> v) {
}


// ====================================================================== examination rules
void _say(String m) {
  final c = navKey.currentContext;
  if (c != null) toast(c, m);
}

/// Light red = date / marks deadline passed and not done, orange = exam within 7 days, green = published.
int examAlert(Rec r) {
  final s = r.s('status');
  if (s == 'Published') return 1;
  if (s == 'Cancelled') return 0;
  if (s == 'Held') return r.s('marksDue').isNotEmpty && daysTo(r.s('marksDue')) < 0 ? 3 : 2;
  return dateAlert(r.s('date'), 7);
}

String grade(double pct) => pct >= 90 ? 'A+' : pct >= 80 ? 'A' : pct >= 70 ? 'B+' : pct >= 60 ? 'B' : pct >= 50 ? 'C' : pct >= 35 ? 'D' : 'F';

Future<Map<String, dynamic>?> candidateBefore(Map<String, dynamic> data, Rec? existing) async {
  data['mobile'] = normMobile('${data['mobile'] ?? ''}');
  final dup = (await Store.list(tCandidate)).where((x) => x.id != existing?.id && x.s('rollNo').toLowerCase() == '${data['rollNo']}'.toLowerCase());
  if (dup.isNotEmpty) {
    _say('Roll number ${data['rollNo']} is already used.');
    return null;
  }
  return data;
}

Future<Map<String, dynamic>?> seatBefore(Map<String, dynamic> data, Rec? existing) async {
  final c = await Store.get('${data['candidateId'] ?? ''}');
  final e = await Store.get('${data['examId'] ?? ''}');
  data['mobile'] = c?.s('mobile') ?? '';
  data['unitId'] = e?.s('unitId') ?? c?.s('unitId') ?? '';
  if (c != null && c.s('feeStatus') != 'Paid') {
    _say('${c.s('name')} has not paid the exam fee. A hall ticket cannot be issued.');
    return null;
  }
  final all = await Store.list(tSeat);
  if (existing == null && all.any((x) => x.s('examId') == '${data['examId']}' && x.s('candidateId') == '${data['candidateId']}')) {
    _say('This candidate already has a hall ticket for this exam.');
    return null;
  }
  final seat = '${data['seatNo'] ?? ''}'.trim();
  if (seat.isNotEmpty && all.any((x) => x.id != existing?.id && x.s('examId') == '${data['examId']}' && x.s('room').toLowerCase() == '${data['room'] ?? ''}'.toLowerCase() && x.s('seatNo').toLowerCase() == seat.toLowerCase())) {
    _say('Seat $seat in ${data['room']} is already given to someone else.');
    return null;
  }
  return data;
}

Future<Map<String, dynamic>?> dutyBefore(Map<String, dynamic> data, Rec? existing) async {
  final e = await Store.get('${data['examId'] ?? ''}');
  data['unitId'] = e?.s('unitId') ?? '';
  data['mobile'] = normMobile('${data['mobile'] ?? ''}');
  if (e != null) {
    final clash = (await Store.list(tDuty)).where((x) => x.id != existing?.id && x.s('invigilator').toLowerCase() == '${data['invigilator']}'.toLowerCase() &&
        x.s('examId') != e.id).toList();
    for (final x in clash) {
      final other = await Store.get(x.s('examId'));
      if (other != null && other.s('date') == e.s('date') && other.s('startTime') == e.s('startTime')) {
        _say('${data['invigilator']} is already on duty at the same time (${other.s('name')}).');
        return null;
      }
    }
  }
  return data;
}

Future<Map<String, dynamic>?> markBefore(Map<String, dynamic> data, Rec? existing) async {
  final e = await Store.get('${data['examId'] ?? ''}');
  final c = await Store.get('${data['candidateId'] ?? ''}');
  final published = e?.s('status') == 'Published';
  data['mobile'] = published ? (c?.s('mobile') ?? '') : '';
  data['published'] = published ? 'Yes' : '';
  data['unitId'] = e?.s('unitId') ?? c?.s('unitId') ?? '';
  final max = double.tryParse(e?.s('maxMarks') ?? '') ?? 100;
  final pass = double.tryParse(e?.s('passMarks') ?? '') ?? 35;
  data['maxMarks'] = max;
  data['passMarks'] = pass;
  if (existing == null && (await Store.list(tMark)).any((x) => x.s('examId') == '${data['examId']}' && x.s('candidateId') == '${data['candidateId']}')) {
    _say('Marks of this candidate are already entered for this exam. Edit that entry.');
    return null;
  }
  if (e != null && e.s('status') == 'Published' && existing != null && existing.s('published') == 'Yes' && '${data['marks']}' != existing.s('marks')) {
    _say('Results are published. Marks change only through a revaluation.');
    return null;
  }
  final att = '${data['attendance'] ?? 'Present'}';
  if (att == 'Present') {
    final m = double.tryParse('${data['marks'] ?? ''}');
    if (m == null) {
      _say('Enter the marks.');
      return null;
    }
    if (m < 0 || m > max) {
      _say('Marks must be between 0 and ${max.toStringAsFixed(0)}.');
      return null;
    }
    final pct = double.parse((m * 100 / max).toStringAsFixed(1));
    data['percentage'] = pct;
    data['grade'] = grade(pct);
    data['result'] = m >= pass ? 'Pass' : 'Fail';
  } else {
    data['marks'] = '';
    data['percentage'] = '';
    data['grade'] = '';
    data['result'] = att == 'Malpractice' ? 'Withheld' : 'Absent';
    data['rank'] = '';
  }
  return data;
}

Future<void> _rankExam(String examId) async {
  final all = (await Store.list(tMark)).where((x) => x.s('examId') == examId && x.s('attendance') == 'Present' && x.s('marks').isNotEmpty).toList();
  all.sort((a, b) => num_(b, 'marks').compareTo(num_(a, 'marks')));
  final ranks = <String, int>{};
  for (var i = 0; i < all.length; i++) {
    ranks[all[i].id] = i > 0 && num_(all[i], 'marks') == num_(all[i - 1], 'marks') ? ranks[all[i - 1].id]! : i + 1;
  }
  for (final x in all) {
    if (x.s('rank') != '${ranks[x.id]}') await Store.save(tMark, id: x.id, data: {...x.data, 'rank': ranks[x.id]}, audit: false);
  }
}

Future<void> markAfter(Rec r) => _rankExam(r.s('examId'));

/// Publishing makes every result visible to its student (by setting the student's mobile on the marks entry).
Future<void> examAfter(Rec r) async {
  final pub = r.s('status') == 'Published';
  for (final m in (await Store.list(tMark)).where((x) => x.s('examId') == r.id)) {
    final c = await Store.get(m.s('candidateId'));
    final want = pub ? (c?.s('mobile') ?? '') : '';
    if (m.s('mobile') != want || (m.s('published') == 'Yes') != pub) {
      await Store.save(tMark, id: m.id, data: {...m.data, 'mobile': want, 'published': pub ? 'Yes' : ''}, audit: false);
    }
  }
}

Future<Map<String, dynamic>?> revalBefore(Map<String, dynamic> data, Rec? existing) async {
  final m = await Store.get('${data['markId'] ?? ''}');
  if (m == null) {
    _say('Choose the marks entry.');
    return null;
  }
  data['mobile'] = m.s('mobile');
  data['unitId'] = m.s('unitId');
  if ('${data['requestedOn'] ?? ''}'.isEmpty) data['requestedOn'] = dateStr(today());
  if (existing == null) {
    if (m.s('published') != 'Yes') {
      _say('Revaluation can be asked only after the result is published.');
      return null;
    }
    if ((await Store.list(tReval)).any((x) => x.s('markId') == m.id && x.s('status') != 'Rejected')) {
      _say('A revaluation request already exists for this result.');
      return null;
    }
  }
  final nm = double.tryParse('${data['newMarks'] ?? ''}');
  final max = double.tryParse(m.s('maxMarks')) ?? 100;
  if (nm != null && (nm < 0 || nm > max)) {
    _say('Marks must be between 0 and ${max.toStringAsFixed(0)}.');
    return null;
  }
  if (nm != null && '${data['status']}' == 'Accepted') data['status'] = 'Done';
  return data;
}

/// A revaluation with new marks updates the result and the ranks.
Future<void> revalAfter(Rec r) async {
  if (r.s('status') != 'Done' || r.s('newMarks').isEmpty) return;
  final m = await Store.get(r.s('markId'));
  if (m == null || m.s('marks') == r.s('newMarks')) return;
  final max = num_(m, 'maxMarks') == 0 ? 100 : num_(m, 'maxMarks');
  final nm = num_(r, 'newMarks');
  final pct = double.parse((nm * 100 / max).toStringAsFixed(1));
  await Store.save(tMark, id: m.id, data: {...m.data, 'marks': nm, 'percentage': pct, 'grade': grade(pct), 'result': nm >= num_(m, 'passMarks') ? 'Pass' : 'Fail', 'remarks': 'Revalued'},
      summary: 'Revaluation: ${r.s('markName')}');
  await _rankExam(m.s('examId'));
}
