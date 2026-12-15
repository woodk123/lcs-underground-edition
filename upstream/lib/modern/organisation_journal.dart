import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lcs_new_age/basemode/activities.dart';
import 'package:lcs_new_age/creature/creature.dart';
import 'package:lcs_new_age/creature/skills.dart';
import 'package:lcs_new_age/engine/console.dart';
import 'package:lcs_new_age/engine/ledger_context.dart';
import 'package:lcs_new_age/engine/organisation_context.dart';
import 'package:lcs_new_age/engine/recovery_context.dart';
import 'package:lcs_new_age/gamestate/game_state.dart' as game;
import 'package:lcs_new_age/gamestate/squad.dart';
import 'package:lcs_new_age/gamestate/time.dart';
import 'package:lcs_new_age/location/city.dart';
import 'package:lcs_new_age/location/district.dart';
import 'package:lcs_new_age/location/location.dart';
import 'package:lcs_new_age/location/site.dart';
import 'package:lcs_new_age/modern/crew_dossier.dart';
import 'package:lcs_new_age/modern/crew_portrait.dart';
import 'package:lcs_new_age/modern/day_report.dart';
import 'package:lcs_new_age/modern/injury_status.dart';
import 'package:lcs_new_age/modern/journal_bases.dart';
import 'package:lcs_new_age/modern/journal_city_plan.dart';
import 'package:lcs_new_age/modern/journal_daily_plan.dart';
import 'package:lcs_new_age/modern/journal_navigation_shortcuts.dart';
import 'package:lcs_new_age/modern/journal_network.dart';
import 'package:lcs_new_age/modern/journal_order_icon.dart';
import 'package:lcs_new_age/modern/journal_people.dart';
import 'package:lcs_new_age/modern/journal_preferences.dart';
import 'package:lcs_new_age/modern/journal_sections.dart';
import 'package:lcs_new_age/modern/journal_shortcuts.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';
import 'package:lcs_new_age/modern/juice_indicator.dart';
import 'package:lcs_new_age/modern/location_details.dart';
import 'package:lcs_new_age/modern/location_help.dart';
import 'package:lcs_new_age/modern/mechanics_help.dart';
import 'package:lcs_new_age/modern/movement_daily_plan.dart';
import 'package:lcs_new_age/modern/order_mechanics_dialog.dart';
import 'package:lcs_new_age/modern/organisation_controller.dart';
import 'package:lcs_new_age/modern/organisation_crew_pool.dart';
import 'package:lcs_new_age/modern/organisation_crew_roster.dart';
import 'package:lcs_new_age/modern/organisation_footer.dart';
import 'package:lcs_new_age/modern/organisation_map_view.dart';
import 'package:lcs_new_age/modern/organisation_order_browser.dart';
import 'package:lcs_new_age/modern/organisation_order_card.dart';
import 'package:lcs_new_age/modern/organisation_order_workspace.dart';
import 'package:lcs_new_age/modern/organisation_reviews.dart';
import 'package:lcs_new_age/modern/organisation_skills_paper.dart';
import 'package:lcs_new_age/modern/organisation_team_header.dart';
import 'package:lcs_new_age/modern/organisation_visit_flow.dart';
import 'package:lcs_new_age/modern/personnel_directory.dart';
import 'package:lcs_new_age/modern/recruitment_target_picker.dart';
import 'package:lcs_new_age/modern/skill_help.dart';
import 'package:lcs_new_age/modern/squad_readiness.dart';
import 'package:lcs_new_age/modern/travel_help.dart';

export 'package:lcs_new_age/modern/journal_sections.dart'
    show networkJournalSection, peopleJournalSection, basesJournalSection;

/// A local pointer draft retains the exact source action and its revision.
typedef _PreparedOrder = ({ConsoleAction action, int revision});

/// The crew and current assignment stay beside the report, pool or city plan.
/// Changing a portrait or page is local. Only the controller dispatches
/// original engine commands.
class OrganisationJournal extends StatefulWidget {
  const OrganisationJournal({
    super.key,
    required this.console,
    required this.controller,
    required this.onAction,
    required this.onInspect,
    required this.onHelp,
    required this.onClassic,
    required this.onTextScale,
    this.section = organisationJournalSection,
    this.onSection,
    this.textScale = 1,
    this.detail,
    this.fullSpreadDetail = false,
    this.inspectedPerson,
    this.onCloseInspection,
    this.inspectorActions = const [],
    this.peopleToolsBuilder,
  });

  final Console console;
  final OrganisationController controller;
  final ValueChanged<String> onAction;
  final ValueChanged<Creature> onInspect;
  final VoidCallback onHelp, onClassic;
  final ValueChanged<double> onTextScale;
  final int section;
  final ValueChanged<int>? onSection;
  final double textScale;
  final Widget? detail;
  final bool fullSpreadDetail;
  final Creature? inspectedPerson;
  final VoidCallback? onCloseInspection;
  final List<CrewDossierAction> inspectorActions;
  final WidgetBuilder? peopleToolsBuilder;

  @override
  State<OrganisationJournal> createState() => OrganisationJournalState();
}

class OrganisationJournalState extends State<OrganisationJournal> {
  final _sectionKeys = <int, GlobalKey>{};
  final _networkKey = GlobalKey<JournalNetworkViewState>();
  final _basesKey = GlobalKey<JournalBasesViewState>();
  JournalPeopleScope _peopleScope = JournalPeopleScope.people;
  bool _managementDialog = false;
  final ScrollController _sectionScroll = ScrollController();
  final _orderBrowser = OrganisationOrderBrowser();
  final PersonnelDirectoryController _personnel =
      PersonnelDirectoryController();
  final DailyPlanController _dailyPlan = DailyPlanController();

  late final OrganisationVisitFlow _visitFlow;

  @override
  void initState() {
    super.initState();
    _visitFlow = OrganisationVisitFlow(
      console: () => console,
      controller: () => controller,
      squad: () => squad,
    )..addListener(_visitChanged);
  }

