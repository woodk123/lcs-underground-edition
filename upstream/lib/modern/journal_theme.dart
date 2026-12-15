import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Reading preference shared by journal pages and app-level overlays.
final journalReadingScale = ValueNotifier<double>(1);

/// Use the usable browser viewport, including changes from the soft keyboard.
bool phoneLayout(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width < 650 || (size.width < 1024 && size.height < 510);
}

/// Newsprint, black ink and a second plate for vermilion. Keep status
/// colours distinct from the editorial accent and selection highlight.
abstract final class JournalPalette {
  static const desk = Color(0xFF171714);
  static const leather = Color(0xFF24241F);
  static const page = Color(0xFFF3EBD8);
  static const card = Color(0xFFFFFAED);
  static const inset = Color(0xFFE6DDC8);
  static const ink = Color(0xFF1D1D1A);
  static const muted = Color(0xFF57544A);
  static const rule = Color(0xFFA79F8A);
  static const brass = Color(0xFF998360);
  static const brassLight = Color(0xFFE7D9BC);
  static const brassDark = Color(0xFF534737);
  static const binding = Color(0xFFB82D1A);
  static const olive = Color(0xFF255347);
  static const selected = Color(0xFFFFD68A);
  static const danger = Color(0xFF9E1919);
  static const display = 'Anton';
  static const sans = 'ModernSans';
  static const paperAsset = 'assets/modern/journal_paper_v1.webp';
  static const leatherAsset = 'assets/modern/journal_leather_v1.webp';
  static const serif = 'JournalSerif';

  static const title = TextStyle(
    fontFamily: display,
    fontFamilyFallback: [sans],
    fontSize: 24,
    fontWeight: FontWeight.w400,
    height: 1.2,
    color: ink,
  );
  static const heading = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: ['SourceCodePro'],
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: ink,
  );
  static const body = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: ['SourceCodePro'],
    fontSize: 14,
    height: 1.45,
    color: ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const small = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: ['SourceCodePro'],
    fontSize: 12,
    height: 1.4,
    color: muted,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

/// Cosmetic art selection only; it never selects or changes a campaign person.
@immutable
class JournalVisuals extends ThemeExtension<JournalVisuals> {
  const JournalVisuals({
    this.portraitAsset = 'assets/modern/journal_portraits_v1.webp',
    this.iconAsset = 'assets/modern/journal_icons_v1.webp',
    this.crewAsset = 'assets/modern/activist_crew_v1.webp',
  });
  final String portraitAsset;
  final String iconAsset;
  final String crewAsset;

  @override
  JournalVisuals copyWith({
    String? portraitAsset,
    String? iconAsset,
    String? crewAsset,
  }) => JournalVisuals(
    portraitAsset: portraitAsset ?? this.portraitAsset,
    iconAsset: iconAsset ?? this.iconAsset,
    crewAsset: crewAsset ?? this.crewAsset,
  );

  @override
  JournalVisuals lerp(covariant JournalVisuals? other, double t) =>
      other == null || t < .5 ? this : other;
}

enum JournalIcon {
  crew,
  accounts,
  law,
  diplomacy,
  newspaper,
  reports,
  city,
  options,
  business,
  personnel,
  activism,
  operations,
  network,
  people,
  bases,
  stores,
  leadership,
  captives,
  media,
}

/// Original pictorial art, ordered like the original organiser's eight tabs and
/// four order groups. Rectangles include each full illustration and a quiet
/// transparent margin; equal-quarter cuts would clip several of the paintings.
const journalIconSourceRects = <Rect>[
  Rect.fromLTWH(22, 69, 355, 297),
  Rect.fromLTWH(387, 95, 345, 254),
  Rect.fromLTWH(749, 50, 335, 323),
  Rect.fromLTWH(1104, 98, 326, 204),
  Rect.fromLTWH(24, 409, 351, 275),
  Rect.fromLTWH(411, 399, 295, 271),
  Rect.fromLTWH(736, 399, 363, 287),
  Rect.fromLTWH(1106, 409, 308, 288),
  Rect.fromLTWH(27, 741, 332, 272),
  Rect.fromLTWH(376, 717, 355, 316),
  Rect.fromLTWH(750, 696, 337, 333),
  Rect.fromLTWH(1089, 746, 342, 288),
];

