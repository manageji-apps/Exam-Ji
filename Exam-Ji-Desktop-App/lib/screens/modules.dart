import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/perms.dart';
import '../core/store.dart';
import '../core/util.dart';
import '../ui.dart';
import 'forms.dart';
import 'notifications_screen.dart';
import 'reports_screen.dart';
import 'users_screen.dart';
import 'backup_screen.dart';


/// One module of the app (a tile on the phone dashboard, an entry in the Windows sidebar).
class Module {
  final IconData icon;
  final String label;
  final Color color;
  final bool Function() visible;
  final Widget Function() build;
  final bool badge; // pending-approval badge
  const Module(this.icon, this.label, this.color, this.visible, this.build, {this.badge = false});
}

List<Module> allModules() => [
      Module(Icons.event_note_rounded, 'Exam schedule', const Color(0xFF2F6AE0), () => Perms.canRead(tExam), () => EntityListScreen(spec: specExam, prefill: {'status': 'Scheduled'})),
      Module(Icons.badge_rounded, 'Candidates', const Color(0xFF2EA66B), () => Perms.canRead(tCandidate), () => EntityListScreen(spec: specCandidate, prefill: {'feeStatus': 'Pending'})),
      Module(Icons.event_seat_rounded, 'Hall tickets', const Color(0xFFF08A24), () => Perms.canRead(tSeat), () => EntityListScreen(spec: specSeat)),
      Module(Icons.assignment_ind_rounded, 'Invigilation roster', const Color(0xFF8B6CF0), () => Perms.canRead(tDuty), () => EntityListScreen(spec: specDuty)),
      Module(Icons.grading_rounded, 'Marks and results', const Color(0xFFE5484D), () => Perms.canRead(tMark), () => EntityListScreen(spec: specMark, prefill: {'attendance': 'Present'})),
      Module(Icons.rate_review_rounded, 'Revaluation', const Color(0xFFF0668F), () => Perms.canRead(tReval), () => EntityListScreen(spec: specReval, prefill: {'requestedOn': dateStr(today()), 'status': 'Requested'})),
      Module(Icons.quiz_rounded, 'Question bank', const Color(0xFF2F6AE0), () => Perms.canRead(tQuestion), () => EntityListScreen(spec: specQuestion)),

      Module(Icons.apartment_rounded, 'Centres', const Color(0xFF8B6CF0), () => Perms.canRead(tUnit), () => EntityListScreen(spec: specUnit)),
      Module(Icons.notifications_active_rounded, 'Alerts', accentViolet, () => true, () => const NotificationsScreen()),
      Module(Icons.insights_rounded, 'Reports', accentSky, () => Perms.reports, () => const ReportsScreen()),
      Module(Icons.manage_accounts_rounded, 'Users', accentViolet, () => AppState.instance.isAdmin, () => const UsersScreen()),
      Module(Icons.how_to_reg_rounded, 'Approvals', accentPink, () => AppState.instance.isAdmin, () => const UsersScreen(), badge: true),
      Module(Icons.backup_rounded, 'Backup', accentGreen, () => true, () => const BackupScreen()),
    ];

List<Module> visibleModules() => [for (final m in allModules()) if (m.visible()) m];

/// "+" shortcuts. Only what this person's roles may add.
List<(IconData, String, Color, Widget Function())> quickAddItems() => [
      if (Perms.canWrite(tExam)) (Icons.event_note_rounded, 'Schedule an exam', const Color(0xFF2F6AE0), () => EntityEditScreen(spec: specExam, prefill: {'status': 'Scheduled'})),
      if (Perms.canWrite(tSeat)) (Icons.event_seat_rounded, 'Issue a hall ticket', const Color(0xFFF08A24), () => EntityEditScreen(spec: specSeat)),
      if (Perms.canWrite(tMark)) (Icons.grading_rounded, 'Enter marks', const Color(0xFFE5484D), () => EntityEditScreen(spec: specMark, prefill: {'attendance': 'Present'})),
      if (Perms.canWrite(tDuty)) (Icons.assignment_ind_rounded, 'Assign invigilator', const Color(0xFF8B6CF0), () => EntityEditScreen(spec: specDuty)),
      if (Perms.canWrite(tReval)) (Icons.rate_review_rounded, 'Revaluation request', const Color(0xFFF0668F), () => EntityEditScreen(spec: specReval, prefill: {'requestedOn': dateStr(today()), 'status': 'Requested'})),

    ];
