import 'package:flutter/material.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';

/// Field spread layout only. The shell supplies the current reader's widgets
/// and owns action revisions, input, inspection and the report scroll lifetime.
class JournalFieldOperationView extends StatelessWidget {
  const JournalFieldOperationView({
    super.key,
    required this.narrow,
    required this.maxHeight,
    required this.reportScrollController,
    required this.map,
    required this.heading,
    required this.body,
    required this.movement,
    this.actorStatus,
    this.crew,
    this.choices,
    this.input,
    this.movementEnabled = true,
  });

  final bool narrow, movementEnabled;
  final double maxHeight;
  final ScrollController reportScrollController;
  final Widget map, heading, body, movement;
  final Widget? actorStatus, crew, choices, input;

  @override
  Widget build(BuildContext context) {
    final phone = phoneLayout(context);
    final portrait = phone && MediaQuery.sizeOf(context).width < 620;
    final enteringText = phone && input != null && maxHeight < 205;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Flex(
            direction: portrait ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!enteringText) ...[
                Expanded(flex: narrow ? 3 : 5, child: map),
                if (phone)
                  const SizedBox(width: 4, height: 4)
                else
                  JournalBinding(width: narrow ? 16 : 26),
              ],
              Expanded(
                flex: portrait
                    ? 3
                    : narrow
                    ? 2
                    : 3,
                child: JournalSurface(
                  key: const ValueKey('journal-operation-report'),
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Scrollbar(
                          controller: reportScrollController,
                          thumbVisibility: true,
                          child: SingleChildScrollView(
                            controller: reportScrollController,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: heading),
                                    ?actorStatus,
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ?crew,
                                const SizedBox(height: 10),
                                body,
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (choices != null)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: maxHeight * (portrait ? .21 : .45),
                          ),
                          child: SingleChildScrollView(child: choices),
                        ),
                      ?input,
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!phone || movementEnabled) ...[
          SizedBox(height: phone ? 4 : 8),
          JournalSurface(
            key: const ValueKey('journal-operation-controls'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: movement,
          ),
        ],
      ],
    );
  }
}