final _iconAtlases = <String, Future<ui.Image?>>{};

Future<ui.Image?> _loadIconAtlas(String asset) => _iconAtlases.putIfAbsent(
  asset,
  () async {
    try {
      final bytes = await rootBundle.load(asset);
      final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } catch (_) {
      return null;
    }
  },
);

/// Decorative illustration inside a labelled live control. It deliberately
/// contributes no extra focus stop, event handler, tooltip, or spoken label.
class JournalIllustratedIcon extends StatelessWidget {
  const JournalIllustratedIcon({super.key, required this.icon, this.size = 48});
  final JournalIcon icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final visuals =
        Theme.of(context).extension<JournalVisuals>() ?? const JournalVisuals();
    final isCrew = icon == JournalIcon.crew || icon == JournalIcon.personnel;
    final isNetwork = icon == JournalIcon.network;
    final isOperations = icon.index >= JournalIcon.people.index;
    final asset = isOperations
        ? 'assets/modern/journal_operations_icons_v1.webp'
        : isNetwork
        ? 'assets/modern/journal_network_emblem_v1.webp'
        : isCrew
        ? visuals.crewAsset
        : visuals.iconAsset;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: SizedBox.square(
          dimension: size,
          child: FutureBuilder<ui.Image?>(
            future: _loadIconAtlas(asset),
            builder: (context, snapshot) => snapshot.data == null
                ? Icon(_fallbackIcon(icon), color: JournalPalette.brassDark)
                : CustomPaint(
                    painter: _JournalIconPainter(
                      snapshot.data!,
                      isOperations
                          ? Rect.fromLTWH(
                              ((icon.index - JournalIcon.people.index) % 3) *
                                  snapshot.data!.width /
                                  3,
                              ((icon.index - JournalIcon.people.index) ~/ 3) *
                                  snapshot.data!.height /
                                  2,
                              snapshot.data!.width / 3,
                              snapshot.data!.height / 2,
                            )
                          : isCrew || isNetwork
                          ? Rect.fromLTWH(
                              0,
                              0,
                              snapshot.data!.width.toDouble(),
                              snapshot.data!.height.toDouble(),
                            )
                          : journalIconSourceRects[icon.index],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  IconData _fallbackIcon(JournalIcon icon) => switch (icon) {
    JournalIcon.crew || JournalIcon.personnel => Icons.groups,
    JournalIcon.network => Icons.visibility_outlined,
    JournalIcon.people => Icons.groups_outlined,
    JournalIcon.bases => Icons.home_work_outlined,
    JournalIcon.stores => Icons.inventory_2_outlined,
    JournalIcon.leadership => Icons.account_tree_outlined,
    JournalIcon.captives => Icons.lock_outline,
    JournalIcon.media => Icons.newspaper_outlined,
    JournalIcon.accounts => Icons.account_balance_wallet_outlined,
    JournalIcon.law => Icons.balance,
    JournalIcon.diplomacy => Icons.handshake_outlined,
    JournalIcon.newspaper => Icons.newspaper,
    JournalIcon.reports => Icons.insights,
    JournalIcon.city => Icons.map_outlined,
    JournalIcon.options => Icons.settings_outlined,
    JournalIcon.business => Icons.paid_outlined,
    JournalIcon.activism => Icons.campaign_outlined,
    JournalIcon.operations => Icons.explore_outlined,
  };
}

class _JournalIconPainter extends CustomPainter {
  const _JournalIconPainter(this.image, this.source);
  final ui.Image image;
  final Rect source;

  @override
  void paint(Canvas canvas, Size size) {
    final fitted = applyBoxFit(BoxFit.contain, source.size, size);
    final destination = Alignment.center.inscribe(
      fitted.destination,
      Offset.zero & size,
    );
    canvas.drawImageRect(
      image,
      source,
      destination,
      Paint()
        ..filterQuality = FilterQuality.medium
        // Convert only the illustrated chapter emblems to a two-tone print.
        ..colorFilter = const ColorFilter.matrix([
          .35,
          1.16,
          .12,
          0,
          -70,
          .33,
          1.07,
          .11,
          0,
          -67,
          .27,
          .87,
          .09,
          0,
          -54,
          0,
          0,
          0,
          1,
          0,
        ]),
    );
  }

  @override
  bool shouldRepaint(covariant _JournalIconPainter oldDelegate) =>
      oldDelegate.image != image || oldDelegate.source != source;
}

ThemeData buildJournalTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: JournalPalette.binding,
    primary: JournalPalette.binding,
    onPrimary: JournalPalette.card,
    secondary: JournalPalette.brassDark,
    onSecondary: JournalPalette.card,
    tertiary: JournalPalette.binding,
    onTertiary: JournalPalette.card,
    surface: JournalPalette.page,
    onSurface: JournalPalette.ink,
    onSurfaceVariant: JournalPalette.muted,
    surfaceContainer: JournalPalette.page,
    surfaceContainerHigh: JournalPalette.card,
    surfaceContainerHighest: JournalPalette.inset,
    secondaryContainer: JournalPalette.selected,
    onSecondaryContainer: JournalPalette.ink,
    surfaceTint: Colors.transparent,
    error: JournalPalette.danger,
    outline: JournalPalette.rule,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: JournalPalette.sans,
    extensions: const [JournalVisuals()],
    colorScheme: scheme,
    scaffoldBackgroundColor: JournalPalette.desk,
    canvasColor: JournalPalette.page,
    splashFactory: NoSplash.splashFactory,
    dialogTheme: const DialogThemeData(
      backgroundColor: JournalPalette.page,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: JournalPalette.ink, width: 2),
      ),
      titleTextStyle: JournalPalette.title,
      contentTextStyle: JournalPalette.body,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: JournalPalette.card,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: JournalPalette.ink),
      ),
      textStyle: JournalPalette.body,
    ),
    chipTheme: const ChipThemeData(
      shape: RoundedRectangleBorder(),
      side: BorderSide(color: JournalPalette.ink),
      backgroundColor: JournalPalette.card,
      selectedColor: JournalPalette.selected,
      secondarySelectedColor: JournalPalette.selected,
      checkmarkColor: JournalPalette.ink,
      labelStyle: JournalPalette.body,
      secondaryLabelStyle: JournalPalette.body,
    ),
    scrollbarTheme: const ScrollbarThemeData(
      radius: Radius.zero,
      thickness: WidgetStatePropertyAll(7),
    ),
    dividerColor: JournalPalette.rule,
    focusColor: JournalPalette.selected,
    disabledColor: JournalPalette.muted,
    textTheme: const TextTheme(
      headlineLarge: JournalPalette.title,
      headlineMedium: JournalPalette.title,
      titleLarge: JournalPalette.heading,
      titleMedium: JournalPalette.heading,
      titleSmall: JournalPalette.body,
      bodyLarge: JournalPalette.body,
      bodyMedium: JournalPalette.body,
      bodySmall: JournalPalette.small,
      labelLarge: TextStyle(
        fontFamily: JournalPalette.sans,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        height: 1.3,
        color: JournalPalette.ink,
      ),
      labelMedium: JournalPalette.small,
      labelSmall: JournalPalette.small,
    ),
    visualDensity: VisualDensity.standard,
    filledButtonTheme: FilledButtonThemeData(
      style:
          FilledButton.styleFrom(
            minimumSize: const Size(44, 42),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: const RoundedRectangleBorder(),
            textStyle: JournalPalette.body.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.focused)
                    ? JournalPalette.selected
                    : Colors.transparent,
                width: 2,
              ),
            ),
          ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            minimumSize: const Size(44, 42),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            foregroundColor: JournalPalette.ink,
            backgroundColor: JournalPalette.card,
            shape: const RoundedRectangleBorder(),
            side: const BorderSide(color: JournalPalette.brassDark),
            textStyle: JournalPalette.body.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.focused)
                    ? JournalPalette.ink
                    : JournalPalette.brassDark,
                width: states.contains(WidgetState.focused) ? 2 : 1,
              ),
            ),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style:
          TextButton.styleFrom(
            shape: const RoundedRectangleBorder(),
            minimumSize: const Size(44, 40),
            foregroundColor: JournalPalette.binding,
            textStyle: JournalPalette.body.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ).copyWith(
            backgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? JournalPalette.selected
                  : null,
            ),
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.focused)
                    ? JournalPalette.ink
                    : Colors.transparent,
                width: 2,
              ),
            ),
          ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style:
          IconButton.styleFrom(
            shape: const RoundedRectangleBorder(),
            minimumSize: const Size(42, 42),
            foregroundColor: JournalPalette.ink,
          ).copyWith(
            backgroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? JournalPalette.selected
                  : null,
            ),
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.focused)
                    ? JournalPalette.ink
                    : Colors.transparent,
                width: 2,
              ),
            ),
          ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: JournalPalette.card,
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderSide: BorderSide(color: JournalPalette.brassDark),
        borderRadius: BorderRadius.zero,
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: JournalPalette.olive, width: 2),
        borderRadius: BorderRadius.zero,
      ),
    ),
    tooltipTheme: const TooltipThemeData(
      textStyle: TextStyle(
        fontFamily: 'ModernSans',
        fontSize: 13,
        color: JournalPalette.card,
        height: 1.4,
      ),
      decoration: BoxDecoration(
        color: JournalPalette.ink,
        borderRadius: BorderRadius.zero,
      ),
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      waitDuration: Duration(milliseconds: 450),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: JournalPalette.olive,
      linearTrackColor: JournalPalette.inset,
    ),
  );
}

