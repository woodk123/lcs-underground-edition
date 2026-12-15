import 'package:flutter/material.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';

/// The shell selects the reader, live controls and keyboard owner. Keep
/// Classic's terminal in the actual layout so it never covers a control.
class JournalWorkspaceView extends StatelessWidget {
  const JournalWorkspaceView({
    super.key,
    required this.classic,
    required this.compact,
    required this.planning,
    required this.heading,
    required this.content,
    this.returnControl,
    this.movement,
    this.choices,
    this.input,
  });

  final bool classic, compact, planning;
  final String heading;
  final Widget content;
  final Widget? returnControl, movement, choices, input;

  @override
  Widget build(BuildContext context) {
    final phone = phoneLayout(context);
    final size = MediaQuery.sizeOf(context);
    final stacked = choices != null && size.width < (phone ? 620 : 900);
    final margin = phone
        ? 4.0
        : compact
        ? 10.0
        : 16.0;
    return Padding(
      padding: EdgeInsets.all(margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!planning && !classic)
            _ReaderHeading(heading: heading, trailing: returnControl),
          if (movement != null) ...[movement!, const SizedBox(height: 8)],
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: content),
                if (choices != null && !stacked) ...[
                  SizedBox(width: margin),
                  SizedBox(width: compact ? 260 : 300, child: choices),
                ],
              ],
            ),
          ),
          if (stacked)
            SizedBox(
              height: phone ? (size.height * .28).clamp(72.0, 180.0) : 180,
              child: choices,
            ),
          if (input != null) ...[const SizedBox(height: 10), input!],
        ],
      ),
    );
  }
}

class _ReaderHeading extends StatelessWidget {
  const _ReaderHeading({required this.heading, this.trailing, this.headingKey});

  final String heading;
  final Widget? trailing;
  final Key? headingKey;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 2, 4, 6),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  heading,
                  key: headingKey,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: JournalPalette.title,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
      const Divider(height: 2, thickness: 2, color: JournalPalette.ink),
    ],
  );
}

class JournalProcessingView extends StatelessWidget {
  const JournalProcessingView({super.key});

  @override
  Widget build(BuildContext context) => JournalSurface(
    key: const ValueKey('journal-processing'),
    child: Center(
      child: SingleChildScrollView(
        child: Semantics(
          liveRegion: true,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 68,
                child: Divider(
                  color: JournalPalette.binding,
                  height: 24,
                  thickness: 5,
                ),
              ),
              Text(
                'Preparing the next report',
                textAlign: TextAlign.center,
                style: JournalPalette.title,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class JournalLiveGraphicView extends StatelessWidget {
  const JournalLiveGraphicView({super.key, required this.graphic});
  final Widget graphic;

  @override
  Widget build(BuildContext context) => JournalSurface(
    key: const ValueKey('journal-live-graphic'),
    child: Center(child: SingleChildScrollView(child: graphic)),
  );
}

class JournalManagementView extends StatelessWidget {
  const JournalManagementView({
    super.key,
    required this.heading,
    required this.scrollStorageId,
    required this.content,
    this.backControl,
    this.input,
  });

  final String heading, scrollStorageId;
  final Widget content;
  final Widget? backControl, input;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('journal-management-page'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _ReaderHeading(
        heading: heading,
        headingKey: const ValueKey('journal-management-heading'),
        trailing: backControl,
      ),
      Expanded(
        child: SingleChildScrollView(
          key: PageStorageKey(scrollStorageId),
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
          child: content,
        ),
      ),
      ?input,
    ],
  );
}
