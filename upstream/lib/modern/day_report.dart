import 'package:flutter/material.dart';
import 'package:lcs_new_age/creature/skills.dart';
import 'package:lcs_new_age/gamestate/game_state.dart' as game;
import 'package:lcs_new_age/gamestate/time.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';
import 'package:lcs_new_age/modern/movement_daily_plan.dart';
import 'package:lcs_new_age/modern/personnel_directory.dart';

typedef _Member = ({
  String name,
  String status,
  int blood,
  int juice,
  List<int> skills,
  List<int> xp,
});

/// Snapshot the facts visible at a settled headquarters reader. No action,
/// campaign object or generated story is kept by the report.
class _Morning {
  _Morning()
    : date = game.date,
      funds = game.ledger.funds,
      people = {
        for (final person in game.pool)
          if (person.isLiberal && person.alive)
            person.id: (
              name: person.name,
              status: personnelStatus(person),
              blood: person.blood,
              juice: person.juice,
              skills: [for (final skill in Skill.values) person.skill(skill)],
              xp: [for (final skill in Skill.values) person.skillXP(skill)],
            ),
      },
      meetings = {
        for (final meeting in game.recruitmentSessions)
          meeting.recruit.id:
              '${meeting.recruiter.name} with ${meeting.recruit.name}',
      };
  final DateTime date;
  final int funds;
  final Map<int, _Member> people;
  final Map<int, String> meetings;
}

String _cash(int amount) =>
    '${amount < 0
        ? '−'
        : amount > 0
        ? '+'
        : ''}\$${amount.abs()}';

String _label(String name) {
  final words = name.replaceAllMapped(
    RegExp('[A-Z]'),
    (m) => ' ${m[0]!.toLowerCase()}',
  );
  return words[0].toUpperCase() + words.substring(1);
}

class DayReport {
  DayReport._(_Morning before, _Morning after)
    : date = before.date,
      opening = before.funds,
      closing = after.funds,
      available = game.pool.where(movementNeedsOrder).length,
      accounts = [
        for (final entry in game.ledger.dailyIncome.entries)
          if (entry.value != 0) (_label(entry.key.name), entry.value),
        for (final entry in game.ledger.dailyExpense.entries)
          if (entry.value != 0) (_label(entry.key.name), -entry.value),
      ],
      changes = [
        for (final old in before.people.entries)
          if (!after.people.containsKey(old.key))
            '${old.value.name} · ${game.pool.any((p) => p.id == old.key && !p.alive) ? 'Deceased' : 'Left the roster'}',
        for (final entry in after.people.entries)
          if (before.people[entry.key] case final previous?)
            ..._differences(previous, entry.value)
          else
            '${entry.value.name} · Joined the roster',
        for (final meeting in after.meetings.entries)
          if (!before.meetings.containsKey(meeting.key))
            'New meeting · ${meeting.value}',
      ];

  final DateTime date;
  final int opening, closing, available;
  final List<(String, int)> accounts;
  final List<String> changes;
  int get net => closing - opening;
  String get day => '${date.day} ${getMonthShort(date.month)}';

  static Iterable<String> _differences(_Member a, _Member b) sync* {
    final details = [
      if (a.status != b.status) '${a.status} → ${b.status}',
      if (a.blood != b.blood) 'Blood ${a.blood} → ${b.blood}',
      if (a.juice != b.juice) 'Juice ${a.juice} → ${b.juice}',
      for (final skill in Skill.values)
        if (b.skills[skill.index] != a.skills[skill.index])
          '${skill.displayName} ${a.skills[skill.index]} → ${b.skills[skill.index]}'
        else if (b.xp[skill.index] > a.xp[skill.index])
          '${skill.displayName} +${b.xp[skill.index] - a.xp[skill.index]} XP',
    ];
    if (details.isNotEmpty) yield '${b.name} · ${details.join(' · ')}';
  }
}

/// Session-local. Never infer a day's activity from a loaded save or a jump
/// across several days. Revisiting HQ updates the baseline, not the report.
class DayHistory {
  _Morning? _baseline;
  int? _campaign;
  DayReport? latest;
  bool dismissed = false;

  void reset() {
    _baseline = null;
    latest = null;
    dismissed = false;
  }