  void _visitChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _sectionScroll.dispose();
    _orderBrowser.dispose();
    _visitFlow.removeListener(_visitChanged);
    _visitFlow.dispose();
    _personnel.dispose();
    _dailyPlan.dispose();
    super.dispose();
  }

  bool _orders = false, _skills = false, _pool = false;
  bool _showReports = false;
  bool _moreTools = false;
  bool _personnelTools = false;
  bool _sourceKeyboardInput = false;
  Skill _poolSort = Skill.firearms;
  int? _poolPerson;
  _PreparedOrder? _pendingOrder;
  bool get hasPreparedOrder =>
      _pendingOrder != null &&
      _pendingOrder!.revision == console.revision.value &&
      console.actions.contains(_pendingOrder!.action) &&
      activityFrame;

  bool get _hasUnconfirmedDraft =>
      hasPreparedOrder ||
      (planning && _selectedDestination != null) ||
      (_networkKey.currentState?.hasPreparedOrder ?? false) ||
      (_basesKey.currentState?.hasPreparedPurchase ?? false);

  /// External development actions must respect the same local draft boundary.
  bool get hasUnconfirmedDraft => _hasUnconfirmedDraft;

  void _draftChanged(bool _) {
    if (mounted) setState(() {});
  }

  Console get console => widget.console;
  OrganisationController get controller => widget.controller;
  Squad? get squad => controller.selectedSquad ?? game.activeSquad;
  bool get undercover =>
      confirmation?.entityType == 'sleeper-activity-confirm' ||
      !allocating &&
          _requiredRecruitmentActor == null &&
          controller.selectedPerson?.sleeperAgent == true;
  Creature? get _requiredRecruitmentActor {
    if (!console.awaitingInput ||
        console.lastKey != null ||
        console.textInput ||
        console.eventMessage != null) {
      return null;
    }
    return console.recruitmentTarget?.recruiter ??
        console.recruitment?.recruiter;
  }

  Creature? get _requiredEducationActor {
    if (!console.awaitingInput ||
        console.textInput ||
        console.eventMessage != null) {
      return null;
    }
    final actorIds = console.actions
        .where((action) => action.entityType == 'education-skill')
        .map((action) => action.entityCategory)
        .toSet();
    if (actorIds.length != 1) return null;
    final actorId = int.tryParse(actorIds.single ?? '');
    return game.pool.where((p) => p.id == actorId).firstOrNull;
  }

  Creature? get _individualOrderActor {
    final requiredActor = _requiredRecruitmentActor ?? _requiredEducationActor;
    if ((!activityFrame && requiredActor == null) || undercover || allocating) {
      return null;
    }
    final actorId = int.tryParse(confirmation?.entityCategory ?? '');
    final actor =
        requiredActor ?? game.pool.where((p) => p.id == actorId).firstOrNull;
    return actor != null &&
            !(squad?.members.any((p) => p.id == actor.id) ?? false)
        ? actor
        : null;
  }

  List<Creature> get members => controller.assembly != null
      ? controller.allocationMembers
      : undercover
      ? game.pool.where((p) => p.sleeperAgent && p.alive).toList()
      : _individualOrderActor != null
      ? [_individualOrderActor!]
      : squad?.members ?? const [];
  Creature? get person {
    final recruiter = _requiredRecruitmentActor;
    if (recruiter != null) return recruiter;
    final profile = console.journalProfile;
    if (profile != null) return profile.person;
    final requiredActor = _requiredEducationActor;
    if (requiredActor != null) return requiredActor;
    final actorId = int.tryParse(confirmation?.entityCategory ?? '');
    if (actorId != null) {
      return game.pool.where((p) => p.id == actorId).firstOrNull;
    }
    final inspected = controller.selectedPerson;
    if (!members.any((p) => p.id == inspected?.id)) {
      return members.firstOrNull;
    }
    return inspected ?? members.firstOrNull;
  }

  ConsoleAction? get confirmation => console.actions
      .where(
        (action) =>
            action.entityType == 'activity-confirm' ||
            action.entityType == 'sleeper-activity-confirm',
      )
      .firstOrNull;
  bool get activityFrame => activityOrderFrame(console) != null;
  bool get _showPeople =>
      widget.section == peopleJournalSection &&
      !widget.fullSpreadDetail &&
      !activityFrame &&
      !allocating &&
      widget.detail == null;
  bool get _showBases =>
      widget.section == basesJournalSection &&
      !widget.fullSpreadDetail &&
      !allocating &&
      widget.detail == null;
  bool get planning => console.screen == 'planning';
  bool get allocating => controller.assembly != null;
  bool get overview => console.screen == 'organisation';
  bool get _compactMapText =>
      phoneLayout(context) ||
      widget.textScale > 1.1 && MediaQuery.sizeOf(context).width < 1000;
  bool get _compact => JournalPreferences.of(context).compact;
  bool get _showGuidance => JournalPreferences.of(context).showGuidance;
  Site? get _selectedDestination => _visitFlow.selectedDestination;
  ConsoleAction? get _visitAction => _visitFlow.visitAction;

  /// Presentation dialogs keep their own input. Otherwise the original reader
  /// owns every game key, including category defaults, immediate choices and
  /// Back aliases. Pointer previews must never add keyboard confirmation steps.
  bool handleGameShortcut(String key) {
    if (!_managementDialog) return false;
    if (normalizeConsoleKey(key) == 'Escape') {
      unawaited(Navigator.of(context, rootNavigator: true).maybePop());
    }
    return true;
  }

  /// Drop pointer-only drafts before a source key and expose the current source
  /// roster rather than a differently sorted/searchable presentation directory.
  void prepareForSourceInput() {
    _orderBrowser.prepareForSourceInput();
    setState(() {
      _pendingOrder = null;
      _visitFlow.clearTarget();
      _showReports = false;
      _pool = false;
      _personnelTools = true;
      _orders = activityFrame || planning;
      _sourceKeyboardInput = true;
      _syncSourceCategory();
    });
  }

  void pointerInputStarted() => _sourceKeyboardInput = false;

  /// Explicitly revisiting People returns to the retained searchable directory.
  /// Raw game keys may temporarily expose the original roster tools instead.
  void showPersonnelDirectory() {
    if (mounted) setState(() => _personnelTools = false);
  }

  void _syncSourceCategory() {
    final frame = activityOrderFrame(console);
    if (frame == null) return;
    _orders = true;
    final category = console.actions
        .where(
          (action) =>
              action.key == frame.selectedCategoryKey &&
              const {
                'activity-category',
                'sleeper-category',
                'sleeper-category-selected',
              }.contains(action.entityType),
        )
        .firstOrNull;
    _orderBrowser.syncSourceCategory(category);
  }

  /// Global journal commands use the same live controls as pointer activation.
  /// They never send an HQ key into whichever source reader is open now.
  bool handleGlobalCommand(JournalGlobalCommand command) {
    if (!mounted ||
        _managementDialog ||
        !(ModalRoute.of(context)?.isCurrent ?? true) ||
        console.textInput ||
        controller.busy) {
      return false;
    }
    final VoidCallback? callback;
    switch (command) {
      case JournalGlobalCommand.saveAndExit:
        callback = _saveExitCommand;
      case JournalGlobalCommand.advanceDay:
        final primary = _footerPrimaryCommand();
        // Required messages retain their own original acknowledgement key.
        if (primary.continuing || primary.detailOwnsContinue) return false;
        callback = primary.onPressed;
    }
    if (callback == null) return false;
    callback();
    return true;
  }

  /// Reveal a routed tab without taking focus away from the game reader.
  void revealSection(int section) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _sectionKeys[section]?.currentContext;
      if (target != null) {
        final scrollable = Scrollable.maybeOf(target, axis: Axis.horizontal);
        final targetBox = target.findRenderObject();
        final scrollBox = scrollable?.context.findRenderObject();
        if (targetBox is RenderBox && scrollBox is RenderBox) {
          final left = targetBox
              .localToGlobal(Offset.zero, ancestor: scrollBox)
              .dx;
          // A visible tab needs no movement. Preserve the player's strip
          // position when a source reader changes within the visible group.
          if (left >= 0 &&
              left + targetBox.size.width <=
                  scrollable!.position.viewportDimension) {
            return;
          }
        }
        unawaited(
          Scrollable.ensureVisible(
            target,
            alignment: .5,
            duration: Duration.zero,
          ),
        );
      }
    });
  }

  @override
  void didUpdateWidget(OrganisationJournal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.section != widget.section) {
      revealSection(widget.section);
      _visitFlow.invalidate();
      _orderBrowser.invalidateSearchRequests();
      _pendingOrder = null;
      _pool = false;
      _poolPerson = null;
      _orders = false;
      _showReports = widget.section == JournalSection.reports.id;
    }
    if (_sourceKeyboardInput) _syncSourceCategory();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => LayoutBuilder(
      builder: (context, bounds) {
        final narrow = bounds.maxWidth < 1000;
        final phone = phoneLayout(context);
        final choosing =
            phone &&
            (_orders || activityFrame) &&
            !planning &&
            widget.detail == null &&
            widget.inspectedPerson == null;
        final typing = phone && bounds.maxHeight < 285;
        return ColoredBox(
          color: JournalPalette.ink,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: narrow ? 5 : 8),
            child: DefaultTextStyle(
              style: JournalPalette.body,
              child: Column(
                children: [
                  if (!typing && !choosing)
                    if (phone) _phoneSections() else _sectionTabs(narrow),
                  if (_normalHeadquarters)
                    DayReportStrip(
                      history: controller.dayHistory,
                      onPlan: controller.canNavigate && !_hasUnconfirmedDraft
                          ? _openDailyPlan
                          : null,
                    ),
                  Expanded(
                    key: const ValueKey('journal-page'),
                    child: _showPeople
                        ? JournalSurface(
                            padding: const EdgeInsets.all(12),
                            child: _peopleView(),
                          )
                        : _showBases
                        ? JournalSurface(
                            padding: EdgeInsets.zero,
                            child: JournalBasesView(
                              key: _basesKey,
                              console: console,
                              controller: controller,
                              onDraftChanged: _draftChanged,
                              onInspect: (person) => unawaited(
                                controller.openPersonnelProfile(person.id),
                              ),
                            ),
                          )
                        : widget.section == networkJournalSection &&
                              !widget.fullSpreadDetail &&
                              !allocating &&
                              widget.detail == null
                        ? JournalNetworkView(
                            key: _networkKey,
                            console: console,
                            controller: controller,
                            onInspect: widget.onInspect,
                            onCloseInspection:
                                widget.onCloseInspection ?? () {},
                            inspectedPerson: widget.inspectedPerson,
                            onDraftChanged: _draftChanged,
                            onBulkOrders:
                                controller.headquartersAction('b')?.enabled ==
                                    true
                                ? _gameplayCommand(
                                    () => controller.openBulkOrders(
                                      sleeper: true,
                                    ),
                                  )
                                : null,
                          )
                        : (widget.section != JournalSection.organisation.id &&
                                      widget.section != peopleJournalSection ||
                                  widget.fullSpreadDetail) &&
                              !activityFrame &&
                              !allocating
                        ? JournalSurface(
                            padding: const EdgeInsets.all(12),
                            child:
                                widget.detail ??
                                (widget.section == JournalSection.reports.id
                                    ? _reportsContext(narrow)
                                    : planning && phone && _visitAction != null
                                    ? _jobCard(scrollHeading: true)
                                    : planning
                                    ? Row(
                                        children: [
                                          Expanded(child: _mapContext()),
                                          if (console.actions.any(
                                            (a) =>
                                                a.entityType == 'site' &&
                                                a.entityId ==
                                                    _visitFlow.targetId,
                                          ))
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                left: 10,
                                              ),
                                              child: SizedBox(
                                                width: narrow ? 230 : 300,
                                                child: _jobCard(),
                                              ),
                                            ),
                                        ],
                                      )
                                    : _mapContext()),
                          )
                        : phone
                        ? _phoneDesk(choosing, typing)
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _squadTabs(narrow),
                              Expanded(
                                flex: narrow
                                    ? 43
                                    : bounds.maxWidth < 1360
                                    ? 44
                                    : 46,
                                child: _teamPage(narrow),
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                flex: narrow ? 51 : 50,
                                child: _contextPage(narrow),
                              ),
                            ],
                          ),
                  ),
                  if (!choosing && !typing) _footer(narrow),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _phoneSections() {
    final current = JournalSection.fromId(widget.section);
    return Row(
      children: [
        Expanded(
          child: PopupMenuButton<int>(
            tooltip: 'Journal sections',
            enabled: controller.canNavigate && !_hasUnconfirmedDraft,
            onSelected: (id) => widget.onSection?.call(id),
            itemBuilder: (_) => [
              for (final section in JournalSection.values)
                CheckedPopupMenuItem(
                  checked: section == current,
                  value: section.id,
                  child: Text(section.label),
                ),
            ],
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  const Icon(Icons.menu, color: JournalPalette.card),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      current?.label ?? 'Journal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: JournalPalette.title.copyWith(
                        fontSize: 18,
                        color: JournalPalette.card,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        PopupMenuButton<double>(
          tooltip: 'Reading size',
          initialValue: widget.textScale,
          onSelected: widget.onTextScale,
          icon: const Icon(Icons.text_fields, color: JournalPalette.brassLight),
          itemBuilder: (_) => [
            for (final scale in [1.0, 1.25, 1.5])
              PopupMenuItem(
                value: scale,
                child: Text('${(scale * 100).round()}%'),
              ),
          ],
        ),
        const JournalPreferencesButton(color: JournalPalette.brassLight),
        IconButton(
          tooltip: 'Field guide',
          onPressed: widget.onHelp,
          icon: const Icon(
            Icons.menu_book_outlined,
            color: JournalPalette.brassLight,
          ),
        ),
      ],
    );
  }

  Widget _phoneDesk(bool choosing, bool typing) {
    if (choosing) {
      final revision = console.revision.value;
      return JournalSurface(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: IndexedStack(
          sizing: StackFit.expand,
          index: hasPreparedOrder ? 1 : 0,
          children: [
            ExcludeFocus(
              excluding: hasPreparedOrder,
              child: Column(
                children: [
                  if (!typing) _phoneActions(_orderGroups()),
                  // A soft keyboard can remove both surrounding bars at once.
                  // Keep the focused field attached so typing stays in search.
                  Expanded(
                    key: const ValueKey('phone-order-browser'),
                    child: _orderContext(true),
                  ),
                  if (!typing)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            person?.name ?? 'Orders',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: JournalPalette.heading,
                          ),
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey('journal-finish-orders'),
                          onPressed: !controller.canNavigate
                              ? null
                              : () async {
                                  if (console.revision.value != revision ||
                                      hasPreparedOrder) {
                                    return;
                                  }
                                  _orderBrowser.settleTaskScroll();
                                  if (await controller.returnToHeadquarters() &&
                                      mounted) {
                                    setState(() => _orders = false);
                                  }
                                },
                          icon: const Icon(Icons.arrow_back),
                          label: const Text(
                            'Finish orders',
                            semanticsLabel:
                                'Return to planning; keep assigned orders',
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            if (hasPreparedOrder) _jobCard(scrollHeading: true),
          ],
        ),
      );
    }
    if (planning && _visitAction != null) return _jobCard(scrollHeading: true);
    if (widget.detail != null ||
        widget.inspectedPerson != null ||
        planning ||
        _showReports ||
        controller.headquarters?.siege != null) {
      return _contextPage(true);
    }
    return Column(
      children: [
        if (!allocating) _innerRail(true),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _squadTabs(true),
              Expanded(
                child: JournalSurface(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: LayoutBuilder(
                    builder: (context, bounds) {
                      final header = SingleChildScrollView(
                        primary: false,
                        child: _teamHeader(
                          true,
                          compactHeader: true,
                          featured: false,
                        ),
                      );
                      final roster = _skills
                          ? _skillsPaper(person)
                          : _crewPaper(solo: members.length == 1);
                      final wide = bounds.maxWidth >= 570;
                      if (allocating || _pool) {
                        return Flex(
                          direction: wide ? Axis.horizontal : Axis.vertical,
                          children: [
                            Expanded(child: roster),
                            Expanded(child: _poolPage()),
                          ],
                        );
                      }
                      final job = _hasJob && !_skills;
                      final soloJob = job && members.length == 1;
                      return Flex(
                        direction: wide ? Axis.horizontal : Axis.vertical,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (wide && (!job || soloJob))
                            Expanded(flex: 5, child: header)
                          else if (!wide)
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight:
                                    bounds.maxHeight *
                                    (job && !soloJob ? .30 : .44),
                              ),
                              child: header,
                            ),
                          if (job)
                            Expanded(
                              flex: 5,
                              child: _jobCard(scrollHeading: true),
                            ),
                          if (!soloJob) Expanded(flex: 6, child: roster),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _phoneActions(List<Widget> actions) => Material(
    color: JournalPalette.inset,
    child: LayoutBuilder(
      builder: (context, bounds) {
        if (bounds.maxWidth >= actions.length * 85 * widget.textScale) {
          return Row(
            children: [for (final action in actions) Expanded(child: action)],
          );
        }
        return SingleChildScrollView(
          primary: false,
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final action in actions)
                SizedBox(width: 100 * widget.textScale, child: action),
            ],
          ),
        );
      },
    ),
  );

  // Presentation-owned lists keep their local letter meanings. Advertise HQ
  // routes as scoped metadata when those keys do not reach the HQ reader.
  bool get _sourceKeysPassThrough =>
      !_showPeople &&
      !_showBases &&
      widget.section != networkJournalSection &&
      !_managementDialog &&
      !_hasUnconfirmedDraft;

  bool get _normalHeadquarters =>
      _headquartersKeysActive &&
      widget.section == JournalSection.organisation.id &&
      widget.detail == null &&
      widget.inspectedPerson == null &&
      !widget.fullSpreadDetail &&
      !_showReports &&
      !_orders &&
      !allocating &&
      !activityFrame &&
      !planning &&
      _selectedDestination == null &&
      controller.headquarters?.siege == null;

  bool get _headquartersKeysActive =>
      console.screen == 'headquarters' &&
      controller.canNavigate &&
      _sourceKeysPassThrough;

  String _headquartersShortcut(String key) =>
      _headquartersKeysActive ? key : 'HQ: $key';

  String? _originalSectionShortcut(int section) {
    if (console.screen == 'organisation' && _sourceKeysPassThrough) {
      final key = JournalSection.fromId(section)?.overviewKey;
      if (key != null &&
          console.actions.any(
            (action) => action.key == key && action.enabled,
          )) {
        return key;
      }
    }
    final route = journalOriginalSectionRoutes[section];
    return route == null ? null : _headquartersShortcut(route);
  }

  String _sectionShortcutHelp(int section) {
    final route = journalOriginalSectionRoutes[section];
    final current = _originalSectionShortcut(section);
    return '${current == null ? '' : 'Keyboard shortcut: ${journalShortcutSpokenLabel(current)}. '}'
        '${route == null ? '' : 'Original headquarters route: ${journalShortcutLabel(route)}. '}'
        'Optional global shortcut: ${journalSectionShortcuts[section]}.';
  }

  Widget _sectionTabs(bool narrow) {
    const tabs = JournalSection.values;
    final reviews = controller.networkReviews.count(game.pool);
    final peopleReviews = controller.organisationReviews.notices.length;
    final enlarged = widget.textScale > 1.1;
    final twoLines =
        narrow || enlarged || MediaQuery.sizeOf(context).width < 1200;
    final height = twoLines ? (enlarged ? 72.0 : 58.0) : 52.0;

    Widget tab(JournalSection item) {
      final selected = widget.section == item.id;
      final enabled = controller.canNavigate;
      final shortcut = _originalSectionShortcut(item.id);
      final count = item.id == peopleJournalSection
          ? peopleReviews
          : item.id == networkJournalSection
          ? reviews
          : 0;
      final label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            item.label,
            style: JournalPalette.title.copyWith(
              fontSize: twoLines ? 15 : 16,
              letterSpacing: .3,
              color: selected || enabled
                  ? JournalPalette.card
                  : JournalPalette.rule,
            ),
          ),
          if (count > 0)
            Container(
              margin: const EdgeInsets.only(left: 4),
              color: JournalPalette.selected,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                '$count',
                style: JournalPalette.small.copyWith(
                  fontWeight: FontWeight.w700,
                  color: JournalPalette.ink,
                ),
              ),
            ),
        ],
      );
      final shortcutLabel = shortcut == null
          ? null
          : JournalShortcutBadge(shortcut: shortcut, primary: true);
      return SizedBox(
        key: _sectionKeys.putIfAbsent(
          item.id,
          () => GlobalKey(debugLabel: 'Journal section ${item.id}'),
        ),
        height: height,
        child: Tooltip(
          excludeFromSemantics: true,
          message: enabled
              ? '${item.id == networkJournalSection ? 'Sleeper agents · monthly standing orders' : item.label}. ${_sectionShortcutHelp(item.id)}'
              : '${item.label}: finish the current decision first.',
          child: Material(
            key: ValueKey('journal-section:${item.id}'),
            color: selected ? JournalPalette.binding : JournalPalette.ink,
            child: InkWell(
              focusColor: Colors.white.withValues(alpha: .28),
              hoverColor: Colors.white.withValues(alpha: .12),
              onTap: enabled ? () => widget.onSection?.call(item.id) : null,
              child: Semantics(
                button: true,
                enabled: enabled,
                excludeSemantics: true,
                selected: selected,
                label: item.id == peopleJournalSection && count > 0
                    ? 'People. $count changes to review.'
                    : item.id == networkJournalSection && count > 0
                    ? 'Network. $count ${count == 1 ? 'role' : 'roles'} to review.'
                    : item.label,
                hint:
                    '${_sectionShortcutHelp(item.id)}${item.id == networkJournalSection ? ' Sleeper agents · monthly standing orders.' : ''}',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Flex(
                      direction: twoLines ? Axis.vertical : Axis.horizontal,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      spacing: twoLines ? 3 : 6,
                      children: [label, ?shortcutLabel],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        if (!narrow)
          SizedBox(
            width: 58,
            child: Center(
              child: SvgPicture.asset(
                'assets/modern/app_mark.svg',
                width: 34,
                height: 34,
                excludeFromSemantics: true,
              ),
            ),
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, bounds) {
              // Keep the whole strip visible at the normal reading size.
              // Scoped “HQ” hints must not push Options off the right edge.
              final pageSize = enlarged || narrow
                  ? ((bounds.maxWidth - 72) / (92 * widget.textScale))
                        .floor()
                        .clamp(1, tabs.length)
                  : tabs.length;
              final paged = pageSize < tabs.length;
              final pageWidth = bounds.maxWidth - (paged ? 72 : 0);
              final stripWidth = pageWidth * tabs.length / pageSize;
              return Row(
                children: [
                  if (paged)
                    _sectionStep(false, pageWidth, stripWidth)
                  else
                    const SizedBox.shrink(),
                  Expanded(
                    child: Scrollbar(
                      controller: _sectionScroll,
                      child: SingleChildScrollView(
                        key: const ValueKey('journal-section-scroll'),
                        controller: _sectionScroll,
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: stripWidth,
                          child: Row(
                            children: [
                              for (final item in tabs)
                                Expanded(
                                  flex: twoLines
                                      ? 1
                                      : 4 +
                                            item.label.length +
                                            (item.originalRoute == null
                                                ? 0
                                                : 6 +
                                                      item
                                                          .originalRoute!
                                                          .length),
                                  child: tab(item),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (paged)
                    _sectionStep(true, pageWidth, stripWidth)
                  else
                    const SizedBox.shrink(),
                ],
              );
            },
          ),
        ),
        Tooltip(
          message: 'Field guide',
          excludeFromSemantics: true,
          child: Semantics(
            button: true,
            excludeSemantics: true,
            label: 'Field guide',
            hint: 'Keyboard shortcut: F1',
            onTap: widget.onHelp,
            child: TextButton.icon(
              onPressed: widget.onHelp,
              style: TextButton.styleFrom(
                foregroundColor: JournalPalette.brassLight,
                backgroundColor: JournalPalette.ink,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              icon: const Icon(Icons.keyboard_outlined, size: 18),
              label: const Text('F1'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionStep(
    bool forward,
    double pageWidth,
    double stripWidth,
  ) => SizedBox(
    width: 36,
    child: ListenableBuilder(
      listenable: _sectionScroll,
      builder: (context, _) {
        // A size change can attach the new strip before Flutter detaches
        // the old one. Only the most recently attached position is live.
        final current = _sectionScroll.positions.lastOrNull;
        // After a reading-size change the old viewport extent may still
        // be zero. Use this layout's widths and only read the scroll offset.
        final offset = current != null && current.hasPixels
            ? current.pixels
            : 0.0;
        final enabled = forward
            ? offset < stripWidth - pageWidth - .5
            : offset > .5;
        return IconButton(
          tooltip: forward ? 'Next sections' : 'Previous sections',
          color: JournalPalette.page,
          disabledColor: JournalPalette.muted,
          padding: EdgeInsets.zero,
          icon: Icon(forward ? Icons.chevron_right : Icons.chevron_left),
          onPressed: !enabled
              ? null
              : () {
                  final position = _sectionScroll.positions.lastOrNull;
                  if (position == null || !position.hasContentDimensions) {
                    return;
                  }
                  position.jumpTo(
                    (position.pixels + (forward ? pageWidth : -pageWidth))
                        .clamp(
                          position.minScrollExtent,
                          position.maxScrollExtent,
                        ),
                  );
                },
        );
      },
    ),
  );

  Widget _peopleView() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Align(
        alignment: Alignment.centerRight,
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.end,
          children: [
            OutlinedButton.icon(
              key: const ValueKey('journal-bulk-orders'),
              onPressed: controller.headquartersAction('a')?.enabled == true
                  ? _gameplayCommand(
                      () => controller.openBulkOrders(sleeper: false),
                    )
                  : null,
              icon: const Icon(Icons.playlist_add_check, size: 18),
              label: const Text('Bulk crew orders'),
            ),
            TextButton.icon(
              key: const ValueKey('journal-equipment'),
              onPressed: controller.canNavigate
                  ? () => _openManagementSection('e')
                  : null,
              icon: const JournalIllustratedIcon(
                icon: JournalIcon.stores,
                size: 22,
              ),
              label: const Text('Equipment'),
            ),
          ],
        ),
      ),
      Expanded(
        child: _personnelTools
            ? Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Sort & reorder crew',
                          style: JournalPalette.heading,
                        ),
                      ),
                      TextButton.icon(
                        key: const ValueKey('personnel-back-directory'),
                        onPressed: () =>
                            setState(() => _personnelTools = false),
                        icon: const Icon(Icons.arrow_back, size: 16),
                        label: const Text('Back to directory'),
                      ),
                    ],
                  ),
                  Expanded(
                    child:
                        widget.peopleToolsBuilder?.call(context) ??
                        const SizedBox.shrink(),
                  ),
                ],
              )
            : _peopleDirectory(),
      ),
    ],
  );

  Widget _peopleDirectory() => JournalPeopleView(
    people: game.pool,
    directoryController: _personnel,
    initialScope: _peopleScope,
    onScopeChanged: (scope) => _peopleScope = scope,
    scopeArtBuilder: (scope) => JournalIllustratedIcon(
      icon: switch (scope) {
        JournalPeopleScope.people => JournalIcon.people,
        JournalPeopleScope.leadership => JournalIcon.leadership,
        JournalPeopleScope.captives => JournalIcon.captives,
      },
      size: 44,
    ),
    reviewPanel: _peopleReviews(),
    onTools: () => setState(() => _personnelTools = true),
    enabled: controller.canNavigate && !controller.busy,
    onOpenProfile: (p) => unawaited(controller.openPersonnelProfile(p.id)),
    onAssignOrder: (p) => unawaited(preparePersonOrder(p)),
    onJoinSquad: (p) => unawaited(_joinSquad(p)),
    onOpenPromotionTools: () => unawaited(controller.openPromotionTools()),
    onPromotePerson: (p) => unawaited(_promotePerson(p)),
    onAssignTender: (p) => unawaited(
      preparePersonOrder(
        p,
        categoryId: 'acquisition',
        activity: ActivityType.interrogation,
      ),
    ),
  );

  Widget _peopleReviews() {
    final notices = controller.organisationReviews.notices;
    if (notices.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      key: const PageStorageKey('people-changes-review'),
      initiallyExpanded: notices.length <= 2,
      title: Text(
        '${notices.length} ${notices.length == 1 ? 'change' : 'changes'} to review',
        style: JournalPalette.heading,
      ),
      leading: const Icon(
        Icons.notifications_active_outlined,
        color: JournalPalette.brassDark,
      ),
      children: [
        SizedBox(
          height: (notices.length * 115.0).clamp(100, 200),
          child: ListView(
            // The tile stores a bool in its PageStorage entry. The nested
            // scroll position needs its own identifier for a double offset.
            key: const PageStorageKey('people-changes-review-list'),
            children: [
              for (final notice in notices)
                if (game.pool.where((p) => p.id == notice.personId).firstOrNull
                    case final p?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 5, 8, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${p.name} · ${notice.title}',
                          style: JournalPalette.heading,
                        ),
                        Text(notice.detail, style: JournalPalette.small),
                        Wrap(
                          spacing: 6,
                          runSpacing: 3,
                          children: [
                            if (notice.previousActivity != null)
                              _previousOrderButton(p, notice),
                            TextButton(
                              onPressed:
                                  controller.canNavigate &&
                                      personnelAvailableForOrders(p)
                                  ? () => unawaited(preparePersonOrder(p))
                                  : null,
                              child: const Text('Choose order'),
                            ),
                            if (p.isActiveLiberal && p.squad == null)
                              TextButton(
                                onPressed: controller.canNavigate
                                    ? () => unawaited(_joinSquad(p))
                                    : null,
                                child: const Text('Join squad'),
                              ),
                            TextButton(
                              onPressed: () => unawaited(
                                controller.organisationReviews.acknowledge(
                                  notice.id,
                                ),
                              ),
                              child: const Text('Keep resting'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _previousOrderButton(Creature actor, OrganisationReviewNotice notice) {
    final activity = notice.previousActivity;
    final category = previousOrderCategory(activity);
    return TextButton(
      key: ValueKey('journal-previous-order:${actor.id}'),
      onPressed:
          category != null &&
              controller.canNavigate &&
              !controller.busy &&
              personnelAvailableForOrders(actor)
          ? () {
              // Revalidate a retained callback against the live follow-up.
              if (!controller.canNavigate ||
                  !personnelAvailableForOrders(actor) ||
                  actor.activity.type != ActivityType.none ||
                  actor.squad?.activity.type == ActivityType.visit ||
                  !controller.organisationReviews.notices.contains(notice)) {
                return;
              }
              unawaited(
                preparePersonOrder(
                  actor,
                  categoryId: category,
                  activity: activity,
                ),
              );
            }
          : null,
      child: Text('Prepare previous order: ${activity?.label ?? ''}'),
    );
  }

  /// Prepares the original actor's order reader and category. Selecting a
  /// suggested job is still a local draft; the normal Confirm card commits it.
  Future<void> preparePersonOrder(
    Creature actor, {
    String categoryId = 'legal',
    ActivityType? activity,
  }) async {
    widget.onCloseInspection?.call();
    _pendingOrder = null;
    if (!await controller.openOrders(actor.id) || !mounted) return;
    final group = categoryId == 'activism'
        ? 2
        : const {'legal', 'illegal'}.contains(categoryId)
        ? 0
        : 1;
    setState(() {
      _orders = true;
      _pool = false;
      _showReports = false;
      _orderBrowser.group = group;
    });
    await _openGroup(group, categoryId: categoryId);
    if (!mounted || activity == null) return;
    final action = console.actions
        .where(
          (a) =>
              a.entityType == 'activity' &&
              a.entityId == activity.name &&
              a.entityCategory == actor.id.toString(),
        )
        .firstOrNull;
    if (action != null && action.enabled) {
      setState(() {
        _pendingOrder = (action: action, revision: console.revision.value);
      });
    }
  }

  Future<void> _joinSquad(Creature actor) async {
    widget.onCloseInspection?.call();
    if (!await controller.openAllocation(squad?.id) || !mounted) return;
    setState(() {
      _pool = true;
      _orders = false;
      _poolPerson = actor.id;
      _pendingOrder = null;
    });
  }

  Future<void> _openDailyPlan() async {
    if (_managementDialog || !controller.canNavigate) return;
    final observedConsole = console;
    final revision = console.revision.value;
    final campaignId = game.gameState.uniqueGameId;
    final snapshot = MovementDailyPlan.capture(currentPersonId: person?.id);
    _dailyPlan.useSnapshot(snapshot);
    final previousFocus = FocusManager.instance.primaryFocus;
    _managementDialog = true;
    DailyPlanRequest? request;
    try {
      request = await showDialog<DailyPlanRequest>(
        context: context,
        builder: (dialogContext) => JournalDailyPlan(
          snapshot: snapshot,
          controller: _dailyPlan,
          navigationUnavailableReason: _hasUnconfirmedDraft
              ? 'Finish or cancel the current draft before opening orders, profiles or a squad.'
              : null,
          portraitBuilder: (id) {
            final actor = game.pool
                .where((actor) => actor.id == id)
                .firstOrNull;
            return actor == null
                ? const Icon(Icons.person_outline, size: 48)
                : CrewPortrait(person: actor, size: 48);
          },
          onRequest: (request) {
            // A retained row callback cannot pop a replacement dialog.
            if (dialogContext.mounted &&
                ModalRoute.of(dialogContext)?.isCurrent == true) {
              Navigator.of(dialogContext).pop(request);
            }
          },
          onClose: () {
            if (dialogContext.mounted &&
                ModalRoute.of(dialogContext)?.isCurrent == true) {
              Navigator.of(dialogContext).pop();
            }
          },
        ),
      );
    } finally {
      _managementDialog = false;
    }
    if (!mounted) return;
    final selectedRequest = request;
    if (selectedRequest == null) {
      if (previousFocus?.context != null) previousFocus!.requestFocus();
      return;
    }
    if (!identical(console, observedConsole) ||
        console.revision.value != revision ||
        game.gameState.uniqueGameId != campaignId ||
        !controller.canNavigate ||
        _hasUnconfirmedDraft) {
      return;
    }
    final actor = game.pool
        .where(
          (actor) =>
              actor.id == selectedRequest.personId &&
              actor.alive &&
              actor.isLiberal,
        )
        .firstOrNull;
    if (actor == null) return;
    switch (selectedRequest.destination) {
      case DailyPlanDestination.orders:
        final liveRow = MovementDailyPlan.capture().people
            .where((row) => row.id == actor.id)
            .firstOrNull;
        if (liveRow != null && liveRow.orderUnavailableReason == null) {
          await preparePersonOrder(actor);
        }
      case DailyPlanDestination.profile:
        widget.onCloseInspection?.call();
        await controller.openPersonnelProfile(actor.id);
      case DailyPlanDestination.squad:
        final team = actor.squad;
        if (team == null) return;
        widget.onCloseInspection?.call();
        if (await controller.selectSquad(team.id) &&
            mounted &&
            game.gameState.uniqueGameId == campaignId &&
            game.pool.any((person) => identical(person, actor))) {
          setState(() {
            _pool = false;
            _orders = false;
            _showReports = false;
          });
          controller.inspectPerson(actor.id);
        }
    }
  }

  Future<void> _promotePerson(Creature actor) async {
    final action = await controller.preparePromotion(actor.id);
    if (action == null || !mounted) return;
    final revision = console.revision.value;
    final next = game.pool
        .where((p) => p.id.toString() == action.entityCategory)
        .firstOrNull;
    _managementDialog = true;
    bool? accepted;
    try {
      accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Promote ${actor.name}?'),
          content: Text(
            'Move their contact to ${next?.name ?? 'the next leader'}. '
            'Recruitment capacity is recalculated. No time passes.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Promote'),
            ),
          ],
        ),
      );
    } finally {
      _managementDialog = false;
    }
    if (!mounted) return;
    if (accepted == true) {
      await controller.sendAction(action, revision: revision);
    }
    if (mounted && controller.canNavigate) {
      await controller.openPersonnelDirectory();
    }
  }

  Widget _dailyPlanButton() {
    final idle = game.pool.where(movementNeedsOrder).length;
    final countLabel = idle == 1
        ? '1 person across the movement needs an order.'
        : '$idle people across the movement need orders.';
    return Tooltip(
      message: idle == 0 ? countLabel : '$countLabel They can also lay low.',
      excludeFromSemantics: true,
      child: OutlinedButton(
        key: const ValueKey('journal-daily-plan'),
        onPressed: controller.canNavigate ? _openDailyPlan : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: JournalPalette.ink,
          foregroundColor: JournalPalette.page,
          side: BorderSide.none,
          padding: const EdgeInsets.symmetric(vertical: 5),
          minimumSize: const Size(44, 44),
        ),
        child: Semantics(
          label: 'Daily plan',
          hint: countLabel,
          excludeSemantics: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.view_agenda_outlined, size: 20),
              Text(
                'Daily\nplan',
                textAlign: TextAlign.center,
                style: JournalPalette.small.copyWith(
                  fontSize: 11,
                  height: 1.15,
                  fontWeight: FontWeight.bold,
                  color: JournalPalette.page,
                ),
              ),
              const SizedBox(height: 6),
              ColoredBox(
                color: idle > 0
                    ? JournalPalette.selected
                    : JournalPalette.leather,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 5,
                  ),
                  child: Column(
                    children: [
                      Text(
                        '$idle',
                        key: const ValueKey('journal-needs-order'),
                        style: JournalPalette.title.copyWith(
                          fontSize: 17,
                          color: idle > 0
                              ? JournalPalette.ink
                              : JournalPalette.page,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          idle == 1 ? 'Needs\norder' : 'Need\norders',
                          textAlign: TextAlign.center,
                          style: JournalPalette.small.copyWith(
                            fontSize: 11,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            color: idle > 0
                                ? JournalPalette.ink
                                : JournalPalette.page,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _squadTabs(bool narrow) {
    final phone = phoneLayout(context);
    final add = IconButton(
      key: const ValueKey('journal-new-squad'),
      tooltip: 'Assemble a new squad',
      onPressed: controller.canNavigate
          ? () {
              widget.onCloseInspection?.call();
              unawaited(controller.openAllocation(null));
            }
          : null,
      icon: const Icon(Icons.group_add, color: JournalPalette.brassLight),
    );
    final squads = ListView(
      primary: false,
      children: [
        if (phone) _dailyPlanButton(),
        for (final team in game.squads)
          Padding(
            padding: const EdgeInsets.only(top: 4, right: 4),
            child: Tooltip(
              message:
                  '${team.name}\n${team.members.length}/6 crew · ${team.activity.description}',
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  color: team.id == squad?.id
                      ? JournalPalette.page
                      : JournalPalette.ink,
                  child: InkWell(
                    key: ValueKey('journal-squad:${team.id}'),
                    focusColor: JournalPalette.selected.withValues(alpha: .55),
                    hoverColor: JournalPalette.selected.withValues(alpha: .22),
                    onTap: controller.canNavigate
                        ? () async {
                            widget.onCloseInspection?.call();
                            if (await controller.selectSquad(team.id)) {
                              controller.clearInspection();
                              if (mounted) {
                                setState(() {
                                  _pool = false;
                                  _poolPerson = null;
                                });
                              }
                            }
                          }
                        : null,
                    child: Semantics(
                      button: true,
                      selected: team.id == squad?.id,
                      label: 'Select squad ${team.name}',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 7,
                          horizontal: 3,
                        ),
                        child: Column(
                          children: [
                            if (team.members.isNotEmpty)
                              CrewPortrait(
                                person: team.members.first,
                                size: narrow ? 30 : 42,
                              )
                            else
                              const Icon(Icons.group_outlined, size: 28),
                            Text(
                              '${team.members.length}/6',
                              style: JournalPalette.small.copyWith(
                                fontWeight: FontWeight.w700,
                                color: team.id == squad?.id
                                    ? JournalPalette.ink
                                    : JournalPalette.page,
                              ),
                            ),
                            if (team.activity.type != ActivityType.none)
                              Icon(
                                Icons.assignment_turned_in,
                                size: 14,
                                color: team.id == squad?.id
                                    ? JournalPalette.binding
                                    : JournalPalette.selected,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (phone) add,
      ],
    );
    return SizedBox(
      width: narrow ? 48 : 58,
      child: phone
          ? squads
          : Column(
              children: [
                _dailyPlanButton(),
                Expanded(child: squads),
                add,
              ],
            ),
    );
  }

  bool get _hasJob =>
      _selectedDestination != null ||
      activityFrame ||
      planning ||
      squad?.activity.type == ActivityType.visit ||
      person != null &&
          (person!.activity.type != ActivityType.none ||
              controller.organisationReviews.notices.any(
                (notice) =>
                    notice.personId == person!.id &&
                    notice.previousActivity != null,
              ));

  Widget _teamPage(bool narrow) => JournalSurface(
    padding: const EdgeInsets.fromLTRB(10, 8, 0, 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, bounds) {
              final solo =
                  _showSquadNumberKeys &&
                  !_hasJob &&
                  !_skills &&
                  !_showReports &&
                  !_orders &&
                  members.length == 1 &&
                  person == members.first &&
                  controller.headquarters?.siege == null;
              final feature = solo && !_compact && bounds.maxHeight >= 490;
              final enlarged = widget.textScale > 1.1;
              // At enlarged reading sizes the counters need their own line
              // so the squad title remains readable alongside the skills toggle.
              final stackFacts =
                  enlarged && bounds.maxWidth < 480 && bounds.maxHeight >= 500;
              final compactHeader = feature
                  ? !enlarged
                  : !stackFacts && (_compact || bounds.maxHeight < 630);
              final headerActor = person;
              final healthWarning =
                  headerActor != null &&
                  (headerActor.blood < headerActor.maxBlood ||
                      headerActor.body.parts.any((part) => part.wounded));
              final compactHeaderHeight = widget.textScale > 1.1
                  ? (_individualOrderActor != null || undercover
                        ? 140.0
                        : healthWarning
                        ? 130.0
                        : 112.0)
                  : healthWarning
                  ? 96.0
                  : 86.0;
              final headerHeight = feature
                  ? (enlarged ? 149.0 : 135.0)
                  : compactHeader
                  ? compactHeaderHeight
                  : widget.textScale > 1.1
                  ? (stackFacts ? 142.0 : 140.0)
                  : (bounds.maxHeight * .25).clamp(
                      108.0,
                      narrow ? 108.0 : 120.0,
                    );
              final crewDesired =
                  members.length * (widget.textScale > 1.1 ? 56.0 : 44.0) + 56;
              final preferredJobHeight =
                  (bounds.maxHeight - headerHeight - crewDesired - 12).clamp(
                    widget.textScale > 1.1 ? (planning ? 260.0 : 270.0) : 140.0,
                    widget.textScale > 1.1 ? (planning ? 280.0 : 300.0) : 240.0,
                  );
              // Preserve a usable roster when the phone-width footer wraps.
              // The job's details already have their own scrolling viewport.
              final availableJobHeight =
                  (bounds.maxHeight - headerHeight - 12 - 80).clamp(
                    0.0,
                    double.infinity,
                  );
              final jobHeight = preferredJobHeight > availableJobHeight
                  ? availableJobHeight
                  : preferredJobHeight;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (feature)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: OrganisationSkyline(
                        height: (bounds.maxHeight * (enlarged ? .14 : .34))
                            .clamp(76.0, bounds.maxWidth * .65),
                      ),
                    ),
                  SizedBox(
                    height: headerHeight,
                    child: SingleChildScrollView(
                      child: _teamHeader(
                        narrow,
                        compactHeader: compactHeader,
                        featured: feature,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (_hasJob) ...[
                    SizedBox(
                      height: jobHeight,
                      child: _jobCard(
                        scrollHeading: jobHeight < preferredJobHeight,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Expanded(
                    child: _skills
                        ? _skillsPaper(person)
                        : _crewPaper(solo: solo),
                  ),
                  if (controller.message != null)
                    Text(
                      controller.message!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: JournalPalette.small.copyWith(
                        color: JournalPalette.danger,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(width: 10),
        _innerRail(narrow),
      ],
    ),
  );

  Widget _teamHeader(
    bool narrow, {
    required bool compactHeader,
    required bool featured,
  }) {
    final actor = person;
    final teamName = undercover
        ? 'Undercover network'
        : _individualOrderActor != null
        ? 'Individual orders'
        : controller.assembly?.isNew == true
        ? 'New squad'
        : controller.assembly?.squadName ?? squad?.name ?? 'The organisation';
    final location =
        actor?.location?.getName(short: true, includeCity: true) ??
        'Unknown location';
    final wounded = actor?.body.parts.any((part) => part.wounded) == true;
    return OrganisationTeamHeaderView(
      teamName: teamName,
      compact: compactHeader,
      showingSkills: _skills,
      onToggleSkills: () => setState(() => _skills = !_skills),
      actor: actor == null
          ? null
          : OrganisationTeamActorView(
              personId: actor.id,
              name: actor.name,
              featured: featured,
              location: location,
              status:
                  'Juice ${actor.juice} · ${actor.blood}/${actor.maxBlood} blood',
              statusTooltip:
                  'Juice ${actor.juice} · ${actor.title} · ${actor.blood}/${actor.maxBlood} blood${wounded ? ' · Injured' : ''}',
              statusWarning: actor.blood < actor.maxBlood || wounded,
              portrait: CrewPortrait(
                person: actor,
                size: featured
                    ? (widget.textScale > 1.1 ? 76 : 94)
                    : _compact || (compactHeader && widget.textScale > 1.1)
                    ? 36
                    : compactHeader || narrow
                    ? 48
                    : 58,
              ),
              onInspect: () => widget.onInspect(actor),
            ),
      memberCount: undercover
          ? '${members.length} agents'
          : _individualOrderActor != null
          ? '1 person'
          : '${members.length}/6',
      memberCountLabel: undercover
          ? 'Undercover agents'
          : _individualOrderActor != null
          ? 'Individual assignment'
          : 'Squad members',
      armedCount: '${members.where((p) => p.equippedWeapon != null).length}',
      carCount: '${members.map((p) => p.car?.id).nonNulls.toSet().length}',
    );
  }

  List<Widget> _orderGroups() => [
    for (final (index, icon, label) in <(int, IconData, String)>[
      (0, Icons.account_balance, 'Business'),
      (1, Icons.people, 'Personnel'),
      (2, Icons.campaign, 'Activism'),
      (3, Icons.security, 'Operations'),
    ])
      _railButton(
        icon,
        label,
        _orderBrowser.group == index,
        controller.canNavigate ? () => _openGroup(index) : null,
        key: 'journal-order-group:$index',
      ),
  ];

  Widget _innerRail(bool narrow) {
    final top = [
      _railButton(
        Icons.receipt_long,
        'Reports',
        _showReports && !_orders && widget.detail == null,
        controller.canNavigate
            ? () async {
                _orderBrowser.settleTaskScroll();
                if (phoneLayout(context) && widget.onSection != null) {
                  widget.onSection!(JournalSection.reports.id);
                  return;
                }
                if (await controller.returnToHeadquarters() && mounted) {
                  widget.onCloseInspection?.call();
                  setState(() {
                    _orders = false;
                    _pool = false;
                    _pendingOrder = null;
                    _showReports = true;
                  });
                }
              }
            : null,
        key: 'journal-reports',
        semanticLabel: 'Crew reports',
      ),
      _railButton(
        Icons.assignment,
        'Orders',
        _orders || activityFrame || planning,
        person == null || !controller.canNavigate ? null : _openOrders,
        key: 'journal-orders',
      ),
    ];
    final bottom = [
      _railButton(
        Icons.manage_accounts,
        'Assign to\nsquads',
        _pool || allocating,
        controller.canNavigate
            ? () async {
                widget.onCloseInspection?.call();
                if (await controller.openAllocation(squad?.id)) {
                  if (mounted) {
                    setState(() {
                      _pool = true;
                      _orders = false;
                    });
                  }
                }
              }
            : null,
        key: 'journal-pool',
        semanticLabel: 'Assign to squads',
      ),
      _railButton(
        Icons.assignment_ind,
        'All people',
        console.navigation?.section == 'people' ||
            console.journalProfile != null,
        controller.canNavigate
            ? () async {
                widget.onCloseInspection?.call();
                setState(() {
                  _orders = false;
                  _pool = false;
                  _showReports = false;
                  _personnelTools = false;
                  _pendingOrder = null;
                });
                if (widget.onSection != null) {
                  widget.onSection!(peopleJournalSection);
                } else {
                  await controller.openPersonnelDirectory();
                }
              }
            : null,
        key: 'journal-clipboard',
      ),
      _railButton(
        Icons.directions_car,
        'Vehicles',
        console.navigation?.section == 'vehicles',
        controller.canNavigate && !undercover
            ? () => _openManagementSection('v')
            : null,
        key: 'journal-vehicles',
      ),
      _railButton(
        Icons.inventory_2,
        'Equipment',
        console.navigation?.section == 'equipment',
        controller.canNavigate ? () => _openManagementSection('e') : null,
        key: 'journal-equipment',
      ),
    ];
    if (phoneLayout(context)) {
      final actions = [top.last, ...bottom.reversed, top.first];
      if (MediaQuery.sizeOf(context).width >= 620 * widget.textScale) {
        return _phoneActions(actions);
      }
      return Material(
        color: JournalPalette.inset,
        child: Row(
          children: [
            for (final action in actions.skip(_moreTools ? 3 : 0).take(3))
              Expanded(child: action),
            IconButton(
              tooltip: _moreTools
                  ? 'Show orders and equipment'
                  : 'More crew actions',
              onPressed: () => setState(() => _moreTools = !_moreTools),
              icon: Icon(_moreTools ? Icons.chevron_left : Icons.chevron_right),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      width: widget.textScale > 1.1
          ? 102
          : narrow
          ? 70
          : 78,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: JournalPalette.inset,
          border: Border(left: BorderSide(color: JournalPalette.rule)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...top,
                    const SizedBox(height: 7),
                    if (_orders || activityFrame || planning) ..._orderGroups(),
                  ],
                ),
              ),
            ),
            ...bottom,
          ],
        ),
      ),
    );
  }

  Future<bool> _openManagementSection(String key) async {
    widget.onCloseInspection?.call();
    setState(() {
      _orders = false;
      _pool = false;
      _showReports = false;
      _pendingOrder = null;
    });
    return controller.openSection(key);
  }

  Widget _railButton(
    IconData icon,
    String label,
    bool selected,
    VoidCallback? onTap, {
    required String key,
    String? semanticLabel,
  }) {
    final large = widget.textScale > 1.1;
    final phone = phoneLayout(context);
    final showIcon = !phone && !_compact && !large;
    final orderGroup = key.startsWith('journal-order-group:');
    final primary = key == 'journal-orders' && onTap != null && !selected;
    final background = selected
        ? JournalPalette.binding
        : primary
        ? JournalPalette.ink
        : Colors.transparent;
    final foreground = selected || primary
        ? JournalPalette.card
        : onTap == null
        ? JournalPalette.muted
        : JournalPalette.ink;
    return Tooltip(
      message: semanticLabel ?? label,
      child: Material(
        color: background,
        child: InkWell(
          key: ValueKey(key),
          onTap: onTap,
          focusColor: selected || primary
              ? Colors.white.withValues(alpha: .25)
              : JournalPalette.selected,
          hoverColor: selected || primary
              ? Colors.white.withValues(alpha: .15)
              : JournalPalette.card,
          child: Semantics(
            button: true,
            selected: selected,
            excludeSemantics: true,
            label: semanticLabel ?? label,
            child: Container(
              alignment: Alignment.center,
              constraints: BoxConstraints(minHeight: phone ? 48 : 44),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: JournalPalette.rule)),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: phone ? 5 : 2,
                vertical: showIcon ? 6 : 8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showIcon) ...[
                    Icon(icon, size: orderGroup ? 17 : 21, color: foreground),
                    const SizedBox(height: 3),
                  ],
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: JournalPalette.small.copyWith(
                        fontSize: phone
                            ? 14
                            : large
                            ? 11
                            : 12,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        color: foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  VoidCallback? get _selectedTaskCommand {
    final actor = person;
    final source = controller.headquartersAction('a');
    if (!_normalHeadquarters ||
        actor == null ||
        source?.enabled != true ||
        !personnelAvailableForOrders(actor) ||
        actor.sleeperAgent ||
        (actor.squad != null &&
            actor.squad!.activity.type != ActivityType.none)) {
      return null;
    }
    final revision = console.revision.value;
    return () {
      if (mounted &&
          _normalHeadquarters &&
          identical(actor, person) &&
          revision == console.revision.value &&
          identical(source, controller.headquartersAction('a'))) {
        unawaited(_openOrders());
      }
    };
  }

  Future<void> _openOrders() async {
    if (person == null || !controller.canNavigate) return;
    widget.onCloseInspection?.call();
    setState(() {
      _orders = true;
      _pool = false;
      _showReports = false;
    });
    await _openGroup(_orderBrowser.group, categoryId: _orderBrowser.categoryId);
  }

  Future<void> _openGroup(int group, {String? categoryId}) async {
    _orderBrowser.settleTaskScroll();
    widget.onCloseInspection?.call();
    setState(() {
      _orders = true;
      _pool = false;
      _orderBrowser.group = group;
    });
    _pendingOrder = null;
    final selected = person;
    if (selected == null) return;
    if (group == 3 &&
        !undercover &&
        selected.squad?.activity.type != null &&
        selected.squad!.activity.type != ActivityType.none) {
      return;
    }
    if (!activityFrame && !await controller.openOrders(selected.id)) return;
    if (!mounted || group == 3 && !undercover) return;
    final id = undercover
        ? (group == 0 || group == 3 ? 'sleeper-espionage' : 'sleeper-advocacy')
        : switch (group) {
            0 => 'legal',
            1 => 'acquisition',
            _ => 'activism',
          };
    final categories = console.actions.where(
      (a) =>
          const {
            'activity-category',
            'sleeper-category',
            'sleeper-category-selected',
          }.contains(a.entityType) &&
          a.enabled,
    );
    final category =
        categories.where((a) => a.entityId == categoryId).firstOrNull ??
        categories.where((a) => a.entityId == id).firstOrNull;
    if (category != null) {
      _orderBrowser.categoryId = category.entityId;
      await controller.browseCategory(
        category,
        revision: console.revision.value,
      );
    }
  }

  Future<void> _commitPreparedOrder() async {
    if (!hasPreparedOrder) return;
    final actorId = activityOrderFrame(console)!.actorId;
    final group = _orderBrowser.group;
    final categoryId = _orderBrowser.categoryId;
    final section = widget.section;
    controller.inspectPerson(actorId);
    if (!await controller.commitOrder(
          _pendingOrder!.action,
          revision: _pendingOrder!.revision,
        ) ||
        !mounted) {
      return;
    }
    setState(() => _pendingOrder = null);
    // Only ordinary completion returns to HQ. Required follow-up choices
    // stay with the original skill, crafting, prisoner or other reader.
    if (controller.isHeadquarters &&
        widget.section == section &&
        controller.selectedPerson?.id == actorId &&
        await controller.openOrders(actorId) &&
        mounted) {
      await _openGroup(group, categoryId: categoryId);
    }
  }

  Widget _crewPaper({required bool solo}) => OrganisationCrewRosterView(
    title: solo
        ? 'Today’s assignment'
        : undercover
        ? 'Undercover agents · ${members.length}'
        : _individualOrderActor != null
        ? 'Individual assignment'
        : 'Crew · ${members.length}/6',
    rows: [for (final member in members) _memberView(member, solo: solo)],
    onChooseTask: _hasJob || phoneLayout(context) ? null : _selectedTaskCommand,
    taskActor: solo ? null : person?.name,
    showReorder:
        !undercover &&
        !allocating &&
        !_orders &&
        !activityFrame &&
        !planning &&
        members.length > 1,
    onReorder: controller.headquartersAction('o')?.enabled == true
        ? _gameplayCommand(() => controller.openSection('o'))
        : null,
    showDone: allocating,
    onDone: controller.busy
        ? null
        : () async {
            if (await controller.finishAllocation() && mounted) {
              controller.clearInspection();
              setState(() {
                _pool = false;
                _poolPerson = null;
              });
            }
          },
    canAcceptPerson: (personId) =>
        !controller.busy && !members.any((member) => member.id == personId),
    onTransfer: (personId) => unawaited(controller.assignPerson(personId)),
    hint: _hasJob || phoneLayout(context)
        ? null
        : solo
        ? (_showGuidance ? 'Use Wait a day to carry out your plan.' : null)
        : allocating
        ? 'Drag a name across, or use the arrows to move people.'
        : _showSquadNumberKeys
        ? '1–6: select · repeat: profile · 0: clear'
        : 'Select a name to inspect. Use Assign to squads to change the team.',
  );

  bool get _showSquadNumberKeys =>
      controller.isHeadquarters &&
      controller.canNavigate &&
      widget.section == JournalSection.organisation.id &&
      widget.inspectedPerson == null &&
      !undercover &&
      !allocating;

  String _topSkills(Creature member) {
    final strengths =
        Skill.values.where((skill) => member.skill(skill) > 0).toList()
          ..sort((a, b) {
            final level = member.skill(b).compareTo(member.skill(a));
            return level != 0 ? level : a.displayName.compareTo(b.displayName);
          });
    return strengths.isEmpty
        ? 'No trained skills yet'
        : strengths
              .take(3)
              .map((skill) => '${skill.displayName} ${member.skill(skill)}')
              .join(' · ');
  }

  String _clothingSummary(Creature member) {
    final clothing = member.equippedClothing;
    return clothing == null
        ? 'No equipped clothing'
        : [
            if (clothing.quality > clothing.type.qualityLevels)
              'Tattered Rags'
            else
              clothing.type.name,
            if (clothing.bloody) 'Bloodstained',
            if (clothing.damaged) 'Damaged',
          ].join(' · ');
  }

  String _weaponSummary(Creature member) {
    final weapon = member.equippedWeapon;
    if (weapon == null) return 'Unarmed';
    return '${weapon.type.name}${weapon.type.usesAmmo
        ? weapon.ammo > 0
              ? ' · ${weapon.ammo} rounds loaded'
              : ' · Unloaded'
        : ''}';
  }

  OrganisationCrewMemberView _memberView(
    Creature member, {
    required bool solo,
  }) {
    final squadIndex = game.squad.indexOf(member);
    final numberKey = _showSquadNumberKeys && squadIndex >= 0
        ? '${squadIndex + 1}'
        : null;
    final injury = crewInjurySummary(member);
    final location = member.location?.getName(short: true) ?? 'In hiding';
    final showingOrders = _orders || activityFrame;
    final stacked = phoneLayout(context) || _compact && widget.textScale > 1.1;
    final clothing = member.equippedClothing;
    final clothingSummary = _clothingSummary(member);
    final skillSummary = _topSkills(member);
    bool canSelect() =>
        !controller.busy &&
        !_visitFlow.routing &&
        (console.journalProfile == null ||
            controller.canSelectProfilePerson(member.id)) &&
        (!(_orders || activityFrame) || controller.canNavigate);
    Future<void> select() async {
      if (!canSelect()) return;
      if (person?.id == member.id &&
          (console.journalProfile != null ||
              activityFrame ||
              controller.selectedPersonId == member.id)) {
        return;
      }
      _orderBrowser.settleTaskScroll();
      setState(() => _pendingOrder = null);
      final wasOrders = _orders || activityFrame;
      final categoryId = _orderBrowser.categoryId;
      if (widget.inspectedPerson != null &&
          console.journalProfile == null &&
          !wasOrders) {
        controller.inspectPerson(member.id);
        widget.onInspect(member);
        return;
      }
      widget.onCloseInspection?.call();
      if (console.journalProfile != null) {
        await controller.selectProfilePerson(member.id);
        return;
      }
      controller.inspectPerson(member.id);
      if (wasOrders && await controller.openOrders(member.id)) {
        await _openGroup(_orderBrowser.group, categoryId: categoryId);
      }
    }

    return OrganisationCrewMemberView(
      data: OrganisationCrewMemberData(
        personId: member.id,
        name: member.name,
        selected: person?.id == member.id,
        orderDescription: member.activity.description,
        location: location,
        clothingSummary: clothingSummary,
        clothingWarning:
            clothing == null || clothing.bloody || clothing.damaged,
        skillSummary: skillSummary,
        weaponSummary: _weaponSummary(member),
        hasAssignment: member.activity.type != ActivityType.none,
        numberKey: numberKey,
        injury: injury,
      ),
      showingOrders: showingOrders,
      solo: solo,
      portrait:
          _compact ||
              members.length == 1 ||
              widget.textScale > 1.1 ||
              MediaQuery.sizeOf(context).width < 1150
          ? null
          : CrewPortrait(person: member, size: 42),
      stacked: stacked,
      allocating: allocating,
      juiceBadge: JuiceBadge(person: member, compact: true, showHelp: false),
      onSelect: canSelect() ? () => unawaited(select()) : null,
      onInspect: () => widget.onInspect(member),
      onRemove: controller.busy
          ? null
          : () => controller.assignPerson(member.id),
    );
  }

  Widget _skillsPaper(Creature? actor) {
    final skills = Skill.values.toList()
      ..sort((a, b) => (actor?.skill(b) ?? 0).compareTo(actor?.skill(a) ?? 0));
    return OrganisationSkillsPaperView(
      title: actor == null ? 'Skills' : '${actor.name} · Skills',
      skills: [
        for (final skill in skills)
          OrganisationSkillData(
            id: skill.name,
            label: skill.displayName,
            level: actor?.skill(skill) ?? 0,
            help: skillHelp(skill, actor: actor),
          ),
      ],
    );
  }

  Future<void> _showOrderMechanics(
    ActivityMechanics help, {
    required int revision,
    required int? actorId,
  }) async {
    if (!mounted ||
        _managementDialog ||
        controller.busy ||
        !console.awaitingInput ||
        console.lastKey != null ||
        console.revision.value != revision ||
        person?.id != actorId) {
      return;
    }
    _managementDialog = true;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(widget.textScale)),
          child: OrderMechanicsDialog(
            help: help,
            juiceHint: person == null
                ? null
                : JuiceActivityHint(person: person!, activity: help.type),
            visitReadiness: help.type == ActivityType.visit
                ? SquadReadiness(members)
                : null,
            visitMemberNames: help.type == ActivityType.visit
                ? members.map((member) => member.name).toList()
                : const [],
            onClose: () {
              if (dialogContext.mounted &&
                  ModalRoute.of(dialogContext)?.isCurrent == true) {
                Navigator.of(dialogContext).pop();
              }
            },
          ),
        ),
      );
    } finally {
      _managementDialog = false;
    }
    if (mounted) _restoreInputFocus();
  }

  Widget _jobCard({bool scrollHeading = false}) {
    if (widget.console.recruitmentTarget case final target?) {
      return JournalSurface(
        lined: true,
        padding: const EdgeInsets.all(10),
        child: SingleChildScrollView(
          child: RecruitmentTargetPreview(target: target),
        ),
      );
    }
    if (_requiredEducationActor case final actor?) {
      return _educationChoiceCard(actor);
    }
    final actor = person;
    final revision = console.revision.value;
    final prepared = hasPreparedOrder;
    final previousOrder = actor == null
        ? null
        : controller.organisationReviews.notices
              .where(
                (notice) =>
                    notice.personId == actor.id &&
                    notice.previousActivity != null,
              )
              .firstOrNull;
    final actual = squad?.activity.type == ActivityType.visit
        ? squad!.activity
        : actor?.activity;
    final type = prepared
        ? activityTypeForAction(_pendingOrder!.action)!
        : planning
        ? ActivityType.visit
        : actual?.type ?? ActivityType.none;
    final target = _selectedDestination;
    final help = activityMechanics(
      type,
      actor: type == ActivityType.visit ? null : actor,
      activity: planning
          ? Activity(ActivityType.visit, idString: target?.idString)
          : prepared
          ? null
          : actual,
    );
    final visit = _visitAction;
    final travel = type == ActivityType.visit
        ? (planning ? target : actual?.location)
        : null;
    final notices = travel == null
        ? const <String>[]
        : travelNotices(travel, squad);
    final estimatedIncome = help.calculation?.quantities['estimatedIncome'];
    final hospitalVisit =
        recoveryContext(console)?.scene == RecoveryScene.hospital;
    final atVisitDestination =
        actual?.location != null &&
        actor?.activity.type == ActivityType.visit &&
        actor?.location == actual?.location &&
        console.awaitingInput &&
        console.screen != 'headquarters' &&
        console.screen != 'planning';
    final visitInProgress =
        !prepared &&
        !planning &&
        actual?.type == ActivityType.visit &&
        squad?.id == game.activeSquad?.id &&
        (hospitalVisit || atVisitDestination);
    final calculation = type == ActivityType.visit ? null : help.calculation;
    final clothing = actor?.equippedClothing;
    return OrganisationOrderCard(
      data: OrganisationOrderCardData(
        skillSummary: actor == null ? null : _topSkills(actor),
        weaponSummary: actor == null ? null : _weaponSummary(actor),
        clothingSummary: actor == null ? null : _clothingSummary(actor),
        clothingWarning:
            clothing == null || clothing.bloody || clothing.damaged,
        scope: type == ActivityType.visit
            ? 'Squad order · ${squad?.name ?? 'Squad'}'
            : actor?.name ?? squad?.name ?? 'Squad order',
        title: planning
            ? target == null
                  ? 'Visit a location'
                  : 'Visit ${target.getName()}'
            : !prepared && actual?.type == ActivityType.visit
            ? 'Visit ${actual?.location?.getName() ?? 'a location'}'
            : help.title,
        stateLabel: planning && (target == null || visit?.enabled != true)
            ? target == null
                  ? 'Choose a building on the map'
                  : 'Destination unavailable'
            : prepared || planning
            ? 'Prepared change · confirm to assign'
            : actual?.type == ActivityType.visit
            ? visitInProgress
                  ? 'Visit in progress'
                  : 'Visit queued · advance the day to travel'
            : 'Assigned order',
        prepared: prepared,
        previousOrder:
            !prepared &&
                !activityFrame &&
                !planning &&
                actual?.type == ActivityType.none &&
                actor != null &&
                previousOrder != null
            ? _previousOrderButton(actor, previousOrder)
            : null,
        timing: visitInProgress
            ? hospitalVisit
                  ? 'Choose care or return to headquarters.'
                  : 'Use the location’s services or leave to finish this visit.'
            : help.timing ==
                  'Runs each day until changed, completed or interrupted.'
            ? 'Daily · repeats until changed.'
            : help.timing,
        currentAssignment: prepared && actor != null
            ? 'Currently assigned: ${actual?.description ?? ActivityType.none.label}'
            : null,
        travelNotice:
            !visitInProgress && type == ActivityType.visit && notices.isNotEmpty
            ? travelSuffix(notices).trim()
            : null,
        readinessSummary: type == ActivityType.visit
            ? SquadReadiness(members).summary
            : null,
        calculationResult: calculation == null
            ? null
            : estimatedIncome != null
            ? 'Estimated \$${estimatedIncome.round()}/day'
            : calculation.result,
        cost:
            type != ActivityType.visit &&
                help.cost.isNotEmpty &&
                help.cost != 'No activity fee'
            ? help.cost
            : null,
        risk: type != ActivityType.visit && help.risk.isNotEmpty
            ? switch (type) {
                ActivityType.donations ||
                ActivityType.sellTshirts ||
                ActivityType.sellArt ||
                ActivityType.sellMusic =>
                  'Police risk: heat or indecent clothing.',
                ActivityType.sellDrugs =>
                  'Drug charges, police searches and base raids possible.',
                _ => help.risk,
              }
            : null,
        unavailableReason: help.unavailableReason,
        destinationUnavailableReason:
            planning && visit != null && !visit.enabled && notices.isEmpty
            ? _visitFlow.locationDetails(visit).join(' · ')
            : null,
      ),
      scrollHeading: scrollHeading,
      onEdit: _selectedTaskCommand,
      onDetails: () =>
          _showOrderMechanics(help, revision: revision, actorId: actor?.id),
      showConfirm: prepared || planning,
      onConfirm:
          controller.busy ||
              _visitFlow.routing ||
              (planning && visit?.enabled != true)
          ? null
          : () async {
              if (planning) {
                await _confirmVisit(visit!);
                return;
              }
              await _commitPreparedOrder();
            },
      showFinish: confirmation != null,
      onFinish: controller.busy ? null : () => _dispatch(confirmation!),
      showQueueVisit: !planning && !prepared && _selectedDestination != null,
      onQueueVisit: controller.canNavigate && !undercover && !_visitFlow.routing
          ? _queueSelectedVisit
          : null,
      showCancel: prepared || activityFrame || planning,
      cancelPrepared: prepared || planning,
      onCancel: prepared
          ? () => setState(() => _pendingOrder = null)
          : controller.canNavigate && !_visitFlow.routing
          ? planning
                ? _cancelVisit
                : controller.returnToHeadquarters
          : null,
    );
  }

  Widget _educationChoiceCard(Creature actor) {
    final back = console.actions
        .where((action) => action.key == 'Enter')
        .firstOrNull;
    return JournalSurface(
      key: const ValueKey('journal-job-card'),
      lined: true,
      padding: const EdgeInsets.all(9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            actor.name,
            key: const ValueKey('journal-required-order-actor'),
            style: JournalPalette.heading.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 5),
          const Text('Choose a skill', style: JournalPalette.heading),
          const Text(
            'Awaiting skill choice',
            key: ValueKey('journal-order-state'),
            style: JournalPalette.small,
          ),
          const SizedBox(height: 7),
          Expanded(
            child: SingleChildScrollView(
              child: Text(
                'The skill list is for ${actor.name}. Selecting a skill assigns the order. Cancel keeps ${actor.activity.description}. No time passes while choosing.',
                style: JournalPalette.small,
              ),
            ),
          ),
          if (back != null)
            TextButton.icon(
              key: const ValueKey('journal-cancel-skill-choice'),
              onPressed: !controller.busy && back.enabled
                  ? () => _dispatch(back)
                  : null,
              icon: const Icon(Icons.close, size: 16),
              label: const Text('Cancel skill choice'),
            ),
        ],
      ),
    );
  }

  Widget _contextPage(bool narrow) => JournalSurface(
    padding: const EdgeInsets.all(9),
    child:
        console.screen == 'personnel-directory' &&
            console.journalProfile == null &&
            !console.textInput &&
            widget.inspectedPerson == null
        ? _personnelTools
              ? Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Sort & reorder crew',
                            style: JournalPalette.heading,
                          ),
                        ),
                        TextButton.icon(
                          key: const ValueKey('personnel-back-directory'),
                          onPressed: controller.busy
                              ? null
                              : () => setState(() => _personnelTools = false),
                          icon: const Icon(Icons.arrow_back, size: 16),
                          label: const Text('Back to directory'),
                        ),
                      ],
                    ),
                    Expanded(child: widget.detail ?? const SizedBox.shrink()),
                  ],
                )
              : PersonnelDirectory(
                  people: game.pool,
                  controller: _personnel,
                  enabled: !controller.busy && console.awaitingInput,
                  onClose: () => unawaited(controller.returnToHeadquarters()),
                  onTools: () => setState(() => _personnelTools = true),
                  onOpen: (person) {
                    FocusScope.of(context).unfocus();
                    unawaited(controller.openPersonnelProfile(person.id));
                  },
                )
        : _orders && controller.busy && console.journalProfile == null
        ? _orderContext(narrow)
        : widget.detail != null &&
              console.awaitingInput &&
              (console.textInput || console.navigation == null)
        ? widget.detail!
        : widget.inspectedPerson != null
        ? CrewInspector(
            person: widget.inspectedPerson!,
            onClose: widget.onCloseInspection ?? () {},
            actions: widget.inspectorActions,
            compact: true,
          )
        : widget.detail != null
        ? widget.detail!
        : allocating || _pool
        ? _poolPage()
        : console.screen == 'headquarters' &&
              controller.headquarters?.siege != null
        ? _siegeResponse()
        : _orders || activityFrame || planning
        ? _orderContext(narrow)
        : _showReports || widget.section == JournalSection.reports.id
        ? _reportsContext(narrow)
        : _mapContext(),
  );

  Widget _siegeResponse() {
    final frame = controller.headquarters!;
    final briefing = frame.siege!;
    final revision = console.revision.value;
    return ListView(
      key: const ValueKey('journal-siege-response'),
      children: [
        Text(briefing.title, style: JournalPalette.heading),
        const SizedBox(height: 5),
        Text(briefing.location, style: JournalPalette.small),
        const Divider(height: 20),
        if (briefing.statusLines.isNotEmpty)
          Text(briefing.statusLines.first, style: JournalPalette.body),
        const SizedBox(height: 12),
        for (final key in const ['f', 'g', 'w'])
          if (frame.action(key) case final action?)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                key: ValueKey('journal-siege-action:$key'),
                onPressed: action.enabled && !controller.busy
                    ? () {
                        if (widget.inspectedPerson == null &&
                            identical(controller.headquarters, frame) &&
                            console.screen == 'headquarters') {
                          unawaited(
                            controller.sendAction(action, revision: revision),
                          );
                        }
                      }
                    : null,
                child: Text(action.intentLabel ?? _clean(action.label)),
              ),
            ),
        const SizedBox(height: 5),
        Text(briefing.note, style: JournalPalette.small),
        if (briefing.statusLines.length > 1)
          Material(
            type: MaterialType.transparency,
            child: ExpansionTile(
              key: const PageStorageKey('journal-siege-details'),
              tilePadding: EdgeInsets.zero,
              title: const Text('Siege details', style: JournalPalette.body),
              children: [
                for (final line in briefing.statusLines.skip(1))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(line, style: JournalPalette.body),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _poolPage() => OrganisationCrewPoolView(
    skillSummary: _topSkills,
    clothingSummary: _clothingSummary,
    weaponSummary: _weaponSummary,
    allocationPool: controller.allocationPool,
    members: members,
    sortSkill: _poolSort,
    selectedPersonId: _poolPerson,
    busy: controller.busy,
    blockReason: controller.allocationBlockReason,
    canRemoveMember: (personId) =>
        allocating && members.any((member) => member.id == personId),
    onSortChanged: (skill) => setState(() => _poolSort = skill),
    onSelectPerson: (personId) => setState(() => _poolPerson = personId),
    onTransfer: (personId) => unawaited(controller.assignPerson(personId)),
  );

  Widget _orderContext(bool narrow) {
    final showMap = planning || _orderBrowser.showMap;
    final queued = person?.squad?.activity;
    if (!undercover &&
        !planning &&
        !activityFrame &&
        _orderBrowser.group != 3 &&
        queued != null &&
        queued.type != ActivityType.none) {
      return ListView(
        children: [
          const Text('Daily orders', style: JournalPalette.heading),
          const SizedBox(height: 12),
          Text(
            queued.location == null
                ? 'This crew member has a joint squad operation queued.'
                : 'This crew member’s squad has a visit to ${queued.location!.getName()} queued.',
            style: JournalPalette.body,
          ),
          const SizedBox(height: 8),
          const Text(
            'Cancel the squad’s departure to assign individual daily orders. Keeping the departure carries out the squad visit when you advance the day.',
            style: JournalPalette.small,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const ValueKey('journal-cancel-departure-edit-orders'),
            onPressed:
                controller.canNavigate &&
                    person?.squadId == game.activeSquad?.id
                ? () async {
                    if (await controller.openSection('c') && mounted) {
                      await _openGroup(_orderBrowser.group);
                    }
                  }
                : null,
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('Cancel departure and edit daily orders'),
          ),
        ],
      );
    }
    final browsing = _orderBrowser.project(
      actions: console.actions,
      frame: activityOrderFrame(console),
      busy: controller.busy,
      undercover: undercover,
    );
    final revision = console.revision.value;
    final searching = browsing.searching;
    return OrganisationOrderWorkspace(
      heading: planning
          ? 'Choose a destination'
          : _orderBrowser.showMap
          ? 'Browse destinations'
          : 'Choose a task',
      showMap: showMap,
      onToggleMap: planning
          ? null
          : () {
              _orderBrowser.settleTaskScroll();
              setState(() => _orderBrowser.showMap = !_orderBrowser.showMap);
            },
      search: browsing.catalog.isEmpty
          ? null
          : Padding(
              padding: EdgeInsets.only(
                top: phoneLayout(context) ? 8 : 0,
                bottom: 6,
              ),
              child: TextField(
                key: const ValueKey('journal-order-search'),
                controller: _orderBrowser.search,
                style: JournalPalette.body,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'Search all tasks',
                  hintText: 'Try money, training, recruit or healing',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  suffixIcon: _orderBrowser.search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear task search',
                          onPressed: () {
                            _orderBrowser.search.clear();
                            _searchChanged('');
                          },
                          icon: const Icon(Icons.clear, size: 18),
                        ),
                ),
                onChanged: _searchChanged,
              ),
            ),
      categories: searching
          ? []
          : [
              for (final category in browsing.categories)
                OrganisationOrderCategoryView(
                  label: _clean(category.label),
                  shortcut: category.key,
                  selected: _orderBrowser.categoryId == category.entityId,
                  onSelect: category.enabled && !controller.busy
                      ? () => _browseOrderCategory(category, revision: revision)
                      : null,
                ),
            ],
      taskStorageId: browsing.taskStorageId,
      taskScrollController: _orderBrowser.taskScroll,
      tasks: searching
          ? [
              for (final (category, task) in browsing.results)
                _searchTaskView(category, task, revision: revision),
            ]
          : [
              for (final task in browsing.tasks)
                _taskView(task, revision: revision),
            ],
      leadingTask: !searching && _orderBrowser.group == 3
          ? _visitTaskChoice()
          : null,
      emptyMessage: controller.busy
          ? 'Opening current orders…'
          : searching
          ? 'No matching tasks. Try another word or clear the search.'
          : 'Choose an order group to see its tasks.',
      map: _mapContext(),
    );
  }

  void _searchChanged(String _) {
    _orderBrowser.settleTaskScroll();
    setState(() {
      _pendingOrder = null;
      _orderBrowser.invalidateSearchRequests();
    });
  }

  OrganisationOrderTaskView _searchTaskView(
    ActivityOrderCategory category,
    ActivityOrderTask task, {
    required int revision,
  }) {
    final type = ActivityType.values.byName(task.typeId);
    final actorId = person?.id;
    final help = activityMechanics(type, actor: person);
    return OrganisationOrderTaskView(
      taskId: task.typeId,
      type: type,
      label: _clean(task.label),
      shortcut: '',
      categoryLabel: category.label,
      enabled: task.enabled,
      selected: hasPreparedOrder
          ? _pendingOrder!.action.entityId == task.typeId
          : person?.activity.type == type,
      prepared: hasPreparedOrder,
      onDetails: controller.busy
          ? null
          : () =>
                _showOrderMechanics(help, revision: revision, actorId: actorId),
      summary: help.summary,
      factors: help.factors,
      cost: help.cost,
      unavailableReason: help.unavailableReason,
      compact: _compact,
      showGuidance: _showGuidance,
      onPrepare: !task.enabled || controller.busy
          ? null
          : () async {
              final request = _orderBrowser.beginSearchRequest();
              final actorId = person?.id;
              final action = await controller.resolveOrderSearch(
                category,
                task,
                revision: revision,
              );
              if (!mounted ||
                  !_orderBrowser.isCurrentSearchRequest(request) ||
                  person?.id != actorId ||
                  action == null) {
                return;
              }
              _orderBrowser.settleTaskScroll();
              setState(() {
                _orderBrowser.selectSearchCategory(category);
                _pendingOrder = (
                  action: action,
                  revision: console.revision.value,
                );
              });
              FocusScope.of(context).unfocus();
              _restoreInputFocus();
            },
    );
  }

  // A rendered or cached choice is never authority for a later reader. Capture
  // its observed revision with the action before passing callbacks to views.
  bool _isCurrentOrderChoice(ConsoleAction action, {required int revision}) =>
      mounted &&
      !controller.busy &&
      activityFrame &&
      console.revision.value == revision &&
      console.actions.contains(action) &&
      action.enabled &&
      action.entityCategory == activityOrderFrame(console)!.actorId.toString();

  void _browseOrderCategory(ConsoleAction category, {required int revision}) {
    if (!_isCurrentOrderChoice(category, revision: revision)) return;
    _orderBrowser.settleTaskScroll();
    setState(() {
      _orderBrowser.categoryId = category.entityId;
      _pendingOrder = null;
      _orderBrowser.showMap = false;
    });
    unawaited(controller.browseCategory(category, revision: revision));
  }

  OrganisationOrderTaskView _taskView(
    ConsoleAction action, {
    required int revision,
  }) {
    final type = activityTypeForAction(action)!;
    final actorId = person?.id;
    final help = activityMechanics(type, actor: person);
    final prepared = hasPreparedOrder;
    return OrganisationOrderTaskView(
      taskId: action.entityId,
      type: type,
      label: _clean(action.label),
      shortcut: action.key,
      enabled: action.enabled,
      selected: prepared
          ? activityTypeForAction(_pendingOrder!.action) == type
          : person?.activity.type == type,
      prepared: prepared,
      onDetails: controller.busy
          ? null
          : () =>
                _showOrderMechanics(help, revision: revision, actorId: actorId),
      summary: help.summary,
      factors: help.factors,
      cost: help.cost,
      unavailableReason: help.unavailableReason,
      compact: _compact,
      showGuidance: _showGuidance,
      onPrepare: action.enabled && !controller.busy
          ? () {
              if (!_isCurrentOrderChoice(action, revision: revision)) return;
              setState(() {
                _pendingOrder = (action: action, revision: revision);
                _orderBrowser.showMap = false;
              });
            }
          : null,
    );
  }

  Widget _visitTaskChoice() => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: DecoratedBox(
      decoration: journalTabDecoration(
        selected: false,
        enabled: controller.canNavigate && !undercover,
      ),
      child: TextButton(
        key: const ValueKey('journal-plan-visit'),
        onPressed: controller.canNavigate && !undercover
            ? () {
                _visitFlow.clearTarget(clearSquad: true);
                unawaited(_prepareMapVisit());
              }
            : null,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
          minimumSize: const Size(44, 44),
          shape: const RoundedRectangleBorder(),
        ),
        child: const Row(
          children: [
            JournalOrderIcon(type: ActivityType.visit, size: 28),
            SizedBox(width: 8),
            Expanded(
              child: Text('Visit a location', style: JournalPalette.body),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _reportsContext(bool narrow) {
    if (phoneLayout(context)) {
      return LayoutBuilder(
        builder: (context, bounds) => SingleChildScrollView(
          primary: false,
          child: SizedBox(
            height: bounds.maxHeight.clamp(610.0, double.infinity),
            child: _reportsBody(),
          ),
        ),
      );
    }
    return _reportsBody();
  }

  Widget _reportsBody() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DayReportStrip(
        history: controller.dayHistory,
        archive: true,
        onPlan: controller.canNavigate && !_hasUnconfirmedDraft
            ? _openDailyPlan
            : null,
      ),
      Text(
        'Current orders · ${squad?.name ?? 'Organisation'}',
        style: JournalPalette.heading,
      ),
      const SizedBox(height: 6),
      if (squad?.activity.type == ActivityType.visit)
        Text(squad!.activity.description, style: JournalPalette.body),
      SizedBox(
        height: members.length > 3 ? 144 : 95,
        child: ListView(
          children: [
            for (final member in members)
              InkWell(
                onTap: () async {
                  controller.inspectPerson(member.id);
                  setState(() => _orders = true);
                  await controller.openOrders(member.id);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(member.name, style: JournalPalette.small),
                      ),
                      Expanded(
                        child: Text(
                          member.activity.description,
                          style: JournalPalette.small,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      const Divider(height: 12),
      Expanded(child: _mapContext()),
    ],
  );

  List<Location> _locations() {
    if (planning) {
      return console.actions
          .where(
            (a) => const {'site', 'district', 'city'}.contains(a.entityType),
          )
          .map(
            (a) => <Location>[
              ...game.cities,
              ...game.cities.expand((c) => c.districts),
              ...game.sites,
            ].where((l) => l.idString == a.entityId).firstOrNull,
          )
          .nonNulls
          .toList();
    }
    final city =
        squad?.site?.city ??
        game.activeSafehouse?.city ??
        game.cities.firstOrNull;
    final district = city?.districts
        .where((d) => d.idString == _visitFlow.areaId)
        .firstOrNull;
    if (district != null) {
      return district.sites.where((site) => !site.hidden).toList();
    }
    return city?.districts ?? const [];
  }

  Widget _mapContext() {
    final locations = _locations();
    final city = squad?.site?.city ?? game.activeSafehouse?.city;
    final places = locations.map((location) {
      final action = console.actions
          .where(
            (a) =>
                a.entityId == location.idString &&
                const {'site', 'district', 'city'}.contains(a.entityType),
          )
          .firstOrNull;
      return JournalMapPlace(
        id: location.idString,
        shortcut: planning ? action?.key : null,
        name:
            '${location.getName()}${travelSuffix(travelNotices(location, squad))}',
        mapLabel: !planning && location is District
            ? '${location.name.replaceFirst(RegExp('\\s+${RegExp.escape(location.city.name.split(',').first)}\$'), '')}${travelSuffix(travelNotices(location, squad))}'
            : null,
        // SiteType.name is a display title; EnumName is the stable enum key.
        siteType: location is Site ? EnumName(location.type).name : null,
        kind: location is Site
            ? 'site'
            : location is District
            ? 'district'
            : 'city',
        enabled: !planning || action?.enabled == true,
        current: location == squad?.site || location == squad?.site?.district,
        queued: location.idString == squad?.activity.idString,
        details: [
          if (location is Site) locationPurpose(location.type),
          if (action != null) ..._visitFlow.locationDetails(action),
        ],
      );
    }).toList();
    void select(String id) {
      if (_visitFlow.routing || controller.busy) return;
      final location = locations.where((l) => l.idString == id).firstOrNull;
      if (location == null) return;
      _visitFlow.selectLocation(location);
      if (location is District || location is City) {
        if (planning) {
          final action = console.actions
              .where((a) => a.entityId == id)
              .firstOrNull;
          if (action?.enabled == true) {
            unawaited(_dispatch(action!));
          } else if (action != null) {
            _visitFlow.showUnavailable(action);
          }
        }
      }
    }

    return OrganisationMapView(
      planning: planning,
      compact: _compactMapText,
      places: places,
      selectedId: _visitFlow.targetId,
      title: planning ? 'Select a destination' : city?.name ?? 'City map',
      onSelect: select,
      destination: _selectedDestination == null ? null : _destinationCard(),
      message: _visitFlow.message,
      commands: planning
          ? [
              for (final action in console.actions.where(
                (a) =>
                    !const {
                      'site',
                      'district',
                      'city',
                      'person',
                    }.contains(a.entityType) &&
                    (a.key != 'Enter' || a.label.contains('Back one step')),
              ))
                (
                  label: action.key == 'Enter'
                      ? 'Back one step'
                      : action.entityType == 'intercity-travel'
                      ? 'Other cities${travelSuffix(intercityTravelNotices(squad))}'
                      : _clean(action.label),
                  onPressed: action.enabled && !controller.busy
                      ? () => _dispatch(action)
                      : null,
                ),
            ]
          : const [],
      onCityOverview: _visitFlow.areaId == null
          ? null
          : _visitFlow.cityOverview,
    );
  }

  VoidCallback? get _queueSelectedVisit =>
      _visitFlow.queueCallback(_queueMapVisit);

  void _resetVisitUi() {
    setState(() {
      _pendingOrder = null;
      _pool = false;
      _orders = false;
      _showReports = false;
    });
  }

  Future<void> _prepareMapVisit() => _visitFlow.prepare(
    undercover: undercover,
    onPrepare: _resetVisitUi,
    onPrepared: _restoreInputFocus,
  );

  Future<void> _queueMapVisit() async {
    if (await _visitFlow.queue(
          undercover: undercover,
          onPrepare: _resetVisitUi,
          onPrepared: _restoreInputFocus,
        ) &&
        mounted) {
      setState(() => _orders = false);
      _restoreInputFocus();
    }
  }

  Future<void> _confirmVisit(ConsoleAction action) async {
    if (await _visitFlow.confirm(action) && mounted) {
      setState(() => _orders = false);
      _restoreInputFocus();
    }
  }

  Future<void> _cancelVisit() async {
    if (await _visitFlow.cancel() && mounted) {
      setState(() => _orders = false);
      _restoreInputFocus();
    }
  }

  Widget _destinationCard() {
    final target = _selectedDestination!;
    final cityMapVisit =
        widget.section == JournalSection.cityMaps.id && !planning;
    final canPrepareVisit =
        controller.canNavigate &&
        !_visitFlow.routing &&
        !undercover &&
        squad?.members.isNotEmpty == true &&
        controller.headquarters?.siege == null &&
        controller.headquartersAction('f')?.enabled == true;
    final queued =
        squad?.activity.type == ActivityType.visit &&
        squad?.activity.idString == target.idString;
    return OrganisationDestinationCard(
      compact: _compactMapText,
      cityMapVisit: cityMapVisit,
      name: target.getName(),
      squadName: squad?.name ?? 'No squad selected',
      purpose: locationPurpose(target.type),
      access: locationAccess(target),
      peopleSummary: locationPeopleSummary(target),
      queued: queued && !planning,
      onDetails: () => showLocationDetails(context, target),
      onQueueVisit: canPrepareVisit ? _queueSelectedVisit : null,
    );
  }

  Future<void> _dispatch(ConsoleAction action) async {
    final revision = console.revision.value;
    if (widget.onCloseInspection != null) widget.onCloseInspection!();
    await controller.sendAction(action, revision: revision);
  }

  /// Navigation buttons retain the same draft and stale-callback boundary as
  /// the HQ menu. Resolve fresh source actions only after returning safely.
  VoidCallback? _gameplayCommand(Future<bool> Function() command) {
    if (!controller.canNavigate || _hasUnconfirmedDraft) return null;
    final revision = console.revision.value;
    final campaign = game.gameState;
    return () async {
      if (!mounted ||
          !identical(game.gameState, campaign) ||
          console.revision.value != revision ||
          !controller.canNavigate ||
          _hasUnconfirmedDraft) {
        return;
      }
      widget.onCloseInspection?.call();
      setState(() {
        _orders = false;
        _pool = false;
        _showReports = false;
        _pendingOrder = null;
      });
      await command();
    };
  }

  Future<void> _headquartersCommands() async {
    if (_hasUnconfirmedDraft) return;
    if (!await controller.returnToHeadquarters() || !mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || _hasUnconfirmedDraft) return;
    final revision = console.revision.value;
    final choices = List<ConsoleAction>.of(console.actions);
    final action = await showMenu<ConsoleAction>(
      context: context,
      position: const RelativeRect.fromLTRB(25, 80, 25, 45),
      items: [
        for (final choice in choices)
          PopupMenuItem(
            value: choice,
            enabled: choice.enabled,
            child: Text(_clean(choice.label), style: JournalPalette.body),
          ),
      ],
    );
    if (action != null && mounted && !_hasUnconfirmedDraft) {
      await controller.sendAction(action, revision: revision);
    }
  }

  VoidCallback? get _saveExitCommand {
    if (!controller.canNavigate) return null;
    final revision = console.revision.value;
    return () {
      if (mounted &&
          controller.canNavigate &&
          console.revision.value == revision) {
        unawaited(controller.openSection('x'));
      }
    };
  }

  JournalFooterCommand _footerPrimaryCommand() {
    final unconfirmedDraft = _hasUnconfirmedDraft;
    final revision = console.revision.value;
    final ledger = ledgerReportFrame(console);
    final detailOwnsContinue =
        console.eventMessage == null &&
        (console.legislation != null || ledger != null && !ledger.management);
    final continueAction = ledger != null && !ledger.management
        ? ledger.closeAction
        : console.actions
              .where(
                (action) => RegExp(
                  r'^(continue\b|press .+ to continue\b)',
                  caseSensitive: false,
                ).hasMatch(_clean(action.label)),
              )
              .firstOrNull;
    final acknowledgement =
        console.eventMessage != null ||
        console.screen == 'article' && console.article != null ||
        console.screen == 'full_map' ||
        console.actions.isEmpty &&
            console.awaitingInput &&
            !controller.canNavigate;
    final continuing =
        !console.textInput && (acknowledgement || continueAction != null);
    final canContinue =
        continuing &&
        console.awaitingInput &&
        !controller.busy &&
        (continueAction?.enabled ?? true);
    final directHQ = console.screen == 'headquarters';
    final wait =
        controller.headquartersAction('w') ??
        (directHQ
            ? console.actions.where((action) => action.key == 'w').firstOrNull
            : null);
    final known = controller.headquarters != null || directHQ;
    final label = unconfirmedDraft
        ? 'Confirm or cancel draft'
        : continuing
        ? console.screen == 'full_map'
              ? 'Back to operation'
              : 'Continue'
        : known
        ? wait == null
              ? 'Day advance unavailable'
              : _clean(wait.label)
        : 'Return to planning';
    VoidCallback? onPressed;
    if (!unconfirmedDraft) {
      if (continuing && canContinue) {
        onPressed = () {
          // Retained callbacks must not answer a replacement source reader.
          if (console.revision.value != revision ||
              !console.awaitingInput ||
              console.textInput ||
              controller.busy ||
              _hasUnconfirmedDraft ||
              continueAction != null &&
                  !console.actions.contains(continueAction)) {
            return;
          }
          widget.onAction(continueAction?.key ?? 'Enter');
          _restoreInputFocus();
        };
      } else if (!continuing && controller.canNavigate) {
        if (!known) {
          onPressed = () {
            if (mounted &&
                controller.canNavigate &&
                console.revision.value == revision &&
                !_hasUnconfirmedDraft) {
              unawaited(controller.returnToHeadquarters());
            }
          };
        } else if (wait?.enabled == true) {
          onPressed = () async {
            if (!mounted ||
                !controller.canNavigate ||
                console.revision.value != revision ||
                _hasUnconfirmedDraft) {
              return;
            }
            await controller.openSection(wait!.key);
            _restoreInputFocus();
          };
        }
      }
    }
    return (
      label: label,
      shortcut: unconfirmedDraft
          ? null
          : continuing
          ? continueAction?.key ?? 'Enter'
          : _headquartersShortcut('w'),
      continuing: continuing,
      detailOwnsContinue: detailOwnsContinue,
      onPressed: onPressed,
    );
  }

  Widget _footer(bool narrow) {
    final unconfirmedDraft = _hasUnconfirmedDraft;
    final directHQ = console.screen == 'headquarters';
    final cancel =
        controller.headquartersAction('c') ??
        (directHQ
            ? console.actions.where((action) => action.key == 'c').firstOrNull
            : null);
    return OrganisationFooterView(
      narrow: narrow,
      dateFunds:
          '${game.day} ${getMonth(game.month).substring(0, 3)} ${game.year}  ·  \$${game.ledger.funds}',
      textScale: widget.textScale,
      saveShortcut: _headquartersShortcut('x'),
      primary: _footerPrimaryCommand(),
      onHeadquartersCommands: controller.canNavigate && !unconfirmedDraft
          ? _headquartersCommands
          : null,
      onSaveExit: _saveExitCommand,
      cancelDepartureLabel: cancel?.enabled == true
          ? _clean(cancel!.label)
          : null,
      onCancelDeparture: controller.canNavigate && cancel?.enabled == true
          ? () => controller.openSection(cancel!.key)
          : null,
      onTextScale: widget.onTextScale,
      onClassic: widget.onClassic,
    );
  }

  String _clean(String label) =>
      stripConsoleColors(label)
          .replaceFirst(RegExp(r'^\(?[A-Za-z0-9?]+\s*[-–:]\s*'), '')
          .trim();

  void _restoreInputFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          console.awaitingInput &&
          !console.textInput &&
          (ModalRoute.of(context)?.isCurrent ?? true)) {
        Focus.maybeOf(context)?.requestFocus();
      }
    });
  }
}
