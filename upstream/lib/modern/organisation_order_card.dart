import 'package:flutter/material.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';

/// Facts and read-only hints prepared by the journal for its current order.
/// Source readers, draft validation and navigation remain in the journal.
@immutable
class OrganisationOrderCardData {
  const OrganisationOrderCardData({
    required this.scope,
    required this.title,
    required this.stateLabel,
    required this.prepared,
    required this.timing,
    this.previousOrder,
    this.currentAssignment,
    this.travelNotice,
    this.readinessSummary,
    this.calculationResult,
    this.cost,
    this.risk,
    this.unavailableReason,
    this.destinationUnavailableReason,
    this.skillSummary,
    this.weaponSummary,
    this.clothingSummary,
    this.clothingWarning = false,
  });

  final String scope;
  final String title;
  final String stateLabel;
  final bool prepared;
  final String timing;
  final Widget? previousOrder;
  final String? currentAssignment;
  final String? travelNotice;
  final String? readinessSummary;
  final String? calculationResult;
  final String? cost;
  final String? risk;
  final String? unavailableReason;
  final String? destinationUnavailableReason;
  final String? skillSummary;
  final String? weaponSummary;
  final String? clothingSummary;
  final bool clothingWarning;
}

/// The ordinary order card. Required follow-up readers have their own cards.
/// Visibility and callback availability are separate so unavailable source
/// choices remain visible, with the same disabled controls as before.
class OrganisationOrderCard extends StatelessWidget {
  const OrganisationOrderCard({
    super.key,
    required this.data,
    required this.onDetails,
    required this.showConfirm,
    required this.showFinish,
    required this.showQueueVisit,
    required this.showCancel,
    required this.cancelPrepared,
    this.scrollHeading = false,
    this.onConfirm,
    this.onEdit,
    this.onFinish,
    this.onQueueVisit,
    this.onCancel,
  });

