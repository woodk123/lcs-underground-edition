import 'package:flutter/material.dart';
import 'package:lcs_new_age/creature/creature.dart';
import 'package:lcs_new_age/modern/crew_portrait.dart';
import 'package:lcs_new_age/modern/journal_preferences.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';
import 'package:lcs_new_age/modern/juice_indicator.dart';
import 'package:lcs_new_age/politics/alignment.dart' as politics;

enum PersonnelFilter {
  all,
  active,
  availableOutsideSquads,
  hospital,
  custody,
  sleepers,
  away,
  hostages,
  dead,
}

enum PersonnelSort { name, status, location, juice }

/// Local reading preferences. None of these controls dispatch engine input.
class PersonnelDirectoryController extends ChangeNotifier {
  PersonnelDirectoryController() {
    search.addListener(_searchChanged);
  }
  final TextEditingController search = TextEditingController();
  PersonnelFilter _filter = PersonnelFilter.all;
  PersonnelSort _sort = PersonnelSort.name;
  PersonnelFilter get filter => _filter;
  PersonnelSort get sort => _sort;
  String get query => search.text.trim();

  void _searchChanged() {
    // A name search must find a hospitalized person even from Active crew.
    _filter = PersonnelFilter.all;
    notifyListeners();
  }

  void selectFilter(PersonnelFilter value) {
    _filter = value;
    notifyListeners();
  }

  void selectSort(PersonnelSort value) {
    _sort = value;
    notifyListeners();
  }

  void clearSearch() => search.clear();
  @override
  void dispose() {
    search.removeListener(_searchChanged);
    search.dispose();
    super.dispose();
  }
}

String personnelFilterLabel(PersonnelFilter filter) => switch (filter) {
  PersonnelFilter.all => 'All',
  PersonnelFilter.active => 'Active',
  PersonnelFilter.availableOutsideSquads => 'Available outside squads',
  PersonnelFilter.hospital => 'Hospital',
  PersonnelFilter.custody => 'Custody',
  PersonnelFilter.sleepers => 'Sleepers',
  PersonnelFilter.away => 'Away',
  PersonnelFilter.hostages => 'Hostages',
  PersonnelFilter.dead => 'Dead',
};

bool personnelAvailableForOrders(Creature person) =>
    person.isActiveLiberal && person.hidingDaysLeft == 0;

bool personnelMatchesFilter(Creature person, PersonnelFilter filter) =>
    switch (filter) {
      PersonnelFilter.all => true,
      PersonnelFilter.active => personnelAvailableForOrders(person),
      PersonnelFilter.availableOutsideSquads =>
        personnelAvailableForOrders(person) && person.squad == null,
      PersonnelFilter.hospital => person.alive && person.hospitalized,
      PersonnelFilter.custody => person.alive && person.imprisoned,
      PersonnelFilter.sleepers => person.alive && person.sleeperAgent,
      PersonnelFilter.away =>
        person.alive &&
            (person.vacationDaysLeft > 0 || person.hidingDaysLeft != 0),
      PersonnelFilter.hostages =>
        person.alive && person.align != politics.Alignment.liberal,
      PersonnelFilter.dead => !person.alive,
    };

String personnelStatus(Creature person) {
  if (!person.alive) return 'Deceased';
  if (person.hospitalized) return 'Hospitalized';
  if (person.imprisoned) return 'In custody';
  if (person.sleeperAgent) return 'Sleeper agent';
  if (person.hidingDaysLeft != 0) return 'In hiding';
  if (person.vacationDaysLeft > 0) return 'On vacation';
  if (person.align != politics.Alignment.liberal) return 'Hostage';
  if (person.isActiveLiberal) return 'Active crew';
  return 'Inactive';
}

String personnelLocation(Creature person) {
  final location = person.location?.getName(includeCity: true);
  if (person.alive && person.hidingDaysLeft == -1) {
    return location == null ? 'No contact' : 'No contact · $location';
  }
  return location ?? 'Location unknown';
}

