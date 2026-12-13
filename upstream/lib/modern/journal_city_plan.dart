import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lcs_new_age/modern/journal_site_art.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';

const _street = Color(0xFFE6DDC7);
const _pavement = Color(0xFF746F60);
const _paper = JournalPalette.page;
const _ink = JournalPalette.ink;
const _red = JournalPalette.binding;
const _gold = Color(0xFFE3AD3F);
const _focus = Color(0xFF005585);

/// A known, source-provided destination. Geometry has no gameplay meaning.
@immutable
class JournalMapPlace {
  const JournalMapPlace({
    required this.id,
    required this.name,
    required this.kind,
    required this.enabled,
    this.mapLabel,
    this.siteType,
    this.shortcut,
    this.current = false,
    this.queued = false,
    this.details = const [],
  }) : assert(kind == 'city' || kind == 'district' || kind == 'site');

  final String id, name, kind;

  /// Optional concise label; inspection and accessibility retain [name].
  final String? mapLabel;
  final String? siteType, shortcut;
  final bool enabled, current, queued;
  final List<String> details;
}

/// A printed street plan with live, illustrated destination labels.
///
/// Every selectable block comes from [places]. The decorative roofs and roads
/// express neither actual geography nor travel distance. Selecting a block only
/// reports its source ID; the caller owns selection and all engine commands.
class JournalCityPlan extends StatefulWidget {
  const JournalCityPlan({
    super.key,
    required this.places,
    required this.onSelect,
    this.selectedId,
    this.title = 'City plan',
    this.showLabels = true,
    this.showLegend = true,
    this.allowUnavailableInspection = false,
  });

  final List<JournalMapPlace> places;
  final ValueChanged<String> onSelect;
  final String? selectedId;
  final String title;
  final bool showLabels;
  final bool showLegend;
  final bool allowUnavailableInspection;

  @override
  State<JournalCityPlan> createState() => _JournalCityPlanState();
}

class _JournalCityPlanState extends State<JournalCityPlan> {
  final _transform = TransformationController();
  Size? _viewport;
  _PlanLayout? _layout;
  double _fitScale = 1;
  bool _index = false;

