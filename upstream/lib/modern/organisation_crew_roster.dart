import 'package:flutter/material.dart';
import 'package:lcs_new_age/modern/journal_shortcuts.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';

/// Detached display facts prepared by the journal, without gameplay authority.
@immutable
class OrganisationCrewMemberData {
  const OrganisationCrewMemberData({
    required this.personId,
    required this.name,
    required this.selected,
    required this.orderDescription,
    required this.location,
    required this.clothingSummary,
    required this.clothingWarning,
    required this.skillSummary,
    required this.weaponSummary,
    required this.hasAssignment,
    this.numberKey,
    this.injury,
  });

  final int personId;
  final String name;
  final bool selected;
  final String orderDescription;
  final String location;
  final String clothingSummary;
  final bool clothingWarning;
  final String skillSummary;
  final String weaponSummary;
  final bool hasAssignment;
  final String? numberKey;
  final ({String label, String details, bool urgent})? injury;
}

/// Roster layout and allocation affordances. The journal supplies live drop
/// eligibility and callbacks; the view never decides who can join a squad.
class OrganisationCrewRosterView extends StatelessWidget {
  const OrganisationCrewRosterView({
    super.key,
    required this.title,
    required this.rows,
    required this.showDone,
    required this.canAcceptPerson,
    required this.onTransfer,
    this.hint,
    this.onDone,
    this.showReorder = false,
    this.onReorder,
    this.onChooseTask,
    this.taskActor,
  });

  final String title;
  final List<OrganisationCrewMemberView> rows;
  final bool showDone;
  final bool Function(int personId) canAcceptPerson;
  final ValueChanged<int> onTransfer;
  final String? hint;
  final VoidCallback? onDone;
  final bool showReorder;
  final VoidCallback? onReorder;
  final VoidCallback? onChooseTask;
  final String? taskActor;

  @override
  Widget build(BuildContext context) => DragTarget<int>(
    onWillAcceptWithDetails: (details) => canAcceptPerson(details.data),
    onAcceptWithDetails: (details) => onTransfer(details.data),
    builder: (context, candidates, rejected) => LayoutBuilder(
      builder: (context, bounds) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: JournalPalette.title.copyWith(fontSize: 17),
                ),
              ),
              if (showDone)
                TextButton(onPressed: onDone, child: const Text('Done')),
              if (showReorder &&
                  bounds.maxHeight >= 112 &&
                  bounds.maxWidth >= 230)
                Tooltip(
                  message:
                      'Change squad order and who leads. At headquarters: O.',
                  child: TextButton(
                    key: const ValueKey('journal-reorder-squad'),
                    onPressed: onReorder,
                    child: const Text('Reorder'),
                  ),
                ),
            ],
          ),
          const Divider(height: 7, thickness: 2, color: JournalPalette.ink),
          if (candidates.isNotEmpty)
            const Text(
              'Drop to add to this squad',
              style: JournalPalette.small,
            ),
          Expanded(
            child: rows.isEmpty
                ? const Center(child: Text('Choose crew from the pool.'))
                : ListView(
                    key: const ValueKey('journal-crew-list'),
                    children: rows,
                  ),
          ),
          if (onChooseTask != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: FilledButton.icon(
                key: ValueKey(
                  taskActor == null
                      ? 'journal-solo-orders'
                      : 'journal-assign-task',
                ),
                onPressed: onChooseTask,
                label: Text(
                  taskActor == null
                      ? 'Choose a daily task'
                      : bounds.maxWidth < 420 ||
                            MediaQuery.textScalerOf(context).scale(14) > 16 ||
                            taskActor!.length > 24
                      ? 'Assign task'
                      : 'Assign task to $taskActor',
                  semanticsLabel: taskActor == null
                      ? null
                      : 'Assign task to $taskActor',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward, size: 19),
              ),
            ),
          if (hint != null) Text(hint!, style: JournalPalette.small),
        ],
      ),
    ),
  );
}

/// A roster row's presentation. Selection, draft resets, source routing and
/// allocation all remain in the journal/controller callbacks.
class OrganisationCrewMemberView extends StatelessWidget {
  const OrganisationCrewMemberView({
    super.key,
    required this.data,
    required this.showingOrders,
    required this.stacked,
    required this.allocating,
    required this.juiceBadge,
    required this.onInspect,
    this.portrait,
    this.solo = false,
    this.onSelect,
    this.onRemove,
  });

