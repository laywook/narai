import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/measure_text.dart';
import '../../../core/widgets/page_body.dart';

/// Where the red sheet lies over a Deck's answers. Places are a share of the
/// way it slides: 0 covers the answers, 1 leaves only its edge in sight.
/// Notifies while it moves.
class AnswerSheet extends ChangeNotifier {
  AnswerSheet(TickerProvider vsync) {
    _ticker = vsync.createTicker(_glide);
  }

  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// How far the sheet slides, in pixels.
  double travel = 1;
  bool reduceMotion = false;

  /// Where the sheet should be, and the parts of it that were slid at a single
  /// Entry.
  double _all = 0;
  final _own = <int, double>{};

  /// Where they are drawn on their way there.
  double _shownAll = 0;
  final _shownOwn = <int, double>{};

  ({int? entry, double from})? _drag;
  double _dragged = 0;

  bool _used = false;

  /// It has been moved, so nobody needs to be told that it can.
  bool get used => _used;

  bool get coversAll => _all == 0 && _own.isEmpty;

  bool covers(int entry) => _goal(entry) < 1;

  double get shownAll => _shownAll;

  double shown(int entry) => _shownOwn[entry] ?? _shownAll;

  double _goal(int? entry) => entry == null ? _all : _own[entry] ?? _all;

  /// Starts a slide of the whole sheet, or at one [entry] only.
  void dragStart(int? entry) {
    _drag = (entry: entry, from: entry == null ? _shownAll : shown(entry));
    _dragged = 0;
  }

  void dragUpdate(double by) {
    if (_drag case (:final entry, :final from)?) {
      _dragged += by;
      _slide(entry, (from + _dragged / travel).clamp(0, 1));
    }
  }

  /// A flick finishes by itself, and so does a slide with little left to go. A
  /// nudge falls back. Anything between stays where it was left.
  void dragEnd(double velocity) {
    if (_drag case (:final entry, :final from)?) {
      final at = _goal(entry);
      _drag = null;
      final flick = velocity.abs() > 450;
      final end = (flick ? velocity > 0 : at > from) ? 1.0 : 0.0;
      final left = (end - at).abs() * travel;
      _slide(
        entry,
        flick || left < 70
            ? end
            : travel - left < 24
            ? 1 - end
            : at,
      );
    }
  }

  /// The whole slide in one tap, for anyone who cannot drag.
  void toggle(int entry) => _slide(entry, covers(entry) ? 1 : 0);

  void toggleAll() {
    if (coversAll) return _slide(null, 1);
    _own.clear();
    _slide(null, 0);
  }

  void open(int entry) => _slide(entry, 1);

  /// Forgets Entries that have left the Deck.
  void keepOnly(Set<int> entries) =>
      _own.removeWhere((entry, _) => !entries.contains(entry));

  void _slide(int? entry, double to) {
    _used = true;
    if (entry != null) {
      _shownOwn[entry] = shown(entry);
      _own[entry] = to;
      if (_drag == null && to == _all) _own.remove(entry);
    } else {
      // To the right it only reveals and to the left it only covers, so a word
      // opened by hand stays open until the edge passes it.
      if (to != _all) {
        _own.updateAll((_, at) => to > _all ? max(at, to) : min(at, to));
      }
      _own.removeWhere((_, at) => at == to);
      _all = to;
    }
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
    notifyListeners();
  }

