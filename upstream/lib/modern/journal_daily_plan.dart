import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lcs_new_age/gamestate/time.dart';
import 'package:lcs_new_age/modern/journal_preferences.dart';
import 'package:lcs_new_age/modern/journal_recruitment.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';
import 'package:lcs_new_age/modern/movement_daily_plan.dart';

enum DailyPlanDestination { orders, profile, squad }

typedef DailyPlanRequest = ({int personId, DailyPlanDestination destination});

/// Reading preferences belong to the journal, not the campaign or reader.
class DailyPlanController extends ChangeNotifier {
  DailyPlanController() {
    search.addListener(notifyListeners);
  }

  final TextEditingController search = TextEditingController();
  int? _campaignId;
  DailyPlanFilter filter = DailyPlanFilter.all;
  int? selectedId;
  final expandedIds = <int>{};
  bool showMeetings = false;
  double scrollOffset = 0;

  void useSnapshot(MovementDailyPlan snapshot) {
    if (_campaignId != snapshot.campaignId) {
      _campaignId = snapshot.campaignId;
      search.clear();
      filter = DailyPlanFilter.all;
      selectedId = null;
      expandedIds.clear();
      showMeetings = false;
      scrollOffset = 0;
    }
    if (!snapshot.people.any((person) => person.id == selectedId)) {
      selectedId =
          snapshot.people
              .where((person) => person.id == snapshot.currentPersonId)
              .firstOrNull
              ?.id ??
          snapshot.people.firstOrNull?.id;
    }
  }

  void selectFilter(DailyPlanFilter value) {
    filter = value;
    notifyListeners();
  }

  void selectPerson(int id) {
    selectedId = id;
    notifyListeners();
  }

  void toggleDetails(int id) {
    if (!expandedIds.add(id)) expandedIds.remove(id);
    notifyListeners();
  }

  void toggleMeetings() {
    showMeetings = !showMeetings;
    notifyListeners();
  }

  @override
  void dispose() {
    search.removeListener(notifyListeners);
    search.dispose();
    super.dispose();
  }
}

/// Layout and local inspection only. The journal revalidates every navigation
/// request against its captured campaign and original input revision.
class JournalDailyPlan extends StatefulWidget {
  const JournalDailyPlan({
    super.key,
    required this.snapshot,
    required this.controller,
    required this.portraitBuilder,
    required this.onRequest,
    required this.onClose,
    this.navigationUnavailableReason,
  });

  final MovementDailyPlan snapshot;
  final DailyPlanController controller;
  final Widget Function(int personId) portraitBuilder;
  final ValueChanged<DailyPlanRequest> onRequest;
  final VoidCallback onClose;
  final String? navigationUnavailableReason;

  @override
  State<JournalDailyPlan> createState() => _JournalDailyPlanState();
}