  final OrganisationCrewMemberData data;
  final bool showingOrders;
  final bool stacked;
  final bool allocating;
  final Widget juiceBadge;
  final Widget? portrait;
  final bool solo;
  final VoidCallback onInspect;
  final VoidCallback? onSelect;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final phone = phoneLayout(context);
    final numberKey = data.numberKey;
    final injury = data.injury;
    final nameLabel = Text(
      data.name,
      key: ValueKey('journal-member-name:${data.personId}'),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: JournalPalette.body.copyWith(
        fontSize: 15,
        height: 1.2,
        fontWeight: FontWeight.w700,
      ),
    );
    final assignmentLabel = Tooltip(
      message:
          'Current order: ${data.orderDescription}\nLocation: ${data.location}\nStrongest skills: ${data.skillSummary}\nWeapon: ${data.weaponSummary}\nWearing: ${data.clothingSummary}',
      child: Text(
        data.orderDescription,
        key: ValueKey('journal-member-order:${data.personId}'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: JournalPalette.small.copyWith(
          fontSize: solo
              ? 16
              : phone
              ? 14
              : 12,
          height: solo ? 1.4 : 1.25,
          fontWeight: FontWeight.w700,
          color: solo
              ? JournalPalette.ink
              : data.hasAssignment
              ? JournalPalette.olive
              : JournalPalette.small.color,
        ),
      ),
    );

    final row = Material(
      color: Colors.transparent,
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        decoration: BoxDecoration(
          color: data.selected
              ? JournalPalette.selected.withValues(alpha: .56)
              : null,
          border: Border(
            left: BorderSide(
              color: data.selected
                  ? JournalPalette.binding
                  : Colors.transparent,
              width: 4,
            ),
            bottom: const BorderSide(color: JournalPalette.rule),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextButton(
                key: ValueKey('journal-member:${data.personId}'),
                onPressed: onSelect,
                style: TextButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  minimumSize: const Size(24, 24),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: const RoundedRectangleBorder(),
                ),
                child: Semantics(
                  label:
                      'Select crew ${data.name}\nCurrent order: ${data.orderDescription}\nLocation: ${data.location}\nStrongest skills: ${data.skillSummary}\nWeapon: ${data.weaponSummary}\nWearing: ${data.clothingSummary}${injury == null ? '' : '\nCondition: ${injury.details}'}',
                  excludeSemantics: true,
                  selected: data.selected,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (numberKey != null && !phone) ...[
                        JournalShortcutBadge(shortcut: numberKey),
                        const SizedBox(width: 5),
                      ],
                      if (portrait != null) ...[
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: portrait,
                        ),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!solo) nameLabel,
                            KeyedSubtree(
                              key: solo
                                  ? ValueKey(
                                      'journal-member-name:${data.personId}',
                                    )
                                  : null,
                              child: assignmentLabel,
                            ),
                            Text(
                              'Top skills: ${data.skillSummary}',
                              key: ValueKey(
                                'journal-member-skills:${data.personId}',
                              ),
                              style: JournalPalette.small.copyWith(
                                fontSize: solo || phone ? 14 : 12,
                                height: solo ? 1.35 : 1.25,
                              ),
                            ),
                            Wrap(
                              spacing: 10,
                              children: [
                                Text(
                                  'Weapon: ${data.weaponSummary}',
                                  key: ValueKey(
                                    'journal-member-weapon:${data.personId}',
                                  ),
                                  style: JournalPalette.small.copyWith(
                                    fontSize: solo || phone ? 14 : 12,
                                    height: solo ? 1.35 : 1.25,
                                  ),
                                ),
                                Tooltip(
                                  message: 'Wearing: ${data.clothingSummary}',
                                  child: Text(
                                    'Clothes: ${data.clothingSummary}',
                                    key: ValueKey(
                                      'journal-member-clothing:${data.personId}',
                                    ),
                                    style: JournalPalette.small.copyWith(
                                      fontSize: solo || phone ? 14 : 12,
                                      height: solo ? 1.35 : 1.25,
                                      color: data.clothingWarning
                                          ? JournalPalette.danger
                                          : JournalPalette.small.color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (injury != null)
                              Tooltip(
                                message: injury.details,
                                child: Row(
                                  key: ValueKey(
                                    'journal-member-injury:${data.personId}',
                                  ),
                                  children: [
                                    Icon(
                                      injury.label == 'Bleeding'
                                          ? Icons.bloodtype_outlined
                                          : Icons.healing,
                                      size: 12,
                                      color: injury.urgent
                                          ? JournalPalette.danger
                                          : JournalPalette.brassDark,
                                    ),
                                    const SizedBox(width: 3),
                                    Expanded(
                                      child: Text(
                                        injury.label,
                                        style: JournalPalette.small.copyWith(
                                          fontSize: 12,
                                          height: 1.25,
                                          fontWeight: FontWeight.w600,
                                          color: injury.urgent
                                              ? JournalPalette.danger
                                              : JournalPalette.brassDark,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (!solo && stacked) juiceBadge,
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (!solo && !stacked) juiceBadge,
            SizedBox(
              width: phone ? 44 : 26,
              height: phone ? 44 : 26,
              child: IconButton(
                key: ValueKey('hq-dossier:${data.personId}'),
                tooltip: 'Dossier: ${data.name}',
                onPressed: onInspect,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                style: IconButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  minimumSize: const Size(24, 24),
                ),
                icon: Icon(Icons.person_search, size: phone ? 21 : 16),
              ),
            ),
            if (allocating)
              SizedBox(
                width: phone ? 44 : 26,
                height: phone ? 44 : 26,
                child: IconButton(
                  key: ValueKey('journal-remove-member:${data.personId}'),
                  tooltip: 'Remove ${data.name} from this squad',
                  onPressed: onRemove,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(24, 24),
                  ),
                  icon: const Icon(Icons.remove_circle_outline, size: 16),
                ),
              ),
          ],
        ),
      ),
    );
    return allocating
        ? Draggable<int>(
            data: data.personId,
            feedback: Material(
              color: JournalPalette.selected,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(data.name, style: JournalPalette.body),
              ),
            ),
            childWhenDragging: Opacity(opacity: .4, child: row),
            child: row,
          )
        : row;
  }
}
