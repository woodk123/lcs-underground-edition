import 'package:flutter/material.dart';
import 'package:lcs_new_age/creature/attributes.dart';
import 'package:lcs_new_age/creature/creature.dart';
import 'package:lcs_new_age/creature/skills.dart';
import 'package:lcs_new_age/engine/console.dart';
import 'package:lcs_new_age/engine/creation_context.dart';
import 'package:lcs_new_age/modern/age_help.dart';
import 'package:lcs_new_age/modern/attribute_help.dart';
import 'package:lcs_new_age/modern/creation_bonus_help.dart';
import 'package:lcs_new_age/modern/crew_portrait.dart';
import 'package:lcs_new_age/modern/journal_shortcuts.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';
import 'package:lcs_new_age/modern/skill_help.dart';

const _effectAttributes = {
  'Strength': Attribute.strength,
  'Agility': Attribute.agility,
  'Intelligence': Attribute.intelligence,
  'Int': Attribute.intelligence,
  'Charisma': Attribute.charisma,
  'Wisdom': Attribute.wisdom,
  'Heart': Attribute.heart,
};
final _effectSkills = {
  for (final skill in Skill.values) skill.displayName: skill,
};
final _effectNames = [..._effectAttributes.keys, ..._effectSkills.keys]
  ..sort((a, b) => b.length.compareTo(a.length));
final _effectPattern = RegExp(
  r'(?:[-+−]\d+\s+)?\b(' + _effectNames.map(RegExp.escape).join('|') + r')\b',
);
final _effectClausePattern = RegExp(r'[-+−]\d+\s+[^,]+');

/// A printed founding record for the original campaign and founder readers.
/// Selections dispatch one existing key. Reading the dossier never dispatches,
/// rolls, constructs a new person or trains the founder. Portrait choices are
/// dispatched to the identity reader as explicit cosmetic actions.
class JournalCreationPage extends StatefulWidget {
  const JournalCreationPage({
    super.key,
    required this.console,
    required this.context,
    required this.onAction,
    required this.inputBar,
    this.onHelp,
    this.readingControl,
  });

  final Console console;
  final CreationContext context;
  final ValueChanged<String> onAction;
  final Widget inputBar;
  final VoidCallback? onHelp;
  final Widget? readingControl;

  @override
  State<JournalCreationPage> createState() => _JournalCreationPageState();
}

class _JournalCreationPageState extends State<JournalCreationPage> {
  final _mainScroll = ScrollController();
  final _dossierScroll = ScrollController();
  int? _sentRevision;
  bool _showRecord = false;