class _JournalDailyPlanState extends State<JournalDailyPlan> {
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: widget.controller.scrollOffset,
  )..addListener(_rememberScroll);

  void _rememberScroll() => widget.controller.scrollOffset = _scroll.offset;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
    },
    child: Dialog(
      key: const ValueKey('daily-plan-board'),
      backgroundColor: JournalPalette.page,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(12),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: AnimatedBuilder(
              animation: widget.controller,
              builder: (context, _) => _content(context),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _content(BuildContext context) {
    final snapshot = widget.snapshot;
    final controller = widget.controller;
    final query = controller.search.text.trim().toLowerCase();
    // Keep source order within each group. Never rearrange the campaign pool.
    final visible = [
      for (final group in const [
        DailyPlanFilter.needsOrder,
        DailyPlanFilter.assigned,
        DailyPlanFilter.unavailable,
      ])
        if (controller.filter == DailyPlanFilter.all ||
            controller.filter == group)
          for (final person in snapshot.people)
            if (person.matches(group) &&
                (query.isEmpty || person.contains(query)))
              person,
    ];
    // Keep an explicit selection across searches, but never offer actions for
    // someone the current filter hides. Clearing the filter restores the pick.
    final selected =
        visible
            .where((person) => person.id == controller.selectedId)
            .firstOrNull ??
        visible.singleOrNull;
    // A new movement may consist of just its founder. Keep the board close
    // around small rosters, but don't resize it as the player types a query.
    final smallRoster = snapshot.people.length <= 4;
    final phone = phoneLayout(context);
    final short = phone && MediaQuery.sizeOf(context).height < 290;
    final controls = [
      _filters(),
      _overview(),
      const Divider(thickness: 1, height: 1, color: JournalPalette.ink),
    ];
    return DefaultTextStyle.merge(
      style: JournalPalette.body,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _masthead(),
          const Divider(thickness: 4, height: 8, color: JournalPalette.ink),
          if (!phone) ...controls,
          Flexible(
            child: Scrollbar(
              controller: _scroll,
              thumbVisibility: true,
              child: ListView(
                shrinkWrap: smallRoster,
                key: const ValueKey('daily-plan-list'),
                controller: _scroll,
                // Give the last row space to clear the fixed action strip,
                // including at fractional reading sizes.
                padding: const EdgeInsets.only(right: 10, bottom: 12),
                children: [
                  if (phone) ...controls,
                  if (controller.showMeetings) _meetings(),
                  if (visible.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          const Text('No people match this view.'),
                          if (query.isNotEmpty ||
                              controller.filter != DailyPlanFilter.all)
                            TextButton(
                              key: const ValueKey('daily-plan-reset'),
                              onPressed: () {
                                controller.search.clear();
                                controller.selectFilter(DailyPlanFilter.all);
                              },
                              child: const Text('Show everyone'),
                            ),
                        ],
                      ),
                    ),
                  for (final person in visible)
                    _person(person, selected == person),
                ],
              ),
            ),
          ),
          const Divider(thickness: 2, height: 8, color: JournalPalette.ink),
          if (selected != null && !short) _actions(selected),
          if (widget.navigationUnavailableReason != null)
            Text(
              widget.navigationUnavailableReason!,
              style: JournalPalette.small.copyWith(
                color: JournalPalette.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }

  Widget _masthead() {
    final date = widget.snapshot.date;
    return Row(
      children: [
        Semantics(
          container: true,
          namesRoute: true,
          child: Text(
            'Daily plan',
            style: JournalPalette.title.copyWith(
              fontSize: phoneLayout(context) ? 22 : 30,
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Text(
            phoneLayout(context)
                ? '${date.day} ${getMonth(date.month)} ${date.year}'
                : '${date.day} ${getMonth(date.month)} ${date.year} · Living crew and sleeper agents',
            style: JournalPalette.small,
          ),
        ),
        IconButton(
          key: const ValueKey('daily-plan-close'),
          tooltip: 'Close daily plan',
          autofocus: true,
          onPressed: widget.onClose,
          icon: const Icon(Icons.close, semanticLabel: 'Close daily plan'),
        ),
      ],
    );
  }

  Widget _filters() {
    final controller = widget.controller;
    final search = TextField(
      key: const ValueKey('daily-plan-search'),
      controller: controller.search,
      decoration: InputDecoration(
        labelText: 'Search daily plan',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: controller.search.text.isEmpty
            ? null
            : IconButton(
                key: const ValueKey('daily-plan-clear'),
                tooltip: 'Clear search',
                onPressed: controller.search.clear,
                icon: const Icon(Icons.close, size: 18),
              ),
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
    final filters = Wrap(
      spacing: 4,
      children: [
        for (final filter in DailyPlanFilter.values)
          ChoiceChip(
            key: ValueKey('daily-plan-filter:${filter.name}'),
            label: Text(
              '${dailyPlanFilterLabel(filter)} (${widget.snapshot.count(filter)})',
            ),
            labelStyle: JournalPalette.body.copyWith(
              fontWeight: FontWeight.w700,
              color: controller.filter == filter
                  ? JournalPalette.card
                  : JournalPalette.ink,
            ),
            shape: const RoundedRectangleBorder(),
            side: BorderSide.none,
            selectedColor: JournalPalette.ink,
            backgroundColor: Colors.transparent,
            showCheckmark: false,
            selected: controller.filter == filter,
            onSelected: (_) => controller.selectFilter(filter),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          if (bounds.maxWidth < 720 * scale) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                search,
                if (phoneLayout(context))
                  SingleChildScrollView(
                    primary: false,
                    scrollDirection: Axis.horizontal,
                    child: filters,
                  )
                else
                  filters,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: search),
              const SizedBox(width: 12),
              filters,
            ],
          );
        },
      ),
    );
  }

  Widget _overview() {
    final plan = widget.snapshot;
    final controller = widget.controller;
    final idle = plan.count(DailyPlanFilter.needsOrder);
    final assigned = plan.count(DailyPlanFilter.assigned);
    final available = idle + assigned;
    final injuries = plan.people.where(_hasCondition).length;
    final visits = plan.people
        .where((person) => person.queuedVisit)
        .map((person) => person.squadId)
        .toSet()
        .length;
    final atRisk = plan.meetings
        .where((meeting) => meeting.venueWarning != null)
        .length;
    final summary = available == 0
        ? 'No one available for orders'
        : idle == 0
        ? 'Everyone available has an order'
        : '$assigned of $available assigned · $idle laying low';
    final facts = [
      if (injuries > 0) '$injuries with health concerns',
      if (visits > 0)
        '$visits squad ${visits == 1 ? 'visit' : 'visits'} queued',
      if (plan.meetings.isNotEmpty && plan.meetingsPaused)
        'Meetings paused'
      else if (atRisk > 0)
        '$atRisk ${atRisk == 1 ? 'meeting' : 'meetings'} at risk',
    ];
    final summaryView = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 14,
          children: [
            Text(
              summary,
              key: const ValueKey('daily-plan-summary'),
              style: JournalPalette.body.copyWith(
                color: idle == 0
                    ? JournalPalette.olive
                    : JournalPalette.binding,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (facts.isNotEmpty)
              Text(
                facts.join(' · '),
                key: const ValueKey('daily-plan-alerts'),
                style: JournalPalette.small,
              ),
          ],
        ),
        if (controller.filter == DailyPlanFilter.needsOrder)
          const Text(
            'Available active crew currently Laying Low. Leaving this order in place can be intentional.',
            style: JournalPalette.small,
          )
        else if (idle > 0 &&
            controller.filter == DailyPlanFilter.all &&
            widget.navigationUnavailableReason == null &&
            JournalPreferences.of(context).showGuidance)
          const Text(
            'Choose Assign order to browse jobs, or keep Laying Low.',
            style: JournalPalette.small,
          ),
      ],
    );
    final meetings = TextButton.icon(
      key: const ValueKey('daily-plan-meetings'),
      onPressed: () {
        controller.toggleMeetings();
        if (controller.showMeetings && _scroll.hasClients) {
          _scroll.jumpTo(0);
        }
      },
      icon: Icon(
        controller.showMeetings ? Icons.expand_less : Icons.expand_more,
      ),
      label: Text('Recruitment meetings (${plan.meetings.length})'),
    );
    if (phoneLayout(context) && MediaQuery.sizeOf(context).width < 620) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [summaryView, meetings],
      );
    }
    return Row(
      children: [
        Expanded(child: summaryView),
        meetings,
      ],
    );
  }

  Widget _meetings() {
    final snapshot = widget.snapshot;
    return Container(
      color: JournalPalette.inset,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            snapshot.meetingsPaused
                ? 'Follow-ups are paused while the organisation is disbanding.'
                : 'Follow-ups run after daily work, independently of daily Recruiting orders.',
          ),
          if (snapshot.meetings.isEmpty)
            const Text('No recruitment follow-ups pending.'),
          for (final meeting in snapshot.meetings) _meeting(meeting),
        ],
      ),
    );
  }

  bool _hasCondition(MovementDailyPlanPerson person) =>
      person.condition != 'No recorded injuries';

  Widget _person(MovementDailyPlanPerson person, bool selected) {
    final controller = widget.controller;
    final expanded = controller.expandedIds.contains(person.id);
    final stacked =
        phoneLayout(context) &&
        MediaQuery.sizeOf(context).width /
                MediaQuery.textScalerOf(context).scale(1) <
            620;
    final detailsLabel =
        '${expanded ? 'Hide' : 'Show'} daily plan details for ${person.name}';
    return Material(
      key: ValueKey('daily-plan-row:${person.id}'),
      color: selected
          ? JournalPalette.brass.withValues(alpha: .22)
          : Colors.transparent,
      child: Semantics(
        label: 'Select daily plan for ${person.name}',
        button: true,
        selected: selected,
        child: InkWell(
          key: ValueKey('daily-plan-person:${person.id}'),
          onTap: () => controller.selectPerson(person.id),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: selected
                        ? JournalPalette.binding
                        : Colors.transparent,
                    width: 4,
                  ),
                  bottom: const BorderSide(color: JournalPalette.rule),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(10, 10, 24, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: widget.portraitBuilder(person.id),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    person.name,
                                    style: JournalPalette.heading,
                                  ),
                                ),
                                if (selected) ...[
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.check_circle,
                                    size: 17,
                                    color: JournalPalette.binding,
                                    semanticLabel: 'Selected',
                                  ),
                                ],
                              ],
                            ),
                            Text(person.location, style: JournalPalette.small),
                            if (widget.snapshot.currentPersonId == person.id)
                              Text(
                                'Current actor',
                                style: JournalPalette.small.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (!stacked) ...[
                        const SizedBox(width: 14),
                        Expanded(flex: 5, child: _assignment(person)),
                        const SizedBox(width: 8),
                        _quickAction(person),
                      ],
                      const SizedBox(width: 6),
                      IconButton(
                        key: ValueKey('daily-plan-details:${person.id}'),
                        tooltip: detailsLabel,
                        onPressed: () => controller.toggleDetails(person.id),
                        icon: Icon(
                          expanded ? Icons.expand_less : Icons.expand_more,
                          semanticLabel: detailsLabel,
                        ),
                      ),
                    ],
                  ),
                  if (stacked) ...[
                    const SizedBox(height: 8),
                    _assignment(person),
                    _quickAction(person),
                  ],
                  if (expanded) _details(person, selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _assignment(MovementDailyPlanPerson person) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        person.effectiveOrder,
        key: ValueKey('daily-plan-assignment:${person.id}'),
        style: JournalPalette.body.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      if (person.unavailable || person.needsOrder)
        Text(
          person.unavailable ? 'Unavailable · ${person.status}' : 'Needs order',
          key: ValueKey('daily-plan-exception:${person.id}'),
          style: JournalPalette.small.copyWith(
            color: person.unavailable
                ? JournalPalette.danger
                : JournalPalette.binding,
            fontWeight: FontWeight.w700,
          ),
        )
      else if (person.sleeper)
        Text(person.status, style: JournalPalette.small),
      if (_hasCondition(person))
        Text(
          person.condition,
          key: ValueKey('daily-plan-condition:${person.id}'),
          style: JournalPalette.small.copyWith(
            color: JournalPalette.danger,
            fontWeight: FontWeight.w700,
          ),
        ),
      if (person.meetings.isNotEmpty)
        Text(
          'Recruitment follow-ups: ${person.meetings.length}',
          style: JournalPalette.small,
        ),
    ],
  );

  // Each shortcut only requests the original destination for this person.
  // The journal validates the reader and actor before it opens anything.
  Widget _quickAction(MovementDailyPlanPerson person) {
    final (destination, label) = person.unavailable
        ? (DailyPlanDestination.profile, 'See profile')
        : person.squadOrder != null
        ? (DailyPlanDestination.squad, 'See squad')
        : (
            DailyPlanDestination.orders,
            person.needsOrder ? 'Assign order' : 'Change order',
          );
    final enabled =
        widget.navigationUnavailableReason == null &&
        (destination != DailyPlanDestination.orders ||
            person.orderUnavailableReason == null);
    void open() {
      if (!mounted) return;
      widget.controller.selectPerson(person.id);
      widget.onRequest((personId: person.id, destination: destination));
    }

    final key = ValueKey('daily-plan-quick:${person.id}');
    final text = Text(label, semanticsLabel: '$label for ${person.name}');
    return SizedBox(
      width: MediaQuery.textScalerOf(context).scale(126),
      child: person.needsOrder
          ? FilledButton(
              key: key,
              onPressed: enabled ? open : null,
              child: text,
            )
          : OutlinedButton(
              key: key,
              onPressed: enabled ? open : null,
              child: text,
            ),
    );
  }

  Widget _details(MovementDailyPlanPerson person, bool selected) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(color: JournalPalette.rule),
        Text(
          'Personal order: ${person.personalOrder}${person.sleeper ? ' (sleeper standing order)' : ''}',
        ),
        Text('Squad: ${person.squadName ?? 'Outside squads'}'),
        Text('Status: ${person.status} · ${person.condition}'),
        if (person.squadOrder != null) ...[
          Text('Squad order overrides personal work: ${person.squadOrder}'),
          const Text(
            'Departure is checked when the day runs, including access, transport and funds.',
          ),
        ],
        if (person.availabilityReason != null && !selected)
          Text(person.availabilityReason!),
        Text(
          person.medicalDetails.startsWith('${person.condition}\n')
              ? person.medicalDetails.substring(person.condition.length + 1)
              : person.medicalDetails,
        ),
        for (final meeting in person.meetings) _meeting(meeting),
      ],
    ),
  );

  Widget _actions(MovementDailyPlanPerson person) {
    final stacked =
        phoneLayout(context) && MediaQuery.sizeOf(context).width < 620;
    final navigationEnabled = widget.navigationUnavailableReason == null;
    final orderReason = person.orderUnavailableReason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flex(
          direction: stacked ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: stacked
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            if (stacked)
              Text(
                person.name,
                key: const ValueKey('daily-plan-selected'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: JournalPalette.heading,
              )
            else
              Expanded(
                child: Text(
                  'Selected: ${person.name}',
                  key: const ValueKey('daily-plan-selected'),
                  style: JournalPalette.heading,
                ),
              ),
            const SizedBox(width: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Tooltip(
                  message: 'Orders for ${person.name}',
                  excludeFromSemantics: true,
                  child: OutlinedButton(
                    key: ValueKey('daily-plan-orders:${person.id}'),
                    onPressed: navigationEnabled && orderReason == null
                        ? () => widget.onRequest((
                            personId: person.id,
                            destination: DailyPlanDestination.orders,
                          ))
                        : null,
                    child: Text(
                      'Orders',
                      semanticsLabel: 'Orders for ${person.name}',
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Profile for ${person.name}',
                  excludeFromSemantics: true,
                  child: OutlinedButton(
                    key: ValueKey('daily-plan-profile:${person.id}'),
                    onPressed: navigationEnabled
                        ? () => widget.onRequest((
                            personId: person.id,
                            destination: DailyPlanDestination.profile,
                          ))
                        : null,
                    child: Text(
                      'Profile',
                      semanticsLabel: 'Profile for ${person.name}',
                    ),
                  ),
                ),
                if (person.squadId != null)
                  Tooltip(
                    message: 'View ${person.squadName} squad',
                    excludeFromSemantics: true,
                    child: OutlinedButton(
                      key: ValueKey('daily-plan-squad:${person.id}'),
                      onPressed: navigationEnabled
                          ? () => widget.onRequest((
                              personId: person.id,
                              destination: DailyPlanDestination.squad,
                            ))
                          : null,
                      child: Text(
                        'View squad',
                        semanticsLabel: 'View ${person.squadName} squad',
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        if (orderReason != null) Text(orderReason, style: JournalPalette.small),
      ],
    );
  }

  Widget _meeting(PendingRecruitmentMeeting meeting) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Text(
      [
        '${meeting.recruiterName} → ${meeting.prospectName} · ${meeting.profession}',
        '${meeting.readiness} · ${meeting.freeSlots} free recruitment slots',
        if (meeting.inPerson)
          'In person at ${meeting.meetingPlace}'
        else
          'Remote follow-up; prospect at ${meeting.meetingPlace}',
        'Recruiter: ${meeting.recruiterLocation}',
        if (meeting.venueWarning != null) meeting.venueWarning!,
      ].join('\n'),
    ),
  );
}