  @override
  void didUpdateWidget(JournalCityPlan oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_ids(oldWidget.places) != _ids(widget.places)) _viewport = null;
  }

  String _ids(List<JournalMapPlace> places) =>
      (places.map((p) => p.id).toList()..sort()).join('\u001f');

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _fit() {
    final viewport = _viewport;
    final layout = _layout;
    if (viewport == null || layout == null) return;
    _fitScale = math.min(
      viewport.width / layout.size.width,
      viewport.height / layout.size.height,
    );
    _transform.value = Matrix4.identity()
      ..translateByDouble(
        (viewport.width - layout.size.width * _fitScale) / 2,
        (viewport.height - layout.size.height * _fitScale) / 2,
        0,
        1,
      )
      ..scaleByDouble(_fitScale, _fitScale, 1, 1);
  }

  void _zoom(double factor) {
    final viewport = _viewport;
    if (viewport == null) return;
    final scale = _transform.value.entry(0, 0).abs();
    final next = (scale * factor).clamp(_fitScale * .7, _fitScale * 4);
    final center = viewport.center(Offset.zero);
    _transform.value = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(next / scale, next / scale, 1, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1)
      ..multiply(_transform.value);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final height = constraints.hasBoundedHeight
          ? constraints.maxHeight
          : 480.0;
      final width = constraints.hasBoundedWidth ? constraints.maxWidth : 600.0;
      return SizedBox(
        key: const ValueKey('journal-city-plan'),
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _street,
            border: Border.all(color: _ink),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _toolbar(),
              Expanded(child: _index ? _placeIndex() : _map()),
              if (widget.showLegend) _legend(),
            ],
          ),
        ),
      );
    },
  );

  Widget _toolbar() => Container(
    decoration: const BoxDecoration(
      color: _paper,
      border: Border(bottom: BorderSide(color: _ink, width: 2)),
    ),
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: JournalPalette.title.copyWith(fontSize: 21),
          ),
        ),
        _tool('Zoom out', Icons.remove, _index ? null : () => _zoom(.8)),
        _tool('Zoom in', Icons.add, _index ? null : () => _zoom(1.25)),
        _tool('Fit all locations', Icons.fit_screen, _index ? null : _fit),
        _tool(
          _index ? 'Show city plan' : 'Show location index',
          _index ? Icons.map_outlined : Icons.list_alt,
          () => setState(() => _index = !_index),
        ),
      ],
    ),
  );

  Widget _tool(String tooltip, IconData icon, VoidCallback? callback) =>
      IconButton(
        tooltip: tooltip,
        onPressed: callback,
        icon: Icon(icon, size: 20),
        color: _ink,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 34, minHeight: 36),
        visualDensity: VisualDensity.compact,
      );

  Widget _map() => LayoutBuilder(
    builder: (context, constraints) {
      final viewport = Size(constraints.maxWidth, constraints.maxHeight);
      final layout = _PlanLayout(widget.places, viewport);
      _layout = layout;
      if (_viewport != viewport) {
        _viewport = viewport;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _fit();
        });
      }
      return Stack(
        children: [
          ClipRect(
            child: InteractiveViewer(
              key: const ValueKey('journal-city-pan-zoom'),
              transformationController: _transform,
              constrained: false,
              minScale: .03,
              maxScale: 8,
              boundaryMargin: const EdgeInsets.all(220),
              child: SizedBox(
                width: layout.size.width,
                height: layout.size.height,
                child: CustomPaint(
                  painter: _PlanPainter(layout),
                  child: ValueListenableBuilder<Matrix4>(
                    valueListenable: _transform,
                    builder: (context, transform, child) {
                      // Keep names legible at the default fitted view. Large
                      // campaigns also have the full-size location index.
                      final labelScale = (1 / transform.entry(0, 0).abs())
                          .clamp(1.0, 1.8);
                      return Stack(
                        children: [
                          for (final place in widget.places)
                            Positioned.fromRect(
                              rect: layout.rects[place.id]!,
                              child: _block(place, labelScale),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          if (widget.places.isEmpty)
            const Center(
              child: ColoredBox(
                color: _paper,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'No known locations in this view.',
                    style: TextStyle(color: _ink),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  String _description(JournalMapPlace place) => [
    place.name,
    if (place.shortcut != null) 'Key ${place.shortcut!.toUpperCase()}',
    place.kind,
    if (place.current) 'Current location',
    if (place.queued) 'Queued destination',
    if (place.id == widget.selectedId) 'Selected',
    if (!place.enabled) 'Unavailable',
    ...place.details,
  ].join('. ');

  Widget _block(JournalMapPlace place, double labelScale) {
    final selected = place.id == widget.selectedId;
    final border = selected
        ? _red
        : place.queued
        ? _gold
        : place.enabled
        ? _ink
        : _pavement;
    return Tooltip(
      message: _description(place),
      child: TextButton(
        key: ValueKey('journal-map-place:${place.id}'),
        onPressed: place.enabled || widget.allowUnavailableInspection
            ? () => widget.onSelect(place.id)
            : null,
        style: ButtonStyle(
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          ),
          side: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? const BorderSide(color: _focus, width: 5)
                : BorderSide(
                    color: border,
                    width: states.contains(WidgetState.hovered) || selected
                        ? 4
                        : 2,
                  ),
          ),
          backgroundColor: const WidgetStatePropertyAll(_paper),
          overlayColor: const WidgetStatePropertyAll(JournalPalette.selected),
        ),
        child: Semantics(
          label: _description(place),
          selected: selected,
          excludeSemantics: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: const EdgeInsets.all(3),
                child: Opacity(
                  opacity: place.enabled ? 1 : .55,
                  child: place.kind == 'site'
                      ? ColoredBox(
                          color: journalSiteArtPaper,
                          child: Padding(
                            padding: EdgeInsets.only(
                              bottom: widget.showLabels ? 32 : 0,
                            ),
                            child: JournalSiteArtwork(siteType: place.siteType),
                          ),
                        )
                      : _DistrictArtwork(place: place),
                ),
              ),
              if (place.shortcut != null)
                Positioned(
                  top: 3,
                  left: 3,
                  child: Container(
                    color: _paper,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    child: Text(
                      place.shortcut!.toUpperCase(),
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              if (place.current || place.queued)
                Positioned(
                  top: 7,
                  right: 7,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: place.current ? _red : _gold,
                      border: Border.all(color: _paper, width: 2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      place.current ? Icons.my_location : Icons.flag,
                      size: 19,
                      color: place.current ? _paper : _ink,
                    ),
                  ),
                ),
              if (widget.showLabels)
                Positioned(
                  left: 2,
                  right: 2,
                  bottom: 2,
                  child: Container(
                    color: border,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 4,
                    ),
                    child: DefaultTextStyle(
                      style: JournalPalette.body.copyWith(
                        fontSize: 12 * labelScale,
                        height: 1.12,
                        fontWeight: FontWeight.w700,
                        color: !selected && place.queued
                            ? _ink
                            : JournalPalette.card,
                      ),
                      // Each word is a single line. Flutter's ordinary paragraph
                      // wrapping splits long words when the fitted lot is narrow.
                      child: Wrap(
                        spacing: 3 * labelScale,
                        children: [
                          for (final word
                              in (place.mapLabel ?? place.name).split(
                                RegExp(r'\s+'),
                              ))
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                word,
                                softWrap: false,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeIndex() => Material(
    color: _paper,
    child: SingleChildScrollView(
      key: const ValueKey('journal-location-index'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final place in widget.places)
            ListTile(
              key: ValueKey('journal-map-index:${place.id}'),
              enabled: place.enabled || widget.allowUnavailableInspection,
              selected: place.id == widget.selectedId,
              selectedTileColor: _red.withValues(alpha: .12),
              selectedColor: _red,
              textColor: _ink,
              iconColor: _ink,
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              title: Text(place.name),
              trailing: place.shortcut == null
                  ? null
                  : Text(place.shortcut!.toUpperCase()),
              subtitle: Text(
                [
                  place.kind,
                  if (place.current) 'Current location',
                  if (place.queued) 'Queued destination',
                  if (!place.enabled) 'Unavailable',
                  ...place.details,
                ].join(' · '),
              ),
              leading: Icon(
                place.current
                    ? Icons.my_location
                    : place.queued
                    ? Icons.flag
                    : place.kind == 'site'
                    ? Icons.apartment
                    : Icons.location_city,
                size: 20,
              ),
              onTap: place.enabled || widget.allowUnavailableInspection
                  ? () => widget.onSelect(place.id)
                  : null,
            ),
          if (widget.places.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('No known locations in this view.'),
            ),
        ],
      ),
    ),
  );

  Widget _legend() => Container(
    decoration: const BoxDecoration(
      color: _paper,
      border: Border(top: BorderSide(color: _ink)),
    ),
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Wrap(
      spacing: 10,
      runSpacing: 3,
      children: [
        _legendItem(_ink, 'Selectable'),
        _legendItem(_red, 'Selected'),
        _legendItem(_gold, 'Queued'),
        Text(
          '${widget.places.length} known · Drag to pan',
          style: JournalPalette.small.copyWith(fontSize: 11, color: _ink),
        ),
      ],
    ),
  );

  Widget _legendItem(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 9, height: 9, color: color),
      const SizedBox(width: 4),
      Text(
        label,
        style: JournalPalette.small.copyWith(fontSize: 11, color: _ink),
      ),
    ],
  );
}

// Atlas order: shopping, downtown, industrial / campus, residential, rural.
// These are symbolic illustrations, never a claim about real site geography.
class _DistrictArtwork extends StatelessWidget {
  const _DistrictArtwork({required this.place});
  final JournalMapPlace place;

  int get _cell {
    final name = place.name.toLowerCase();
    if (RegExp(r'shopping|store|shop|mall|dealer|cafe|bar\b|cosmetics|co-op')
        .hasMatch(name)) {
      return 0;
    }
    if (RegExp(r'industrial|warehouse|factory|plant|mill|genetics|laboratory')
        .hasMatch(name)) {
      return 2;
    }
    if (RegExp(r'university|college|campus|school|park\b').hasMatch(name)) {
      return 3;
    }
    if (RegExp(r'outskirts|rural|country|eastern|farm|mountain|desert')
        .hasMatch(name)) {
      return 5;
    }
    if (RegExp(r'residen|apartment|house|shelter|suburb|nursing|home\b')
        .hasMatch(name)) {
      return 4;
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => ClipRect(
      child: OverflowBox(
        // Preserve the square atlas's proportions, cropping the middle of
        // each portrait cell to the landscape lot rather than squashing roofs.
        alignment: Alignment(
          (_cell % 3) - 1.0,
          ((_cell ~/ 3) * 2.0 - 1) *
              (bounds.maxWidth * 1.5) /
              (bounds.maxWidth * 3 - bounds.maxHeight),
        ),
        minWidth: bounds.maxWidth * 3,
        maxWidth: bounds.maxWidth * 3,
        minHeight: bounds.maxWidth * 3,
        maxHeight: bounds.maxWidth * 3,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            .72,
            .65,
            .16,
            0,
            -68,
            .29,
            .75,
            .12,
            0,
            -32,
            .24,
            .53,
            .24,
            0,
            -22,
            0,
            0,
            0,
            1,
            0,
          ]),
          child: Image.asset(
            'assets/modern/district_atlas_v1.webp',
            width: bounds.maxWidth * 3,
            height: bounds.maxWidth * 3,
            fit: BoxFit.fill,
            excludeFromSemantics: true,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, error, stack) => const SizedBox.shrink(),
          ),
        ),
      ),
    ),
  );
}

class _PlanLayout {
  _PlanLayout(List<JournalMapPlace> places, Size viewport) {
    final count = places.length;
    final aspect = (viewport.width / math.max(1, viewport.height)).clamp(
      .5,
      3.0,
    );
    // The five-district overview leaves the diagonal avenues clear. Smaller
    // and larger sets use centered rows, never blank interactive-looking lots.
    final columns = count == 5
        ? 3
        : math.sqrt(count * aspect * .85).round().clamp(2, 7);
    final rows = count == 5 ? 3 : math.max(2, (count / columns).ceil());
    final width = columns * 172.0;
    final height = rows * 146.0;
    size = Size(
      math.max(width, height * aspect),
      math.max(height, width / aspect),
    );
    final ordered = [...places]..sort((a, b) => a.id.compareTo(b.id));
    for (var i = 0; i < count; i++) {
      final slot = count == 5 ? i * 2 : i;
      final row = slot ~/ columns;
      final remaining = count - row * columns;
      final rowStart = count == 5 ? 0.0 : math.max(0, columns - remaining) / 2;
      final x = (slot % columns + .5 + rowStart) * size.width / columns;
      final y = count <= columns
          ? size.height / 2
          : (row + .5) * size.height / rows;
      rects[ordered[i].id] = Rect.fromCenter(
        center: Offset(x, y),
        width: 138,
        height: 108,
      );
    }
  }

  late final Size size;
  final Map<String, Rect> rects = {};
}

/// Decorative street blocks, a river and bridges. This ink never creates
/// destinations, routes or travel distances, and never uses campaign RNG.
class _PlanPainter extends CustomPainter {
  _PlanPainter(this.layout);
  final _PlanLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = _street);

    // Offset the street grid from the printed labels so even a town with
    // only one known site reads as a city, rather than a menu of empty lots.
    canvas.save();
    canvas.rotate(-.14);
    final blockInk = Paint();
    const blocks = [
      Color(0xFFD4CAB5),
      Color(0xFFCDC3AD),
      Color(0xFFD8CDB7),
      Color(0xFFC9C9AF),
    ];
    final blockEdge = Paint()
      ..color = const Color(0xFFBEB49D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .55;
    for (var y = 0; y < h + w * .15; y += 22) {
      for (var x = -44; x < w + h * .15; x += 46) {
        final block = Rect.fromLTWH(x.toDouble(), y.toDouble(), 41, 18);
        final tone = ((x ~/ 46) * 17 + (y ~/ 22) * 7) % 15;
        canvas.drawRect(block, blockInk..color = blocks[tone % 4]);
        canvas.drawRect(block, blockEdge);
        if (tone.isEven) {
          canvas.drawLine(block.centerLeft, block.centerRight, blockEdge);
        } else {
          canvas.drawLine(block.topCenter, block.bottomCenter, blockEdge);
        }
      }
    }
    canvas.restore();

    final river = Path()
      ..moveTo(w * .28, -30)
      ..cubicTo(w * .17, h * .45, w * .79, h * .15, w * .64, h * .56)
      ..cubicTo(w * .56, h * .85, w * .77, h * .73, w * .84, h + 32);
    final pen = Paint()..style = PaintingStyle.stroke;
    void stroke(Path line, Color color, double width) => canvas.drawPath(
      line,
      pen
        ..color = color
        ..strokeWidth = width,
    );
    stroke(river, const Color(0xFF918F7B), 37);
    stroke(river, _paper, 34);
    stroke(river, const Color(0xFF97AEA6), 29);

    final avenues = Path()
      ..moveTo(-10, h * .07)
      ..lineTo(w * .48, h * .44)
      ..lineTo(w + 10, h * .36)
      ..moveTo(w * .73, -10)
      ..lineTo(w * .52, h * .55)
      ..lineTo(w * .54, h + 10)
      ..moveTo(-10, h * .76)
      ..lineTo(w + 10, h * .58);
    stroke(avenues, const Color(0xFF998E76), 10);
    stroke(avenues, _paper, 8);
    stroke(avenues, const Color(0xFFC39168), 1.5);

    final shadow = Paint()..color = const Color(0x66362D20);
    for (final block in layout.rects.values) {
      canvas.drawRect(block.shift(const Offset(3, 4)), shadow);
      canvas.drawRect(block.inflate(1.5), blockInk..color = _paper);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PlanPainter oldDelegate) =>
      oldDelegate.layout.size != layout.size ||
      !mapEquals(oldDelegate.layout.rects, layout.rects);
}
