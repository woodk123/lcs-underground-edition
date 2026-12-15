import 'package:flutter/material.dart';
import 'package:lcs_new_age/engine/console.dart';
import 'package:lcs_new_age/engine/title_menu_context.dart';
import 'package:lcs_new_age/modern/direct_content.dart';
import 'package:lcs_new_age/modern/journal_shortcuts.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';

/// A single sheet for the title readers. The menu that owns the await also
/// supplies the heading, explanations, values, controls and warnings.
class JournalTitleMenu extends StatelessWidget {
  const JournalTitleMenu({
    super.key,
    required this.console,
    required this.frame,
    required this.onAction,
  });

  final Console console;
  final TitleMenuFrame frame;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final phone = phoneLayout(context);
    final revision = console.revision.value;
    final table =
        frame.menu == TitleMenu.saves || frame.menu == TitleMenu.scores;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final wide = table || frame.menu == TitleMenu.interfaceOptions;
    bool footer(ConsoleAction action) => switch (frame.menu) {
      TitleMenu.deleteSave => false,
      TitleMenu.saves => action.entityType != 'save',
      TitleMenu.manageSave || TitleMenu.scores => action.key == 'Enter',
      _ => action.key == 'b',
    };
    final controls = frame.controls.where((a) => !footer(a));
    final navigation = frame.controls.where(footer);

    void activate(ConsoleAction action) {
      if (console.revision.value == revision &&
          identical(titleMenuFrame(console), frame) &&
          action.enabled &&
          console.actions.contains(action)) {
        onAction(action.key);
      }
    }

    final heading = <Widget>[
      const Divider(height: 5, thickness: 5, color: JournalPalette.binding),
      const SizedBox(height: 12),
      Semantics(
        header: true,
        child: Text(
          frame.heading,
          style: JournalPalette.title.copyWith(fontSize: phone ? 23 : 36),
        ),
      ),
      if (frame.caption != null)
        Text(frame.caption!, style: JournalPalette.heading),
      Divider(height: phone ? 10 : 24, thickness: 2, color: JournalPalette.ink),
    ];
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: table ? 1100 : (wide ? 800 : 680) * (1 + (scale - 1) * .5),
        ),
        child: JournalSurface(
          key: ValueKey('title-menu:${frame.menu.name}'),
          padding: phone
              ? const EdgeInsets.all(8)
              : EdgeInsets.symmetric(horizontal: table ? 22 : 30, vertical: 20),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!phone) ...heading,
                Flexible(
                  child: SingleChildScrollView(
                    key: PageStorageKey(
                      'title-rows:${frame.menu.name}:${frame.caption ?? ''}',
                    ),
                    primary: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (phone) ...heading,
                        if (frame.warning != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 14),
                            child: Text(
                              frame.warning!,
                              style: JournalPalette.body.copyWith(
                                fontSize: 16,
                                color: JournalPalette.danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (table)
                          DirectContent(
                            console: console,
                            onAction: onAction,
                            // The printed heading and footer now have their
                            // own live controls. Keep every score and save row.
                            hiddenRows: frame.menu == TitleMenu.saves
                                ? const {0, 22, 23, 24}
                                : const {0},
                            showActions: frame.menu == TitleMenu.saves,
                          )
                        else ...[
                          for (final action in controls)
                            if (frame.classicFontSize == null ||
                                !const {'d', 'i'}.contains(action.key))
                              _choice(action, activate),
                          if (frame.classicFontSize != null)
                            _fontSize(controls, activate),
                        ],
                      ],
                    ),
                  ),
                ),
                if (navigation.isNotEmpty) ...[
                  SizedBox(height: phone ? 4 : 12),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final action in navigation)
                        _footerControl(action, activate),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _choice(ConsoleAction action, ValueChanged<ConsoleAction> activate) {
    final label = _label(action);
    final parts = label.split(': ');
    final danger =
        frame.menu == TitleMenu.manageSave && action.key == 'd' ||
        frame.menu == TitleMenu.deleteSave && action.key == 'y';
    final explanation = frame.explanations[action.key];
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: JournalPalette.rule)),
      ),
      child: Semantics(
        key: _key(action),
        label: '${journalShortcutSpokenLabel(action.key)} $label',
        value: explanation,
        container: true,
        button: true,
        enabled: action.enabled,
        onTap: action.enabled ? () => activate(action) : null,
        child: ExcludeSemantics(
          child: TextButton(
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              foregroundColor: danger
                  ? JournalPalette.danger
                  : JournalPalette.ink,
              minimumSize: const Size(48, 64),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
            ),
            onPressed: action.enabled ? () => activate(action) : null,
            child: Row(
              children: [
                JournalShortcutBadge(shortcut: action.key),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        parts.first,
                        style: const TextStyle(
                          fontSize: 19,
                          height: 1.25,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (explanation != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          explanation,
                          style: JournalPalette.body.copyWith(
                            color: JournalPalette.muted,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                if (parts.length > 1)
                  Flexible(
                    child: Text(
                      parts.skip(1).join(': '),
                      style: JournalPalette.heading.copyWith(
                        color: JournalPalette.binding,
                      ),
                    ),
                  )
                else
                  Icon(
                    danger ? Icons.delete_outline : Icons.arrow_forward,
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fontSize(
    Iterable<ConsoleAction> controls,
    ValueChanged<ConsoleAction> activate,
  ) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Classic font size · ${frame.classicFontSize}',
          style: JournalPalette.heading,
        ),
        const SizedBox(height: 4),
        Text(frame.explanations['i']!, style: JournalPalette.body),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final action in controls)
              if (const {'d', 'i'}.contains(action.key))
                OutlinedButton(
                  key: _key(action),
                  onPressed: action.enabled ? () => activate(action) : null,
                  child: JournalCommandLabel(
                    shortcut: action.key,
                    label: action.key == 'd' ? 'Decrease' : 'Increase',
                  ),
                ),
          ],
        ),
      ],
    ),
  );

  Widget _footerControl(
    ConsoleAction action,
    ValueChanged<ConsoleAction> activate,
  ) {
    final primary = frame.menu == TitleMenu.scores || action.key == '+';
    final control = JournalCommandLabel(
      shortcut: action.key,
      label: _label(action),
      primary: primary,
    );
    final onPressed = action.enabled ? () => activate(action) : null;
    // Match the other direct readers' accessible names for each source key.
    return Semantics(
      key: _key(action),
      container: true,
      button: true,
      enabled: action.enabled,
      label: '${journalShortcutSpokenLabel(action.key)} ${_label(action)}',
      onTap: onPressed,
      child: ExcludeSemantics(
        child: primary
            ? FilledButton(onPressed: onPressed, child: control)
            : TextButton(onPressed: onPressed, child: control),
      ),
    );
  }

  Key _key(ConsoleAction action) =>
      ValueKey('direct-action:${action.y}:${action.x}:${action.key}');

  String _label(ConsoleAction action) => action.label.replaceFirst(
    RegExp('^${RegExp.escape(action.key)} - ', caseSensitive: false),
    '',
  );
}