  void _glide(Duration now) {
    final share = reduceMotion
        ? 1.0
        : 1 - exp(-min(40.0, (now - _last).inMicroseconds / 1000) / 60);
    _last = now;
    double near(double at, double goal, {required bool held}) =>
        held || (goal - at).abs() * travel < 0.5
        ? goal
        : at + (goal - at) * share;

    final drag = _drag;
    _shownAll = near(_shownAll, _all, held: drag != null && drag.entry == null);
    _shownOwn.updateAll(
      (entry, at) => near(at, _goal(entry), held: drag?.entry == entry),
    );
    _shownOwn.removeWhere(
      (entry, at) => !_own.containsKey(entry) && at == _shownAll,
    );
    if (_shownAll == _all &&
        _shownOwn.entries.every((part) => part.value == _goal(part.key))) {
      _ticker.stop();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

/// Slides the [sheet] sideways where [child] is touched: at one [entry], or
/// all of it.
class SheetSlider extends StatelessWidget {
  const SheetSlider({
    super.key,
    required this.sheet,
    this.entry,
    required this.child,
  });

  final AnswerSheet sheet;
  final int? entry;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    excludeFromSemantics: true,
    onHorizontalDragStart: (_) => sheet.dragStart(entry),
    onHorizontalDragUpdate: (details) => sheet.dragUpdate(details.delta.dx),
    onHorizontalDragEnd: (details) => sheet.dragEnd(details.primaryVelocity!),
    child: child,
  );
}

/// The sheet's tilt, because it was put down by hand.
const _tilt = 0.7 * pi / 180;

const _tabHeight = 46.0;

/// Where the sheet's top edge lies, and the list's line just below it.
const _top = 8 + _tabHeight;

/// The line above the words, with the sheet standing over it. Its Geser tab
/// slides all of it. Pinned above the list, it draws the whole sheet, because
/// one sheet covers every row.
class AnswerSheetHeader extends StatelessWidget {
  const AnswerSheetHeader({
    super.key,
    required this.sheet,
    required this.listKey,
    required this.shareOf,
  });

  static const height = _top + 8;

  /// Room for the word, left of the sheet.
  static const wordWidth = 132.0;

  /// The part of the sheet that stays in sight. Android's back swipe takes the
  /// screen's edge, so enough of the tab stays clear of it to pull it back.
  static double edgeInSight(BuildContext context) =>
      max(44, MediaQuery.systemGestureInsetsOf(context).right + 30);

  /// Where the sheet's left edge lies while it covers the answers.
  static double edge(BuildContext context) =>
      PageBody.gutters(context).left + (usesLargeText(context) ? 0 : wordWidth);

  final AnswerSheet sheet;

  /// The words' [SliverList].
  final GlobalKey listKey;

  /// How far the sheet is slid at a row of that list.
  final double Function(int index) shareOf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final gutters = PageBody.gutters(context);
    final screen = MediaQuery.sizeOf(context);
    final left = edge(context);
    final style = theme.textTheme.titleSmall!.copyWith(color: colors.onSheet);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6);
    final tabWidth =
        measureText(context, l10n.slideSheet, style, textScaler: scaler).width +
        58;

    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: ColoredBox(color: theme.colorScheme.surface)),
          Positioned(
            left: gutters.left,
            right: gutters.right,
            bottom: 0,
            height: 2,
            child: ColoredBox(color: theme.colorScheme.onSurface),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: _SheetPainter(
                context: context,
                sheet: sheet,
                position: Scrollable.of(context).position,
                // Large text has a strip on each answer instead.
                list: usesLargeText(context) ? null : listKey,
                shareOf: shareOf,
                edge: left,
                tabWidth: tabWidth,
                screen: screen,
                color: colors.sheet,
                shadow: theme.brightness == Brightness.dark
                    ? const Color(0x80030512)
                    : const Color(0x33141B3C),
              ),
            ),
          ),
          if (!usesLargeText(context))
            Positioned(
              left: left + tabWidth + 12,
              right: 12,
              top: _top - _tabHeight,
              height: _tabHeight,
              child: ExcludeSemantics(
                child: ListenableBuilder(
                  listenable: sheet,
                  builder: (context, child) => AnimatedOpacity(
                    opacity: sheet.used ? 0 : 1,
                    duration: motion(context, 200),
                    child: child,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.slideSheetHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: left,
            top: _top - _tabHeight,
            width: tabWidth,
            bottom: 0,
            child: ListenableBuilder(
              listenable: sheet,
              builder: (context, child) => Transform.translate(
                offset: Offset(sheet.shownAll * sheet.travel, 0),
                child: Semantics(
                  key: const Key('deck.slide'),
                  container: true,
                  button: true,
                  label: sheet.coversAll ? l10n.openAnswers : l10n.coverAnswers,
                  child: child,
                ),
              ),
              child: SheetSlider(
                sheet: sheet,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: sheet.toggleAll,
                    child: ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 13, bottom: 6),
                        child: Transform.rotate(
                          angle: -_tilt,
                          child: Row(
                            children: [
                              Icon(Icons.code, size: 20, color: colors.onSheet),
                              const SizedBox(width: 12),
                              Text(
                                l10n.slideSheet,
                                textScaler: scaler,
                                style: style,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws the sheet as one outline: its top edge with the tab, then its left
/// edge, cut square at each word that was slid on its own.
class _SheetPainter extends CustomPainter {
  _SheetPainter({
    required this.context,
    required this.sheet,
    required ScrollPosition position,
    required this.list,
    required this.shareOf,
    required this.edge,
    required this.tabWidth,
    required this.screen,
    required this.color,
    required this.shadow,
  }) : super(repaint: Listenable.merge([sheet, position]));

  final BuildContext context;
  final AnswerSheet sheet;
  final GlobalKey? list;
  final double Function(int index) shareOf;
  final double edge;
  final double tabWidth;
  final Size screen;
  final Color color;
  final Color shadow;

  /// Each row's top and bottom, from the header's top, and its share. Rows are
  /// as tall as their text, so this asks the list where they are now.
  Iterable<(double, double, double)> _rows() sync* {
    final header = context.findRenderObject();
    final rows = list?.currentContext?.findRenderObject();
    if (header is! RenderBox || rows is! RenderSliverMultiBoxAdaptor) return;
    for (var row = rows.firstChild; row != null; row = rows.childAfter(row)) {
      final top = header.globalToLocal(row.localToGlobal(Offset.zero)).dy;
      yield (top, top + row.size.height, shareOf(rows.indexOf(row)));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    const tabTop = _top - _tabHeight;
    const corner = 8.0;
    final left = edge + sheet.shownAll * sheet.travel;
    // The tilt must not bare the page at the far side.
    final right = max(screen.width, left + tabWidth) + 40;
    final outline = Path()
      ..moveTo(list == null ? left + tabWidth : right, _top)
      ..lineTo(left + tabWidth, _top)
      ..lineTo(left + tabWidth, tabTop + corner)
      ..quadraticBezierTo(
        left + tabWidth,
        tabTop,
        left + tabWidth - corner,
        tabTop,
      )
      ..lineTo(left + corner, tabTop)
      ..quadraticBezierTo(left, tabTop, left, tabTop + corner);
    if (list == null) {
      outline.lineTo(left, _top);
    } else {
      var x = left;
      var end = size.height;
      void cut(double y, double to) {
        outline
          ..lineTo(x, y)
          ..lineTo(to, y);
        x = to;
      }

      for (final (top, bottom, share) in _rows()) {
        if (bottom <= size.height || top > screen.height) continue;
        cut(max(size.height, top), edge + share * sheet.travel);
        end = bottom;
      }
      cut(end, left);
      outline
        ..lineTo(left, screen.height)
        ..lineTo(right, screen.height);
    }
    outline.close();

    canvas
      ..save()
      ..translate(edge, _top)
      // On a tall or wide screen the full tilt would bare the ends of answers.
      ..rotate(-min(_tilt, 8 / screen.longestSide))
      ..translate(-edge, -_top)
      ..drawPath(
        outline.shift(const Offset(0, 2)),
        Paint()
          ..color = shadow
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      )
      // Light catches the edge of the plastic.
      ..drawPath(
        outline,
        Paint()..color = Color.lerp(color, Colors.white, 0.26)!,
      )
      ..clipPath(outline)
      ..drawPath(outline.shift(const Offset(1.5, 1.5)), Paint()..color = color)
      ..restore();
  }

  @override
  bool shouldRepaint(_SheetPainter old) => true;
}