  @override
  void didUpdateWidget(JournalCreationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.console, widget.console)) _sentRevision = null;
    if (oldWidget.context.stage != widget.context.stage ||
        oldWidget.context.step != widget.context.step ||
        oldWidget.context.portraitChoices.values.firstOrNull !=
            widget.context.portraitChoices.values.firstOrNull) {
      _showRecord = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _mainScroll.hasClients) _mainScroll.jumpTo(0);
      });
    }
  }

  @override
  void dispose() {
    _mainScroll.dispose();
    _dossierScroll.dispose();
    super.dispose();
  }

  ConsoleAction? _action(String key) {
    final normalized = normalizeConsoleKey(key);
    return widget.console.actions
        .where((action) => action.key == key || action.key == normalized)
        .firstOrNull;
  }

  VoidCallback? _dispatch(
    String key,
    int revision,
    CreationContext creation, {
    bool acknowledge = false,
  }) {
    final console = widget.console;
    final action = _action(key);
    final emptyAcknowledgement = acknowledge && console.actions.isEmpty;
    if (!console.awaitingInput ||
        !identical(console.creation, creation) ||
        _sentRevision == revision ||
        action?.enabled == false ||
        action == null && !emptyAcknowledgement) {
      return null;
    }
    return () {
      if (!mounted ||
          console.revision.value != revision ||
          !identical(console.creation, creation) ||
          !console.awaitingInput ||
          _sentRevision == revision ||
          (console.nextKeyEvent?.isCompleted ?? false)) {
        return;
      }
      if (action != null) {
        if (!console.actions.contains(action) ||
            !action.enabled ||
            !identical(_action(key), action)) {
          return;
        }
      } else if (!emptyAcknowledgement || console.actions.isNotEmpty) {
        return;
      }
      _sentRevision = revision;
      widget.onAction(action?.key ?? 'Enter');
    };
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: buildJournalTheme(),
    child: AnimatedBuilder(
      animation: widget.console.revision,
      builder: (context, _) => LayoutBuilder(
        builder: (context, bounds) {
          final creation = widget.context;
          final revision = widget.console.revision.value;
          final narrow = bounds.maxWidth < 1100;
          final margin = narrow ? 10.0 : 16.0;
          final dossierWidth = (bounds.maxWidth * .30).clamp(246.0, 410.0);
          final footerChoices = creation.choices
              .where(
                (choice) =>
                    normalizeConsoleKey(choice.key) == 'Enter' ||
                    creation.portraitChoices.isNotEmpty,
              )
              .toList();
          final answers = creation.choices
              .where(
                (choice) =>
                    normalizeConsoleKey(choice.key) != 'Enter' &&
                    creation.portraitChoices.isEmpty,
              )
              .toList();
          if (phoneLayout(context)) {
            return _phonePage(
              creation,
              answers,
              footerChoices,
              revision,
              bounds,
            );
          }
          return ColoredBox(
            key: const ValueKey('journal-creation-page'),
            color: JournalPalette.desk,
            child: Padding(
              padding: EdgeInsets.all(margin),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1600),
                  child: DecoratedBox(
                    decoration: journalPaperDecoration(),
                    child: DefaultTextStyle.merge(
                      style: JournalPalette.body,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _masthead(creation, narrow),
                          const Divider(
                            height: 4,
                            thickness: 4,
                            color: JournalPalette.ink,
                          ),
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _mainPage(
                                    creation,
                                    answers,
                                    revision,
                                    narrow,
                                  ),
                                ),
                                const VerticalDivider(
                                  width: 1,
                                  thickness: 1,
                                  color: JournalPalette.ink,
                                ),
                                SizedBox(
                                  width: dossierWidth,
                                  child: creation.founder == null
                                      ? creation.portraitId != null
                                            ? _portraitChooser(
                                                creation,
                                                revision,
                                              )
                                            : _chapterNotes(creation)
                                      : _founderDossier(
                                          creation,
                                          creation.founder!,
                                        ),
                                ),
                              ],
                            ),
                          ),
                          if (creation.stage != CreationStage.name) ...[
                            const Divider(
                              height: 2,
                              thickness: 2,
                              color: JournalPalette.ink,
                            ),
                            _footer(creation, footerChoices, revision),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _phonePage(
    CreationContext creation,
    List<CreationChoice> answers,
    List<CreationChoice> footer,
    int revision,
    BoxConstraints bounds,
  ) {
    final portraits = creation.portraitChoices.isNotEmpty;
    final naming = creation.stage == CreationStage.name;
    final record = _showRecord && !portraits;
    final short = bounds.maxHeight < 285;
    return Material(
      key: const ValueKey('journal-creation-page'),
      color: JournalPalette.page,
      child: DefaultTextStyle(
        style: JournalPalette.body,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!short || record)
              Row(
                children: [
                  if (!portraits)
                    IconButton(
                      tooltip: record ? 'Back to choices' : 'Founding record',
                      onPressed: () => setState(() => _showRecord = !record),
                      icon: Icon(
                        record ? Icons.arrow_back : Icons.badge_outlined,
                      ),
                    ),
                  Expanded(
                    child: Text(
                      record ? 'Founding record' : creation.title,
                      key: const ValueKey('creation-title'),
                      style: JournalPalette.title.copyWith(fontSize: 20),
                    ),
                  ),
                  if (creation.step != null && creation.totalSteps != null)
                    Text(
                      '${creation.step}/${creation.totalSteps}',
                      key: const ValueKey('creation-step'),
                      style: JournalPalette.heading.copyWith(
                        color: JournalPalette.binding,
                      ),
                    ),
                  if (!portraits && widget.onHelp != null)
                    IconButton(
                      tooltip: 'Field guide',
                      onPressed: widget.onHelp,
                      icon: const Icon(Icons.menu_book_outlined),
                    ),
                ],
              ),
            const Divider(
              height: 3,
              thickness: 3,
              color: JournalPalette.binding,
            ),
            Expanded(
              key: const ValueKey('phone-creation-body'),
              child: record
                  ? creation.founder == null
                        ? _chapterNotes(creation)
                        : _founderDossier(creation, creation.founder!)
                  : _mainPage(creation, answers, revision, true),
            ),
            if (!short || !naming)
              Material(
                color: JournalPalette.inset,
                child: Row(
                  children: [
                    if (!portraits && widget.readingControl != null)
                      widget.readingControl!,
                    if (record)
                      Expanded(
                        child: FilledButton(
                          onPressed: () => setState(() => _showRecord = false),
                          child: const Text('Back to choices'),
                        ),
                      )
                    else if (portraits)
                      for (final choice in footer)
                        Expanded(
                          child: TextButton(
                            onPressed: _dispatch(
                              choice.key,
                              revision,
                              creation,
                            ),
                            child: Text(
                              choice.label,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                    else if (!naming &&
                        (footer.isNotEmpty || creation.choices.isEmpty))
                      Expanded(
                        child: FilledButton(
                          key: const ValueKey('creation-continue'),
                          onPressed: _dispatch(
                            footer.firstOrNull?.key ?? 'Enter',
                            revision,
                            creation,
                            acknowledge: footer.isEmpty,
                          ),
                          child: Text(footer.firstOrNull?.label ?? 'Continue'),
                        ),
                      )
                    else if (!naming)
                      const Expanded(
                        child: Text(
                          'Choosing an answer makes it final.',
                          style: JournalPalette.small,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _masthead(CreationContext creation, bool narrow) => Padding(
    padding: EdgeInsets.symmetric(horizontal: narrow ? 14 : 22, vertical: 14),
    child: Row(
      children: [
        SizedBox.square(
          dimension: MediaQuery.textScalerOf(context).scale(narrow ? 50 : 60),
          child: ColoredBox(
            color: JournalPalette.binding,
            child: Center(
              child: Text(
                _folio(creation.stage),
                semanticsLabel:
                    'Part ${creation.stage.index + 1} of ${CreationStage.values.length}',
                style: JournalPalette.title.copyWith(
                  color: JournalPalette.card,
                  fontSize: narrow ? 32 : 38,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  creation.title,
                  key: const ValueKey('creation-title'),
                  style: JournalPalette.title.copyWith(
                    fontSize: narrow ? 29 : 34,
                  ),
                ),
              ),
              if (creation.subtitle.isNotEmpty)
                Text(
                  creation.subtitle,
                  style: JournalPalette.body.copyWith(
                    color: JournalPalette.muted,
                  ),
                ),
            ],
          ),
        ),
        if (creation.step != null && creation.totalSteps != null) ...[
          const SizedBox(width: 12),
          Text(
            '${creation.step} / ${creation.totalSteps}',
            key: const ValueKey('creation-step'),
            style: JournalPalette.title.copyWith(
              color: JournalPalette.binding,
              fontSize: narrow ? 26 : 32,
            ),
          ),
        ],
        if (creation.stage == CreationStage.name) ...[
          if (widget.readingControl != null) widget.readingControl!,
          if (widget.onHelp != null)
            IconButton(
              tooltip: 'Field guide',
              onPressed: widget.onHelp,
              icon: const Icon(Icons.menu_book_outlined, size: 20),
            ),
        ],
      ],
    ),
  );

  Widget _mainPage(
    CreationContext creation,
    List<CreationChoice> answers,
    int revision,
    bool narrow,
  ) => Padding(
    padding: EdgeInsets.fromLTRB(narrow ? 14 : 22, 14, 10, 14),
    child: Scrollbar(
      controller: _mainScroll,
      thumbVisibility: true,
      child: LayoutBuilder(
        builder: (context, bounds) => SingleChildScrollView(
          controller: _mainScroll,
          key: const ValueKey('creation-main-scroll'),
          primary: false,
          padding: const EdgeInsets.only(right: 8),
          child:
              creation.stage == CreationStage.background &&
                  creation.body.isNotEmpty &&
                  answers.isEmpty &&
                  creation.fields.isEmpty
              ? _fateExcerpt(creation, bounds.maxHeight)
              : _form(creation, answers, revision, narrow),
        ),
      ),
    ),
  );

  // Fate provides one first-person answer in place of the five choices.
  Widget _fateExcerpt(CreationContext creation, double height) =>
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(
                    '“',
                    style: JournalPalette.title.copyWith(
                      fontFamily: JournalPalette.serif,
                      color: JournalPalette.binding,
                      fontSize: 84,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (creation.prompt.isNotEmpty) ...[
                        Text(
                          creation.prompt,
                          key: const ValueKey('creation-prompt'),
                          style: JournalPalette.title.copyWith(
                            color: JournalPalette.binding,
                            fontSize: 26,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      for (
                        var index = 0;
                        index < creation.body.length;
                        index++
                      ) ...[
                        if (index == 1) ...[
                          const Divider(
                            height: 24,
                            thickness: 2,
                            color: JournalPalette.ink,
                          ),
                          _effects(
                            creation.body[index],
                            key: 'fate',
                            actor: creation.founder,
                            bonuses: creation.pendingBonuses,
                            style: JournalPalette.heading.copyWith(
                              color: JournalPalette.olive,
                            ),
                          ),
                        ] else
                          Text(
                            creation.body[index],
                            style: JournalPalette.body.copyWith(
                              fontFamily: JournalPalette.serif,
                              fontSize: 26,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _form(
    CreationContext creation,
    List<CreationChoice> answers,
    int revision,
    bool narrow,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (phoneLayout(context)) ...[
        if (creation.subtitle.isNotEmpty) ...[
          Text(creation.subtitle, style: JournalPalette.body),
          const SizedBox(height: 10),
        ],
        if (creation.portraitId != null &&
            creation.portraitChoices.isEmpty &&
            creation.founder == null)
          _portraitChooser(creation, revision),
      ],
      if (creation.portraitChoices.isNotEmpty)
        LayoutBuilder(
          builder: (context, bounds) {
            final columns = (bounds.maxWidth / 160).floor().clamp(1, 4);
            final entries = creation.portraitChoices.entries.toList();
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final entry in entries)
                  SizedBox(
                    width: (bounds.maxWidth - (columns - 1) * 10) / columns,
                    child: OutlinedButton(
                      key: ValueKey('creation-select-portrait:${entry.value}'),
                      onPressed: _dispatch(entry.key, revision, creation),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.all(7),
                        backgroundColor: entry.value == creation.portraitId
                            ? JournalPalette.selected
                            : JournalPalette.card,
                      ),
                      child: Column(
                        children: [
                          ExcludeSemantics(
                            child: FounderPortraitPreview(
                              portraitId: entry.value,
                              size: 96,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 5,
                            alignment: WrapAlignment.center,
                            children: [
                              Text(
                                '${entry.key} · Portrait ${entry.value + 1}',
                              ),
                              if (entry.value == creation.portraitId)
                                const Icon(
                                  Icons.check,
                                  size: 18,
                                  semanticLabel: 'Current',
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      if (creation.prompt.isNotEmpty) ...[
        Text(
          creation.prompt,
          key: const ValueKey('creation-prompt'),
          style: JournalPalette.heading.copyWith(
            fontFamily: JournalPalette.serif,
            fontSize: narrow ? 20 : 23,
          ),
        ),
        const SizedBox(height: 13),
      ],
      if (creation.stage == CreationStage.name)
        KeyedSubtree(
          key: const ValueKey('creation-name-input'),
          child: widget.inputBar,
        ),
      for (var index = 0; index < creation.body.length; index++) ...[
        Text(creation.body[index], style: _narrativeStyle(creation, index)),
        const SizedBox(height: 14),
      ],
      for (final field in creation.fields) ...[
        _field(field, creation, revision),
        const Divider(height: 1, color: JournalPalette.rule),
      ],
      if (answers.isNotEmpty) ...[
        const Divider(height: 1, color: JournalPalette.ink),
        for (final answer in answers) ...[
          _answer(answer, creation, revision),
          const Divider(height: 1, color: JournalPalette.rule),
        ],
      ],
    ],
  );

  TextStyle _narrativeStyle(CreationContext creation, int index) {
    if (creation.stage != CreationStage.briefing) {
      return JournalPalette.body.copyWith(fontSize: 17);
    }
    if (index == 0) {
      return JournalPalette.title.copyWith(
        fontSize: 32,
        color: JournalPalette.binding,
      );
    }
    return JournalPalette.body.copyWith(
      fontFamily: JournalPalette.serif,
      fontSize: 16,
      height: 1.6,
      fontWeight: index == creation.body.length - 1
          ? FontWeight.w700
          : FontWeight.w400,
    );
  }

  ButtonStyle _rowStyle({double vertical = 12}) =>
      OutlinedButton.styleFrom(
        backgroundColor: Colors.transparent,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: vertical),
        alignment: Alignment.centerLeft,
      ).copyWith(
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? const BorderSide(color: JournalPalette.binding, width: 2)
              : BorderSide.none,
        ),
      );

  Widget _field(CreationField field, CreationContext creation, int revision) {
    final activate = _dispatch(field.key, revision, creation);
    final action = _action(field.key);
    final generatedName =
        creation.stage == CreationStage.identity &&
        const {'a', 'b'}.contains(normalizeConsoleKey(field.key));
    final setup = creation.stage == CreationStage.setup;
    final enlarged = MediaQuery.textScalerOf(context).scale(14) > 17;
    final fieldStyle = JournalPalette.body.copyWith(
      fontSize: setup ? 14 : 13,
      height: 1.3,
    );
    return Semantics(
      hint: action == null
          ? null
          : 'Keyboard shortcut: ${journalShortcutSpokenLabel(action.key)}',
      child: OutlinedButton(
        key: ValueKey('creation-field:${field.key}'),
        onPressed: activate,
        style: _rowStyle(
          vertical: setup
              ? 20
              : enlarged
              ? 6
              : 12,
        ),
        child: Row(
          children: [
            if (action != null) ...[
              JournalShortcutBadge(shortcut: action.key),
              const SizedBox(width: 15),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    field.label,
                    style: fieldStyle.copyWith(
                      color: JournalPalette.binding,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    field.value,
                    style: JournalPalette.heading.copyWith(
                      fontFamily: JournalPalette.serif,
                      fontSize: setup ? 22 : 18,
                    ),
                  ),
                  if (field.description.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      field.description,
                      style: fieldStyle.copyWith(
                        color: JournalPalette.muted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (action != null)
              Icon(
                generatedName ? Icons.refresh : Icons.sync,
                size: 21,
                color: JournalPalette.ink,
              ),
          ],
        ),
      ),
    );
  }

  Widget _answer(
    CreationChoice answer,
    CreationContext creation,
    int revision,
  ) => OutlinedButton(
    key: ValueKey('creation-choice:${answer.key}'),
    onPressed: _dispatch(answer.key, revision, creation),
    style: _rowStyle(),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          color: JournalPalette.ink,
          child: Text(
            answer.key.toUpperCase(),
            style: JournalPalette.body.copyWith(
              fontWeight: FontWeight.w700,
              color: JournalPalette.card,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                answer.label,
                style: JournalPalette.body.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (answer.description.isNotEmpty) ...[
                const SizedBox(height: 7),
                _effects(
                  answer.description,
                  key: answer.key,
                  prefix: 'Effects: ',
                  actor: creation.founder,
                  bonuses: answer.bonuses,
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  /// Match display labels only to attach passive help. The source reader still
  /// owns every effect and choice; no bonus is calculated or applied here.
  Widget _effects(
    String description, {
    required String key,
    Creature? actor,
    CreationBonuses? bonuses,
    String prefix = '',
    TextStyle? style,
  }) {
    final textStyle =
        style ?? JournalPalette.small.copyWith(color: JournalPalette.olive);
    final spans = <InlineSpan>[TextSpan(text: prefix)];
    final preview = actor != null && bonuses != null
        ? CreationBonusPreview(actor, bonuses)
        : null;
    var offset = 0;
    for (final clause in _effectClausePattern.allMatches(description)) {
      for (final match in _effectPattern.allMatches(clause.group(0)!)) {
        final start = clause.start + match.start;
        spans.add(TextSpan(text: description.substring(offset, start)));
        final name = match.group(1)!;
        final text = Text(
          match.group(0)!,
          style: textStyle.copyWith(
            decoration: TextDecoration.underline,
            decorationStyle: TextDecorationStyle.dotted,
          ),
        );
        final skill = _effectSkills[name];
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: preview != null
                ? MechanicsTooltip(
                    message: skill != null
                        ? preview.skill(skill)
                        : preview.attribute(_effectAttributes[name]!),
                    child: text,
                  )
                : skill != null
                ? SkillTooltip(skill: skill, actor: actor, child: text)
                : AttributeTooltip(
                    attribute: _effectAttributes[name]!,
                    actor: actor,
                    child: text,
                  ),
          ),
        );
        offset = clause.start + match.end;
      }
    }
    spans.add(TextSpan(text: description.substring(offset)));
    return Semantics(
      key: ValueKey('creation-effects:$key'),
      label: '$prefix$description',
      excludeSemantics: true,
      // WidgetSpan scales its entire child automatically. Scale the surrounding
      // paragraph explicitly instead, leaving the text and popup to each apply
      // the reading preference once, without transforming the tooltip overlay.
      child: Text.rich(
        TextSpan(children: spans),
        textScaler: TextScaler.noScaling,
        style: textStyle.copyWith(
          fontSize: MediaQuery.textScalerOf(context).scale(textStyle.fontSize!),
        ),
      ),
    );
  }

  Widget _portraitChooser(CreationContext creation, int revision) =>
      SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Founder portrait', style: JournalPalette.title),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, bounds) => Center(
                child: FounderPortraitPreview(
                  key: const ValueKey('creation-portrait-preview'),
                  portraitId: creation.portraitId!,
                  size: phoneLayout(context)
                      ? 132
                      : bounds.maxWidth.clamp(120.0, 245.0),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (creation.portraitSelectKey case final key?)
              OutlinedButton(
                key: const ValueKey('creation-select-portrait'),
                onPressed: _dispatch(key, revision, creation),
                child: _portraitCommand('Select portrait', key),
              ),
            if (creation.portraitRerollKey case final key?) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                key: const ValueKey('creation-reroll-portrait'),
                onPressed: _dispatch(key, revision, creation),
                child: _portraitCommand('Reroll portrait', key),
              ),
            ],
          ],
        ),
      );

  Widget _portraitCommand(String label, String key) {
    final action = _action(key);
    return Row(
      children: [
        Expanded(child: Text(label)),
        if (action != null) JournalShortcutBadge(shortcut: action.key),
      ],
    );
  }

  Widget _chapterNotes(CreationContext creation) => SingleChildScrollView(
    primary: false,
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1.65,
          child: Image.asset(
            'assets/modern/press_cover.webp',
            alignment: const Alignment(0, -.64),
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(height: 18),
        const Text('Founding record', style: JournalPalette.title),
        const Divider(height: 14, thickness: 2, color: JournalPalette.ink),
        for (final stage in CreationStage.values) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Text(
                  _folio(stage),
                  style: JournalPalette.title.copyWith(
                    fontSize: 18,
                    color: stage == creation.stage
                        ? JournalPalette.binding
                        : JournalPalette.muted,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    _chapter(stage),
                    style: JournalPalette.body.copyWith(
                      fontSize: 16,
                      color: stage == creation.stage
                          ? JournalPalette.binding
                          : JournalPalette.ink,
                      fontWeight: stage == creation.stage
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
                if (stage == creation.stage)
                  const Icon(
                    Icons.arrow_back,
                    size: 18,
                    color: JournalPalette.binding,
                    semanticLabel: 'Current part',
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: JournalPalette.rule),
        ],
      ],
    ),
  );

  Widget _founderDossier(CreationContext creation, Creature founder) {
    final skills = Skill.values.toList()
      ..sort((a, b) {
        final level = founder.skill(b).compareTo(founder.skill(a));
        return level == 0 ? a.displayName.compareTo(b.displayName) : level;
      });
    final showAge =
        creation.stage != CreationStage.background || (creation.step ?? 1) > 1;
    return Padding(
      key: const ValueKey('creation-founder-dossier'),
      padding: const EdgeInsets.all(12),
      child: Scrollbar(
        controller: _dossierScroll,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _dossierScroll,
          primary: false,
          key: const ValueKey('creation-dossier-scroll'),
          padding: const EdgeInsets.only(right: 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Founder dossier', style: JournalPalette.title),
              const SizedBox(height: 11),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CrewPortrait(person: founder, size: 81, showStatus: false),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          founder.name.isEmpty ? 'Your founder' : founder.name,
                          key: const ValueKey('creation-founder-name'),
                          style: JournalPalette.heading,
                        ),
                        if (showAge)
                          Text(
                            'Age ${founder.age}',
                            key: const ValueKey('creation-founder-age'),
                            style: JournalPalette.small,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Attributes', style: JournalPalette.heading),
              const Divider(height: 12, color: JournalPalette.ink),
              if (showAge) ...[
                AgeEffects(person: founder),
                const SizedBox(height: 12),
              ],
              _statTable([
                for (final attribute in Attribute.values)
                  AttributeTooltip(
                    attribute: attribute,
                    actor: founder,
                    child: _statEntry(
                      _capitalized(attribute.name),
                      founder.attribute(attribute),
                      valueKey: ValueKey(
                        'creation-attribute:${attribute.name}',
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 14),
              const Text('Skills', style: JournalPalette.heading),
              const Divider(height: 12, color: JournalPalette.ink),
              _statTable([
                for (final skill in skills)
                  SkillTooltip(
                    key: ValueKey('creation-skill:${skill.name}'),
                    skill: skill,
                    actor: founder,
                    child: _statEntry(skill.displayName, founder.skill(skill)),
                  ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statTable(List<Widget> entries) => LayoutBuilder(
    builder: (context, bounds) {
      final columns =
          bounds.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 260
          ? 2
          : 1;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < entries.length; index += columns)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: entries[index]),
                  if (columns == 2) ...[
                    const SizedBox(width: 14),
                    Expanded(
                      child: index + 1 < entries.length
                          ? entries[index + 1]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
        ],
      );
    },
  );

  Widget _statEntry(String label, int value, {Key? valueKey}) => Semantics(
    label: '$label: $value',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(child: Text(label, style: JournalPalette.small)),
        const SizedBox(width: 6),
        Text(
          '$value',
          key: valueKey,
          style: JournalPalette.small.copyWith(
            color: JournalPalette.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget _footer(
    CreationContext creation,
    List<CreationChoice> continues,
    int revision,
  ) => creation.portraitChoices.isNotEmpty
      ? Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final choice in continues)
                OutlinedButton(
                  onPressed: _dispatch(choice.key, revision, creation),
                  child: Text(choice.label),
                ),
            ],
          ),
        )
      : Padding(
          key: const ValueKey('creation-footer'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              if (widget.onHelp != null)
                IconButton(
                  tooltip: 'Field guide',
                  onPressed: widget.onHelp,
                  icon: const Icon(Icons.menu_book_outlined, size: 20),
                ),
              if (widget.readingControl != null) widget.readingControl!,
              Expanded(
                child: Text(_footerNote(creation), style: JournalPalette.small),
              ),
              if (continues.isNotEmpty)
                FilledButton.icon(
                  key: const ValueKey('creation-continue'),
                  onPressed: _dispatch(continues.first.key, revision, creation),
                  icon: const JournalShortcutBadge(
                    shortcut: 'Enter',
                    primary: true,
                  ),
                  label: Text(continues.first.label),
                )
              else if (creation.choices.isEmpty)
                FilledButton.icon(
                  key: const ValueKey('creation-continue'),
                  onPressed: _dispatch(
                    'Enter',
                    revision,
                    creation,
                    acknowledge: true,
                  ),
                  icon: const JournalShortcutBadge(
                    shortcut: 'Enter',
                    primary: true,
                  ),
                  label: const Text('Continue'),
                ),
            ],
          ),
        );

  String _footerNote(CreationContext creation) => switch (creation.stage) {
    CreationStage.setup => 'Select a setting to cycle through its options.',
    CreationStage.identity =>
      'You can choose a public name after the briefing.',
    CreationStage.background =>
      creation.choices.isEmpty
          ? 'Continue to accept this part of your history.'
          : 'Hover over a bonus for details. Choosing an answer makes it final.',
    CreationStage.briefing => 'Your public name comes next.',
    CreationStage.name => '',
  };

  String _folio(CreationStage stage) =>
      (stage.index + 1).toString().padLeft(2, '0');

  String _chapter(CreationStage stage) => switch (stage) {
    CreationStage.setup => 'Campaign',
    CreationStage.identity => 'Identity',
    CreationStage.background => 'Background',
    CreationStage.briefing => 'Briefing',
    CreationStage.name => 'Public name',
  };

  String _capitalized(String text) =>
      '${text[0].toUpperCase()}${text.substring(1)}';
}
