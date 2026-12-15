import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lcs_new_age/modern/journal_preferences.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';

const _ink = JournalPalette.ink;
const _paper = JournalPalette.page;
const _vermilion = JournalPalette.binding;

/// Detached shell navigation. Availability and routing belong to the shell.
@immutable
class ModernShellSection {
  const ModernShellSection({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.selected,
    required this.onSelect,
  });
  final int id;
  final String label, shortLabel;
  final bool selected;
  final VoidCallback? onSelect;
}

/// The same identity, live campaign figures and tools frame the specialist
/// readers and Classic. Only a live site supplies a location and floor.
class ModernShellTopBar extends StatelessWidget {
  const ModernShellTopBar({
    super.key,
    required this.date,
    required this.funds,
    required this.textScale,
    required this.classic,
    required this.onTextScale,
    required this.onClassic,
    required this.onHelp,
    this.location,
  });
  final String? date, funds, location;
  final double textScale;
  final bool classic;
  final ValueChanged<double> onTextScale;
  final VoidCallback onClassic, onHelp;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final narrow = bounds.maxWidth / textScale < 590;
      final compact =
          narrow || location != null && bounds.maxWidth / textScale < 840;
      return Material(
        color: _ink,
        child: SizedBox(
          height: textScale > 1.25 ? 60 : 52,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (bounds.maxWidth >= 500 || date == null)
                ColoredBox(
                  color: _vermilion,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: SvgPicture.asset(
                      'assets/modern/app_mark.svg',
                      width: 40,
                      height: 40,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      flex: compact ? 1 : 3,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          compact ? 'LCS' : 'LIBERAL CRIME SQUAD',
                          style: JournalPalette.title.copyWith(
                            color: _paper,
                            fontSize: 22,
                            letterSpacing: .5,
                          ),
                        ),
                      ),
                    ),
                    if (location != null || classic) ...[
                      const VerticalDivider(
                        color: JournalPalette.rule,
                        width: 26,
                        indent: 12,
                        endIndent: 12,
                      ),
                      Flexible(
                        flex: 4,
                        child: Tooltip(
                          message: location ?? 'Classic',
                          child: Text(
                            location ?? 'Classic',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: JournalPalette.body.copyWith(
                              height: 1.2,
                              color: _paper,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (date != null)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: narrow ? 6 : 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        date!,
                        key: const ValueKey('campaign-date'),
                        style: JournalPalette.small.copyWith(
                          color: _paper,
                          height: 1.25,
                        ),
                      ),
                      if (funds != null)
                        Text(
                          funds!,
                          key: const ValueKey('campaign-funds'),
                          style: JournalPalette.body.copyWith(
                            height: 1.25,
                            color: JournalPalette.selected,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                    ],
                  ),
                ),
              Material(
                color: _paper,
                child: Row(
                  children: [
                    PopupMenuButton<double>(
                      tooltip: 'Reading size',
                      initialValue: textScale,
                      onSelected: onTextScale,
                      icon: const Icon(Icons.text_fields, size: 22),
                      itemBuilder: (_) => [
                        for (final scale in [1.0, 1.25, 1.5])
                          PopupMenuItem(
                            value: scale,
                            child: Text('${(scale * 100).round()}%'),
                          ),
                      ],
                    ),
                    const JournalPreferencesButton(),
                    IconButton(
                      tooltip: 'Switch readable / classic view',
                      onPressed: onClassic,
                      icon: Icon(
                        classic ? Icons.view_agenda_outlined : Icons.terminal,
                        size: 22,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Field guide',
                      onPressed: onHelp,
                      icon: const Icon(Icons.help_outline, size: 22),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class ModernShellSectionStrip extends StatelessWidget {
  const ModernShellSectionStrip({
    super.key,
    required this.sections,
    this.onSaveExit,
  });
  final List<ModernShellSection> sections;
  final VoidCallback? onSaveExit;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final short = bounds.maxWidth / scale < 1050;
      return Material(
        color: _ink,
        child: SizedBox(
          height: 44,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final section in sections)
                Expanded(
                  flex: (short ? section.shortLabel : section.label).length + 5,
                  child: Semantics(
                    selected: section.selected,
                    child: TextButton(
                      key: ValueKey('section:${section.id}'),
                      onPressed: section.onSelect,
                      style: _tabStyle(section.selected),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(short ? section.shortLabel : section.label),
                      ),
                    ),
                  ),
                ),
              if (onSaveExit != null)
                TextButton(
                  onPressed: onSaveExit,
                  style: _tabStyle(false),
                  child: const Text('Save & exit'),
                ),
            ],
          ),
        ),
      );
    },
  );

  ButtonStyle _tabStyle(bool active) =>
      TextButton.styleFrom(
        foregroundColor: _paper,
        disabledForegroundColor: JournalPalette.rule,
        backgroundColor: active ? _vermilion : _ink,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        textStyle: JournalPalette.title.copyWith(
          fontSize: 16,
          letterSpacing: .25,
        ),
      ).copyWith(
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? const BorderSide(color: JournalPalette.selected, width: 2)
              : BorderSide.none,
        ),
      );
}

class ModernShellStatusBar extends StatelessWidget {
  const ModernShellStatusBar({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _ink,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Tooltip(
              message: text,
              excludeFromSemantics: true,
              child: Text(
                text,
                // Keep the operation map still as the reader changes.
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: JournalPalette.small.copyWith(
                  color: _paper,
                  height: 1.25,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            'F1  FIELD GUIDE',
            style: JournalPalette.small.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
              color: JournalPalette.selected,
            ),
          ),
        ],
      ),
    ),
  );
}