  final OrganisationOrderCardData data;
  final VoidCallback onDetails;
  final bool showConfirm;
  final bool showFinish;
  final bool showQueueVisit;
  final bool showCancel;
  final bool cancelPrepared;
  final bool scrollHeading;
  final VoidCallback? onConfirm;
  final VoidCallback? onEdit;
  final VoidCallback? onFinish;
  final VoidCallback? onQueueVisit;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final phone = phoneLayout(context);
    final enlarged = MediaQuery.textScalerOf(context).scale(12) > 13.5;
    final summaryStyle = JournalPalette.small.copyWith(
      fontSize: phone
          ? 15
          : enlarged
          ? 11
          : 13,
      height: 1.2,
    );
    final commandStyle = JournalPalette.body.copyWith(
      fontSize: phone
          ? 15
          : enlarged
          ? 11
          : 13,
      fontWeight: FontWeight.w700,
      height: 1.2,
    );
    final heading = <Widget>[
      Text(
        data.title,
        key: const ValueKey('journal-current-order'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: JournalPalette.title.copyWith(
          fontSize: phone
              ? 23
              : enlarged
              ? 15
              : 18,
        ),
      ),
      Text(
        data.stateLabel,
        key: const ValueKey('journal-order-state'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: JournalPalette.small.copyWith(
          fontSize: phone ? 14 : 11.5,
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: data.prepared ? JournalPalette.binding : JournalPalette.olive,
        ),
      ),
      const SizedBox(height: 2),
    ];
    return Container(
      key: const ValueKey('journal-job-card'),
      decoration: BoxDecoration(
        color: JournalPalette.card,
        border: Border(
          left: BorderSide(
            color: data.prepared ? JournalPalette.binding : JournalPalette.ink,
            width: 4,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(8, 2, 6, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  data.scope,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: JournalPalette.small.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (onEdit != null)
                FilledButton(
                  key: const ValueKey('journal-change-task'),
                  onPressed: onEdit,
                  style: FilledButton.styleFrom(
                    minimumSize: Size(44, phone ? 44 : 31),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: commandStyle,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text('Change task'),
                ),
              IconButton(
                key: const ValueKey('journal-order-details'),
                tooltip: 'Order mechanics',
                onPressed: onDetails,
                icon: const Icon(Icons.info_outline, size: 18),
                padding: EdgeInsets.zero,
                constraints: BoxConstraints(
                  minWidth: phone ? 44 : 28,
                  minHeight: phone ? 44 : 28,
                ),
                style: IconButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          SizedBox(height: phone ? 8 : 2),
          if (!scrollHeading) ...heading,
          Expanded(
            child: SingleChildScrollView(
              key: const ValueKey('journal-order-mechanics'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (scrollHeading) ...heading,
                  ?data.previousOrder,
                  if (data.currentAssignment case final assignment?)
                    Text(
                      assignment,
                      key: const ValueKey('journal-assigned-order'),
                      style: summaryStyle,
                    ),
                  if (data.calculationResult case final result?)
                    Text(
                      result,
                      key: const ValueKey('journal-calculation-result'),
                      style: summaryStyle.copyWith(fontWeight: FontWeight.w700),
                    ),
                  if (data.cost case final cost?)
                    Text(
                      'Cost: $cost',
                      key: const ValueKey('journal-order-cost'),
                      style: summaryStyle.copyWith(fontWeight: FontWeight.w700),
                    ),
                  if (data.travelNotice case final notice?)
                    Text(
                      notice,
                      key: const ValueKey('journal-travel-notices'),
                      style: summaryStyle.copyWith(
                        color: JournalPalette.danger,
                      ),
                    ),
                  if (data.readinessSummary case final summary?)
                    Text(
                      'Readiness: $summary',
                      key: const ValueKey('journal-readiness-summary'),
                      style: summaryStyle,
                    ),
                  if (data.risk case final risk?)
                    Text(
                      risk,
                      key: const ValueKey('journal-order-risk'),
                      style: summaryStyle.copyWith(
                        color: JournalPalette.danger,
                      ),
                    ),
                  if (data.unavailableReason case final reason?)
                    Text(
                      reason,
                      style: summaryStyle.copyWith(
                        color: JournalPalette.danger,
                      ),
                    ),
                  if (data.destinationUnavailableReason case final reason?)
                    Text(
                      reason,
                      style: summaryStyle.copyWith(
                        color: JournalPalette.danger,
                      ),
                    ),
                  Text(
                    data.timing,
                    key: const ValueKey('journal-order-timing'),
                    style: summaryStyle,
                  ),
                  if (data.skillSummary case final skills?)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Top skills: $skills',
                        key: const ValueKey('journal-selected-top-skills'),
                        style: JournalPalette.small,
                      ),
                    ),
                  if (data.weaponSummary case final weapon?)
                    Text(
                      'Weapon: $weapon',
                      key: const ValueKey('journal-selected-weapon'),
                      style: JournalPalette.small,
                    ),
                  if (data.clothingSummary case final clothing?)
                    Text(
                      'Clothes: $clothing',
                      key: const ValueKey('journal-selected-clothing'),
                      style: JournalPalette.small.copyWith(
                        color: data.clothingWarning
                            ? JournalPalette.danger
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              if (showConfirm)
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey('journal-confirm-order'),
                    onPressed: onConfirm,
                    style: FilledButton.styleFrom(
                      minimumSize: Size(44, phone ? 48 : 34),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      textStyle: commandStyle,
                    ),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Confirm order'),
                  ),
                )
              else if (showFinish)
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('journal-finish-orders'),
                    onPressed: onFinish,
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(44, phone ? 48 : 34),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      textStyle: commandStyle,
                    ),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Finish orders'),
                  ),
                ),
              if (showQueueVisit)
                Expanded(
                  child: TextButton.icon(
                    key: const ValueKey('journal-prepare-map-visit'),
                    onPressed: onQueueVisit,
                    icon: const Icon(Icons.place, size: 16),
                    label: const Text('Queue visit'),
                  ),
                ),
              if (showCancel)
                Tooltip(
                  message: cancelPrepared
                      ? 'Cancel prepared order'
                      : 'Return to planning; keep assigned orders',
                  excludeFromSemantics: true,
                  child: TextButton.icon(
                    key: cancelPrepared
                        ? const ValueKey('journal-cancel-order')
                        : null,
                    onPressed: onCancel,
                    style: TextButton.styleFrom(
                      minimumSize: Size(44, phone ? 48 : 34),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      textStyle: commandStyle,
                    ),
                    icon: const Icon(Icons.close, size: 16),
                    label: Text(
                      cancelPrepared ? 'Cancel' : 'Back',
                      semanticsLabel: cancelPrepared
                          ? 'Cancel prepared order'
                          : 'Return to planning; keep assigned orders',
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
