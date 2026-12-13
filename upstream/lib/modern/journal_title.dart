import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lcs_new_age/engine/console.dart';
import 'package:lcs_new_age/modern/journal_preferences.dart';
import 'package:lcs_new_age/modern/journal_shortcuts.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';
import 'package:lcs_new_age/utils/game_version.dart';

/// A single print with a live menu. The original title reader supplies every
/// campaign action, including unavailable entries and any future commands.
class JournalTitlePage extends StatelessWidget {
  const JournalTitlePage({
    super.key,
    required this.console,
    required this.onAction,
    required this.onHelp,
  });

  final Console console;
  final ValueChanged<String> onAction;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) => Theme(
    data: buildJournalTheme(),
    child: AnimatedBuilder(
      animation: console.revision,
      builder: (context, _) => LayoutBuilder(
        builder: (context, bounds) {
          final wide = bounds.maxWidth >= 860;
          final margin = bounds.maxWidth >= 1100 ? 16.0 : 10.0;
          final height = math.max<double>(0, bounds.maxHeight - margin * 2);
          final width = math.min(
            bounds.maxWidth - margin * 2,
            (height * 1.9).clamp(900.0, 1620.0),
          );
          final printWidth = wide ? math.min(width * .45, height * .75) : width;
          final cover = Image.asset(
            'assets/modern/press_cover.webp',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          );
          final left = ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: wide ? math.min(height, width * .7) : 0,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? width * .025 : 14,
                vertical: width >= 1100 ? 20 : 12,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _masthead(),
                  _menu((height / 14).clamp(46.0, 68.0)),
                  _credits(),
                ],
              ),
            ),
          );
          return ColoredBox(
            color: JournalPalette.desk,
            child: Scrollbar(
              child: SingleChildScrollView(
                key: const ValueKey('journal-title-scroll'),
                padding: EdgeInsets.all(margin),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: height),
                  child: Center(
                    child: SizedBox(
                      width: width,
                      child: DecoratedBox(
                        decoration: journalPaperDecoration(),
                        child: wide
                            ? Stack(
                                children: [
                                  Padding(
                                    padding: EdgeInsets.only(right: printWidth),
                                    child: left,
                                  ),
                                  Positioned(
                                    right: 0,
                                    top: 0,
                                    bottom: 0,
                                    width: printWidth,
                                    child: cover,
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  left,
                                  SizedBox(
                                    width: printWidth,
                                    height: printWidth * 4 / 3,
                                    child: cover,
                                  ),
                                ],
                              ),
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

  Widget _masthead() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LayoutBuilder(
        builder: (context, bounds) => Row(
          children: [
            const Expanded(
              child: Divider(thickness: 3, color: JournalPalette.binding),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: bounds.maxWidth - 32),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'THE UNDERGROUND EDITION',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: JournalPalette.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.2,
                    color: JournalPalette.binding,
                  ),
                ),
              ),
            ),
            const Expanded(
              child: Divider(thickness: 3, color: JournalPalette.binding),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Semantics(
        header: true,
        label: 'Liberal Crime Squad: New Age',
        excludeSemantics: true,
        child: const FittedBox(
          child: Text(
            'LIBERAL CRIME SQUAD',
            key: ValueKey('journal-product-title'),
            style: TextStyle(
              fontFamily: JournalPalette.display,
              fontSize: 80,
              fontWeight: FontWeight.w400,
              height: 1.14,
              color: JournalPalette.ink,
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
    ],
  );

  Widget _menu(double rowHeight) {
    final revision = console.revision.value;
    final actions = List<ConsoleAction>.unmodifiable(console.actions);
    final primary =
        actions.any(
          (action) => action.key.toLowerCase() == 'c' && action.enabled,
        )
        ? 'c'
        : 'n';
    final ordered = [
      ...actions.where((action) => action.key.toLowerCase() == primary),
      if (primary == 'c')
        ...actions.where(
          (action) => action.key.toLowerCase() == 'n' && action.enabled,
        ),
      ...actions.where(
        (action) =>
            !const {'c', 'n'}.contains(action.key.toLowerCase()) &&
            action.enabled,
      ),
      ...actions.where(
        (action) => action.key.toLowerCase() != primary && !action.enabled,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (actions.isEmpty)
          const Text('Loading game…', style: JournalPalette.body),
        for (final action in ordered) ...[
          _choice(
            action,
            revision,
            primary: action.key.toLowerCase() == primary && action.enabled,
            rowHeight: rowHeight,
          ),
          const Divider(height: 1, color: JournalPalette.rule),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: TextButton(
                key: const ValueKey('journal-title-help'),
                onPressed: onHelp,
                child: const JournalCommandLabel(
                  shortcut: 'F1',
                  label: 'How to play',
                ),
              ),
            ),
            const JournalPreferencesButton(),
          ],
        ),
      ],
    );
  }

  Widget _choice(
    ConsoleAction action,
    int revision, {
    required bool primary,
    required double rowHeight,
  }) {
    final label = _clean(action.label);
    final caption = _caption(action);
    void activate() {
      // A retained callback from a previous frame cannot act on a new prompt.
      if (console.revision.value != revision ||
          console.screen != 'title' ||
          !console.actions.contains(action) ||
          !action.enabled) {
        return;
      }
      onAction(action.key);
    }

    final content = Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: JournalPalette.sans,
                  fontSize: primary
                      ? 22
                      : action.enabled
                      ? 18
                      : 15,
                  fontWeight: primary ? FontWeight.w900 : FontWeight.w700,
                  height: 1.2,
                ),
              ),
              if (!action.enabled)
                Text(
                  caption,
                  style: JournalPalette.small.copyWith(
                    fontWeight: FontWeight.w400,
                    height: 1.25,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Opacity(
          opacity: action.enabled ? 1 : .6,
          child: JournalShortcutBadge(shortcut: action.key, primary: primary),
        ),
      ],
    );
    final actionKey = ValueKey('journal-title-action:${action.key}');
    return Tooltip(
      message: action.enabled
          ? '${caption.isEmpty ? label : caption} · Shortcut: ${journalShortcutSpokenLabel(action.key)}'
          : caption,
      child: primary
          ? FilledButton(
              key: actionKey,
              onPressed: activate,
              style: FilledButton.styleFrom(
                backgroundColor: JournalPalette.binding,
                foregroundColor: JournalPalette.card,
                minimumSize: Size(44, rowHeight + 10),
                shape: const RoundedRectangleBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              child: content,
            )
          : TextButton(
              key: actionKey,
              onPressed: action.enabled ? activate : null,
              style: TextButton.styleFrom(
                foregroundColor: JournalPalette.ink,
                disabledForegroundColor: JournalPalette.muted,
                minimumSize: Size(44, rowHeight),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                shape: const RoundedRectangleBorder(),
              ),
              child: content,
            ),
    );
  }

  Widget _credits() => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Divider(height: 3, thickness: 3, color: JournalPalette.ink),
      SizedBox(height: 8),
      DefaultTextStyle(
        style: TextStyle(
          fontFamily: JournalPalette.sans,
          fontSize: 12,
          height: 1.25,
          color: JournalPalette.muted,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: 6,
          spacing: 16,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  children: [
                    Text(
                      'Liberal Crime Squad: New Age',
                      style: TextStyle(
                        color: JournalPalette.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text('Open source · GPL-2.0'),
                  ],
                ),
                Text(
                  'Original game by Tarn Adams · New Age by Ashley S. Fox\n'
                  'The Underground Edition by Kevin Wood',
                ),
              ],
            ),
            Text(gameVersionLabel),
          ],
        ),
      ),
    ],
  );

  String _caption(ConsoleAction action) {
    final key = action.key.toLowerCase();
    if (!action.enabled) {
      return switch (key) {
        'c' => 'No recent campaign is available to continue.',
        'l' => 'No saved campaigns are available.',
        'h' => 'No scores have been recorded yet.',
        _ => 'This option is unavailable.',
      };
    }
    return switch (key) {
      'c' => 'Return to your most recent saved campaign.',
      'n' => 'Create your founder and begin a new campaign.',
      'l' => 'Choose, export or manage a saved campaign.',
      'i' => 'Bring an exported New Age save into this game.',
      'o' => 'Adjust gameplay, interface and content settings.',
      'h' => 'Review your completed campaigns.',
      'v' => 'Read the game’s latest changes.',
      'm' => 'Open the game’s tools.',
      _ => '',
    };
  }

  String _clean(String label) =>
      stripConsoleColors(label)
          .replaceFirst(RegExp(r'^\s*\(?[A-Za-z0-9?]+\)?\s*[-–:]\s*'), '')
          .trim();
}