  void observeHeadquarters() {
    final id = game.gameState.uniqueGameId;
    if (_campaign != id) reset();
    _campaign = id;
    final before = _baseline;
    final now = _Morning();
    if (before != null && !DateUtils.isSameDay(before.date, now.date)) {
      latest = DateUtils.isSameDay(nextCampaignDay(before.date), now.date)
          ? DayReport._(before, now)
          : null;
      dismissed = false;
    }
    _baseline = now;
  }
}

class DayReportStrip extends StatefulWidget {
  const DayReportStrip({
    super.key,
    required this.history,
    this.archive = false,
    this.onPlan,
  });
  final DayHistory history;
  final bool archive;
  final VoidCallback? onPlan;

  @override
  State<DayReportStrip> createState() => _DayReportStripState();
}

class _DayReportStripState extends State<DayReportStrip> {
  @override
  Widget build(BuildContext context) {
    final report = widget.history.latest;
    if (report == null || (widget.history.dismissed && !widget.archive)) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      height: 44,
      child: Material(
        color: JournalPalette.selected,
        child: Row(
          children: [
            Expanded(
              child: TextButton.icon(
                key: const ValueKey('open-day-report'),
                style: TextButton.styleFrom(
                  foregroundColor: JournalPalette.ink,
                  alignment: Alignment.centerLeft,
                ),
                onPressed: () async {
                  final openPlan = await showDialog<bool>(
                    context: context,
                    builder: (_) =>
                        _ReportDialog(report, canPlan: widget.onPlan != null),
                  );
                  if (mounted &&
                      openPlan == true &&
                      identical(widget.history.latest, report)) {
                    widget.onPlan?.call();
                  }
                },
                icon: const Icon(Icons.newspaper, size: 20),
                label: Text(
                  'Day report  ·  ${report.day}  ·  Cash change ${_cash(report.net)}'
                  '${report.changes.isEmpty ? '' : '  ·  ${report.changes.length} crew update${report.changes.length == 1 ? '' : 's'}'}'
                  '     Details →',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: JournalPalette.body.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            if (!widget.archive)
              IconButton(
                tooltip: 'Dismiss until tomorrow. Reopen in Reports.',
                onPressed: () =>
                    setState(() => widget.history.dismissed = true),
                icon: const Icon(Icons.close, size: 18),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReportDialog extends StatelessWidget {
  const _ReportDialog(this.report, {required this.canPlan});
  final bool canPlan;
  final DayReport report;

  @override
  Widget build(BuildContext context) {
    final remainder =
        report.net - report.accounts.fold<int>(0, (sum, row) => sum + row.$2);
    return AlertDialog(
      key: const ValueKey('day-report'),
      title: Text('Day report · ${report.day} ${report.date.year}'),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Cash change ${_cash(report.net)}',
                style: JournalPalette.title.copyWith(
                  color: report.net < 0
                      ? JournalPalette.danger
                      : JournalPalette.ink,
                ),
              ),
              Text('\$${report.opening} before  →  \$${report.closing} after'),
              const Divider(
                height: 24,
                thickness: 2,
                color: JournalPalette.ink,
              ),
              for (final line in [
                ...report.accounts,
                if (remainder != 0) ('Other cash changes', remainder),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(child: Text(line.$1)),
                      Text(
                        _cash(line.$2),
                        style: JournalPalette.body.copyWith(
                          color: line.$2 < 0
                              ? JournalPalette.danger
                              : JournalPalette.olive,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              if (report.accounts.isEmpty && remainder == 0)
                const Text('No income or expenses recorded.'),
              const SizedBox(height: 18),
              const Text('Crew', style: JournalPalette.heading),
              const Divider(height: 16),
              for (final update in report.changes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(update),
                ),
              if (report.changes.isEmpty)
                const Text('No roster, health, Juice or skill updates.'),
              const SizedBox(height: 12),
              Text(
                report.available == 0
                    ? 'Review standing orders in Daily plan.'
                    : '${report.available} laying low at daybreak. Open Daily plan to assign work or let them rest.',
                style: JournalPalette.small,
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (canPlan)
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.assignment_outlined),
            label: const Text('Daily plan'),
          ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Back'),
        ),
      ],
    );
  }
}