/// All known personnel, independently of who is eligible for squad allocation.
/// The parent opens the selected person's original, source-owned profile.
class PersonnelDirectory extends StatelessWidget {
  const PersonnelDirectory({
    super.key,
    required this.people,
    required this.controller,
    required this.onOpen,
    this.onClose,
    this.showHeading = true,
    this.onTools,
    this.onAssignOrder,
    this.onJoinSquad,
    this.enabled = true,
  });
  final List<Creature> people;
  final PersonnelDirectoryController controller;
  final ValueChanged<Creature> onOpen;
  final VoidCallback? onClose;
  final bool showHeading;
  final VoidCallback? onTools;
  final ValueChanged<Creature>? onAssignOrder;
  final ValueChanged<Creature>? onJoinSquad;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final unique = {for (final person in people) person.id: person}.values
          .toList();
      final counts = {
        for (final filter in PersonnelFilter.values)
          filter: unique
              .where((person) => personnelMatchesFilter(person, filter))
              .length,
      };
      final query = controller.query.toLowerCase();
      final visible =
          unique
              .where(
                (person) =>
                    personnelMatchesFilter(person, controller.filter) &&
                    (query.isEmpty ||
                        [
                          person.name,
                          person.properName,
                          person.title,
                          'Juice ${person.juice}',
                          personnelStatus(person),
                          personnelLocation(person),
                          person.type.name,
                          person.squad?.name ?? '',
                        ].join(' ').toLowerCase().contains(query)),
              )
              .toList()
            ..sort((a, b) {
              final by = switch (controller.sort) {
                PersonnelSort.name => a.name.toLowerCase().compareTo(
                  b.name.toLowerCase(),
                ),
                PersonnelSort.status => personnelStatus(
                  a,
                ).compareTo(personnelStatus(b)),
                PersonnelSort.location => personnelLocation(
                  a,
                ).compareTo(personnelLocation(b)),
                PersonnelSort.juice => b.juice.compareTo(a.juice),
              };
              return by != 0
                  ? by
                  : a.name.compareTo(b.name) != 0
                  ? a.name.compareTo(b.name)
                  : a.id.compareTo(b.id);
            });
      return KeyedSubtree(
        key: const ValueKey('personnel-directory'),
        child: CustomScrollView(
          key: const PageStorageKey('personnel-list'),
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showHeading || onClose != null) ...[
                    Row(
                      children: [
                        const Icon(
                          Icons.assignment_ind_outlined,
                          color: JournalPalette.olive,
                          size: 21,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Personnel directory',
                            style: JournalPalette.heading,
                          ),
                        ),
                        if (onClose != null)
                          IconButton(
                            key: const ValueKey('personnel-close'),
                            tooltip: 'Back to organisation',
                            onPressed: enabled ? onClose : null,
                            icon: const Icon(Icons.close, size: 20),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                  ],
                  const Text(
                    'Assigning a daily order leaves squad membership unchanged.',
                    style: JournalPalette.small,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('personnel-search'),
                    controller: controller.search,
                    style: JournalPalette.body,
                    enabled: enabled,
                    decoration: InputDecoration(
                      labelText: 'Find anyone',
                      hintText: 'Name, status or location',
                      prefixIcon: const Icon(Icons.search, size: 19),
                      suffixIcon: controller.query.isEmpty
                          ? null
                          : IconButton(
                              key: const ValueKey('personnel-clear-search'),
                              tooltip: 'Clear search',
                              onPressed: controller.clearSearch,
                              icon: const Icon(Icons.close, size: 18),
                            ),
                      filled: true,
                      fillColor: JournalPalette.card.withValues(alpha: .6),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final filter in PersonnelFilter.values)
                        Semantics(
                          selected: controller.filter == filter,
                          child: OutlinedButton(
                            key: ValueKey('personnel-filter:${filter.name}'),
                            onPressed: enabled
                                ? () => controller.selectFilter(filter)
                                : null,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: controller.filter == filter
                                  ? JournalPalette.selected
                                  : JournalPalette.card.withValues(alpha: .3),
                              foregroundColor: JournalPalette.ink,
                              side: BorderSide(
                                color: controller.filter == filter
                                    ? JournalPalette.binding
                                    : JournalPalette.rule,
                              ),
                              minimumSize: const Size(44, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              shape: const RoundedRectangleBorder(),
                            ),
                            child: Text(
                              '${personnelFilterLabel(filter)} (${counts[filter]})',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      Text(
                        '${visible.length} of ${unique.length} people${controller.filter == PersonnelFilter.all ? ' · All personnel' : ' · ${personnelFilterLabel(controller.filter)}'}',
                        key: const ValueKey('personnel-results'),
                        style: JournalPalette.small,
                      ),
                      DropdownButton<PersonnelSort>(
                        key: const ValueKey('personnel-sort'),
                        value: controller.sort,
                        underline: const SizedBox.shrink(),
                        isDense: false,
                        items: [
                          for (final sort in PersonnelSort.values)
                            DropdownMenuItem(
                              value: sort,
                              child: Text(
                                'Sort: ${switch (sort) {
                                  PersonnelSort.name => 'Name',
                                  PersonnelSort.status => 'Status',
                                  PersonnelSort.location => 'Location',
                                  PersonnelSort.juice => 'Juice',
                                }}',
                                style: JournalPalette.small,
                              ),
                            ),
                        ],
                        onChanged: enabled
                            ? (sort) {
                                if (sort != null) controller.selectSort(sort);
                              }
                            : null,
                      ),
                      if (onTools != null)
                        TextButton.icon(
                          key: const ValueKey('personnel-tools'),
                          onPressed: enabled ? onTools : null,
                          icon: const Icon(Icons.tune, size: 15),
                          label: const Text(
                            'Sort & reorder crew',
                            style: JournalPalette.small,
                          ),
                        ),
                    ],
                  ),
                  const Divider(height: 14, color: JournalPalette.rule),
                ],
              ),
            ),
            if (visible.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  key: const ValueKey('personnel-empty'),
                  padding: const EdgeInsets.symmetric(
                    vertical: 24,
                    horizontal: 8,
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.person_search_outlined,
                        color: JournalPalette.muted,
                        size: 30,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        query.isNotEmpty
                            ? 'No matching people'
                            : 'No people in this category',
                        style: JournalPalette.heading,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        query.isNotEmpty
                            ? 'Try another name, status or location, or clear your search.'
                            : 'Choose All to see everyone. People remain listed when they enter hospital, custody or hiding.',
                        style: JournalPalette.small,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: visible.length,
                itemBuilder: (context, index) =>
                    _person(context, visible[index]),
              ),
          ],
        ),
      );
    },
  );

  Widget _person(BuildContext context, Creature person) {
    final compact = JournalPreferences.of(context).compact;
    final status = personnelStatus(person);
    final color = !person.alive
        ? JournalPalette.muted
        : person.hospitalized || person.imprisoned
        ? JournalPalette.danger
        : JournalPalette.olive;
    final location = personnelLocation(person);
    final condition = [
      if (person.alive) 'Blood ${person.blood}/${person.maxBlood}',
      if (person.alive && person.hospitalized)
        'Medical bill \$${_money(person.medicalBills)}',
      if (person.alive && person.isActiveLiberal && person.squad != null)
        person.squad!.name,
      if (personnelAvailableForOrders(person) && person.squad == null)
        'Outside squads',
    ].join(' · ');
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          person.name,
          style: compact
              ? JournalPalette.body.copyWith(fontWeight: FontWeight.w700)
              : JournalPalette.heading,
        ),
        const SizedBox(height: 3),
        Wrap(
          spacing: 10,
          runSpacing: 3,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              status,
              style: JournalPalette.small.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            JuiceBadge(person: person, compact: true, showHelp: false),
          ],
        ),
      ],
    );
    final posting = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(location, style: JournalPalette.body),
        if (condition.isNotEmpty) Text(condition, style: JournalPalette.small),
        if (personnelAvailableForOrders(person))
          Text(
            'Daily order: ${person.activity.description}',
            style: JournalPalette.small.copyWith(color: JournalPalette.ink),
          ),
      ],
    );
    final dossier = OutlinedButton(
      key: ValueKey('personnel-person:${person.id}'),
      onPressed: enabled ? () => onOpen(person) : null,
      style:
          OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            foregroundColor: JournalPalette.ink,
            backgroundColor: Colors.transparent,
            padding: EdgeInsets.all(compact ? 7 : 11),
            minimumSize: Size(44, compact ? 48 : 72),
            shape: const RoundedRectangleBorder(),
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? const BorderSide(color: JournalPalette.ink, width: 2)
                  : BorderSide.none,
            ),
          ),
      child: Semantics(
        label:
            'Open dossier for ${person.name}. $status. $location. Juice ${person.juice}, ${person.title}. $condition.${personnelAvailableForOrders(person) ? ' Daily order: ${person.activity.description}.' : ''}',
        excludeSemantics: true,
        child: Row(
          children: [
            CrewPortrait(person: person, size: compact ? 38 : 56),
            SizedBox(width: compact ? 9 : 14),
            Expanded(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                  if (bounds.maxWidth >= 510 * scale) {
                    return Row(
                      children: [
                        Expanded(flex: 4, child: identity),
                        const SizedBox(width: 16),
                        Expanded(flex: 5, child: posting),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [identity, const SizedBox(height: 4), posting],
                  );
                },
              ),
            ),
            const SizedBox(width: 4),
            const Padding(
              padding: EdgeInsets.only(top: 3),
              child: Icon(Icons.chevron_right, size: 17),
            ),
          ],
        ),
      ),
    );
    final actions = <Widget>[
      if (personnelAvailableForOrders(person)) ...[
        if (onAssignOrder != null)
          OutlinedButton.icon(
            key: ValueKey('personnel-assign-order:${person.id}'),
            onPressed: enabled ? () => onAssignOrder!(person) : null,
            icon: const Icon(Icons.assignment_outlined, size: 16),
            label: const Text('Assign order'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)),
          ),
        if (onJoinSquad != null && person.squad == null)
          OutlinedButton.icon(
            key: ValueKey('personnel-join-squad:${person.id}'),
            onPressed: enabled ? () => onJoinSquad!(person) : null,
            icon: const Icon(Icons.group_add_outlined, size: 16),
            label: const Text('Join squad'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)),
          ),
      ],
    ];
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: const BorderSide(color: JournalPalette.rule),
          left: person.alive && person.hospitalized
              ? const BorderSide(color: JournalPalette.danger, width: 4)
              : BorderSide.none,
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (actions.isEmpty) return dossier;
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final actionWidth = 178 * textScale;
          if (constraints.maxWidth >= 720 &&
              actionWidth <= constraints.maxWidth * .4) {
            return Row(
              children: [
                Expanded(child: dossier),
                const SizedBox(width: 9),
                SizedBox(
                  width: actionWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final action in actions)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: action,
                        ),
                    ],
                  ),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              dossier,
              const SizedBox(height: 4),
              Wrap(spacing: 7, runSpacing: 4, children: actions),
            ],
          );
        },
      ),
    );
  }
}

String _money(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (match) => '${match[1]},',
);