/// The image is decoration only. Names, facts, and controls stay live widgets.
BoxDecoration journalPaperDecoration({bool inset = false}) => BoxDecoration(
  color: inset ? JournalPalette.inset : JournalPalette.page,
  image: const DecorationImage(
    image: AssetImage(JournalPalette.paperAsset),
    fit: BoxFit.cover,
    opacity: 0.09,
    filterQuality: FilterQuality.low,
  ),
  border: Border.all(color: JournalPalette.rule),
);

BoxDecoration journalTabDecoration({
  bool selected = false,
  bool enabled = true,
}) => BoxDecoration(
  color: selected
      ? JournalPalette.selected
      : enabled
      ? JournalPalette.card
      : JournalPalette.inset,
  border: Border(
    bottom: BorderSide(
      color: selected ? JournalPalette.binding : JournalPalette.rule,
      width: selected ? 3 : 1,
    ),
  ),
);

/// A quiet live panel on the journal page, optionally with ledger ruling.
class JournalSurface extends StatelessWidget {
  const JournalSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.inset = false,
    this.lined = false,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool inset;
  final bool lined;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: journalPaperDecoration(inset: inset),
    child: CustomPaint(
      painter: lined ? const _LedgerRuling() : null,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class _LedgerRuling extends CustomPainter {
  const _LedgerRuling();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = JournalPalette.rule.withValues(alpha: 0.18)
      ..strokeWidth = 0.6;
    for (var y = 28.0; y < size.height; y += 28) {
      canvas.drawLine(Offset(9, y), Offset(size.width - 9, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _LedgerRuling oldDelegate) => false;
}

/// A newspaper column gutter. It never intercepts input.
class JournalBinding extends StatelessWidget {
  const JournalBinding({super.key, this.width = 26});
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: SizedBox(
        width: width,
        child: const CustomPaint(painter: _BindingPainter()),
      ),
    ),
  );
}

class _BindingPainter extends CustomPainter {
  const _BindingPainter();
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final x = (size.width / 2).floorToDouble();
    final pen = Paint()..color = JournalPalette.rule;
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), pen);
    if (size.height < 48) return;
    canvas.drawRect(
      Rect.fromLTWH(x - 1, 0, 3, 32),
      pen..color = JournalPalette.binding,
    );
  }

  @override
  bool shouldRepaint(covariant _BindingPainter oldDelegate) => false;
}
