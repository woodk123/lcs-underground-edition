import 'package:flutter/foundation.dart';
import 'package:lcs_new_age/engine/console.dart';

enum TitleMenu {
  options,
  interfaceOptions,
  content,
  tools,
  saves,
  manageSave,
  deleteSave,
  scores,
}

/// Presentation for one title submenu await. The original menu owns every
/// action, including paging, changes to settings and save decisions.
@immutable
class TitleMenuFrame {
  TitleMenuFrame(
    this.menu,
    this.heading,
    Iterable<ConsoleAction> controls, {
    this.caption,
    this.warning,
    this.classicFontSize,
    Map<String, String> explanations = const {},
  }) : controls = List.unmodifiable(controls),
       explanations = Map.unmodifiable(explanations);

  final TitleMenu menu;
  final String heading;
  final String? caption, warning;
  final int? classicFontSize;
  final List<ConsoleAction> controls;
  final Map<String, String> explanations;
}

final _titleMenus = Expando<TitleMenuFrame>();

void describeTitleMenu(Console console, TitleMenuFrame frame) {
  console.screen = 'title-menu';
  _titleMenus[console] = frame;
}

TitleMenuFrame? titleMenuFrame(Console console) {
  final frame = _titleMenus[console];
  return console.screen == 'title-menu' &&
          console.awaitingInput &&
          !console.textInput &&
          frame != null &&
          frame.controls.every(console.actions.contains)
      ? frame
      : null;
}
