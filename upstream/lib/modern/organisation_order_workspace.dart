import 'package:flutter/material.dart';
import 'package:lcs_new_age/basemode/activities.dart';
import 'package:lcs_new_age/modern/journal_order_icon.dart';
import 'package:lcs_new_age/modern/journal_shortcuts.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';

/// Presentation of the task browser and its retained optional map pane.
/// The journal supplies already-filtered choices and owns all navigation.
class OrganisationOrderWorkspace extends StatelessWidget {
  const OrganisationOrderWorkspace({
    super.key,
    required this.heading,
    required this.showMap,
    required this.categories,
    required this.taskStorageId,
    required this.taskScrollController,
    required this.tasks,
    required this.emptyMessage,
    required this.map,
    this.onToggleMap,
    this.leadingTask,
    this.search,
  });

  final String heading;
  final bool showMap;
  final List<OrganisationOrderCategoryView> categories;
  final String taskStorageId;
  final ScrollController taskScrollController;
  final List<Widget> tasks;
  final String emptyMessage;
  final Widget map;
  final VoidCallback? onToggleMap;
  final Widget? leadingTask;
  final Widget? search;

  @override
  Widget build(BuildContext context) {
    final phone = phoneLayout(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (phone && !showMap && search != null)
              Expanded(child: search!)
            else
              Expanded(
                child: Text(
                  heading,
                  key: const ValueKey('journal-orders-heading'),
                  style: JournalPalette.title,
                ),
              ),
            if (onToggleMap != null)
              TextButton.icon(
                key: const ValueKey('journal-orders-map-toggle'),
                onPressed: onToggleMap,
                icon: Icon(showMap ? Icons.list : Icons.map_outlined, size: 17),
                label: Text(showMap ? 'Tasks' : 'Map'),
              ),
          ],
        ),
        Expanded(
          key: const ValueKey('journal-order-workspace'),
          child: IndexedStack(
            index: showMap ? 1 : 0,
            sizing: StackFit.expand,
            children: [
              ExcludeFocus(
                excluding: showMap,
                // Task-only headings keep their height while this pane is
                // hidden, so map browsing cannot clamp the task scroll offset.
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Divider(
                      height: 6,
                      thickness: 2,
                      color: JournalPalette.ink,
                    ),
                    if (!phone)
                      const Padding(
                        padding: EdgeInsets.only(top: 4, bottom: 9),
                        child: Text(
                          'Click a task to review it first. Its shortcut assigns it immediately.',
                          key: ValueKey('journal-orders-keyboard-help'),
                          style: JournalPalette.small,
                        ),
                      ),
                    if (!phone) ?search,
                    if (categories.length > 1)
                      if (phone)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          primary: false,
                          child: Row(spacing: 6, children: categories),
                        )
                      else
                        Wrap(spacing: 5, runSpacing: 4, children: categories),
                    if (categories.length > 1) const SizedBox(height: 6),
                    Expanded(
                      child: tasks.isNotEmpty || leadingTask != null
                          ? ListView(
                              key: PageStorageKey(taskStorageId),
                              controller: taskScrollController,
                              padding: EdgeInsets.zero,
                              children: [?leadingTask, ...tasks],
                            )
                          : Center(
                              child: Text(
                                emptyMessage,
                                style: JournalPalette.small,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              ExcludeFocus(
                excluding: !showMap,
                child: KeyedSubtree(
                  key: const ValueKey('journal-order-map'),
                  child: map,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A source category's display values, with navigation supplied by the journal.
class OrganisationOrderCategoryView extends StatelessWidget {
  const OrganisationOrderCategoryView({
    super.key,
    required this.label,
    required this.shortcut,
    required this.selected,
    this.onSelect,
  });

  final String label;
  final String shortcut;
  final bool selected;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onSelect,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      minimumSize: Size(44, phoneLayout(context) ? 44 : 32),
      backgroundColor: selected ? JournalPalette.ink : JournalPalette.page,
    ),
    child: Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        JournalShortcutBadge(shortcut: shortcut, primary: selected),
        Text(
          label,
          style: JournalPalette.small.copyWith(
            fontWeight: FontWeight.w700,
            color: selected ? JournalPalette.card : JournalPalette.ink,
          ),
        ),
      ],
    ),
  );
}

/// One task's precomputed mechanics and assignment/preparation presentation.
/// Source availability controls its appearance; a null callback also disables
/// a cached but otherwise available choice while the journal is navigating.
class OrganisationOrderTaskView extends StatelessWidget {
  const OrganisationOrderTaskView({
    super.key,
    required this.taskId,
    required this.type,
    required this.label,
    required this.shortcut,
    required this.enabled,
    required this.selected,
    required this.prepared,
    required this.summary,
    required this.factors,
    required this.cost,
    required this.unavailableReason,
    required this.compact,
    required this.showGuidance,
    required this.onDetails,
    this.onPrepare,
    this.categoryLabel,
  });

  final String? taskId;
  final ActivityType type;
  final String label;
  final String shortcut;
  final bool enabled;
  final bool selected;
  final bool prepared;
  final String summary;
  final String factors;
  final String cost;
  final String? unavailableReason;
  final bool compact;
  final bool showGuidance;
  final VoidCallback? onPrepare;
  final VoidCallback? onDetails;

  /// Search results open another source category; its keys are not active yet.
  final String? categoryLabel;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? JournalPalette.selected.withValues(alpha: .56) : null,
        border: Border(
          left: BorderSide(
            color: selected ? JournalPalette.binding : Colors.transparent,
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
              key: ValueKey('journal-activity:$taskId'),
              onPressed: onPrepare,
              style: TextButton.styleFrom(
                padding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: compact ? 6 : 10,
                ),
                minimumSize: const Size(48, 48),
                shape: const RoundedRectangleBorder(),
              ),
              child: Semantics(
                label:
                    'Prepare $label${categoryLabel == null ? ' · Assign immediately with ${journalShortcutSpokenLabel(shortcut)}' : ' · $categoryLabel'}${selected
                        ? prepared
                              ? ' · Prepared, awaiting confirmation'
                              : ' · Currently assigned'
                        : ''}${!enabled ? ' · Unavailable${unavailableReason == null ? '' : ': $unavailableReason'}' : ''}',
                selected: selected,
                excludeSemantics: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!compact) ...[
                      JournalOrderIcon(type: type, size: 36),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  label,
                                  style: JournalPalette.heading.copyWith(
                                    fontSize: 16,
                                    height: 1.25,
                                    color: enabled
                                        ? JournalPalette.ink
                                        : JournalPalette.muted,
                                  ),
                                ),
                              ),
                              if (categoryLabel == null &&
                                  !phoneLayout(context)) ...[
                                const SizedBox(width: 8),
                                JournalShortcutBadge(shortcut: shortcut),
                              ],
                            ],
                          ),
                          if (categoryLabel != null)
                            Text(categoryLabel!, style: JournalPalette.small),
                          if (selected)
                            Text(
                              prepared ? 'Prepared' : 'Currently assigned',
                              style: JournalPalette.small.copyWith(
                                fontWeight: FontWeight.w700,
                                color: prepared
                                    ? JournalPalette.binding
                                    : JournalPalette.olive,
                              ),
                            ),
                          if (factors.isNotEmpty)
                            Text('Uses: $factors', style: JournalPalette.small),
                          if (cost.isNotEmpty && cost != 'No activity fee')
                            Text('Cost: $cost', style: JournalPalette.small),
                          if (showGuidance && selected)
                            Text(summary, style: JournalPalette.small),
                          if (!enabled)
                            Text(
                              unavailableReason == null
                                  ? 'Unavailable'
                                  : 'Unavailable: $unavailableReason',
                              style: JournalPalette.small.copyWith(
                                color: JournalPalette.danger,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Tooltip(
            message: 'Details for $label',
            excludeFromSemantics: true,
            child: IconButton(
              key: ValueKey('journal-activity-details:$taskId'),
              onPressed: onDetails,
              style: IconButton.styleFrom(
                foregroundColor: JournalPalette.ink,
                minimumSize: const Size(48, 48),
              ),
              icon: Icon(
                Icons.info_outline,
                semanticLabel: 'Details for $label',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
