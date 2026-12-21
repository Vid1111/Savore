import 'dart:async';

import 'package:flutter/material.dart';

import 'data/api.dart';
import 'data/models.dart';
import 'screens/manual_submit_screen.dart';
import 'screens/product_screen.dart';

// ---------- Responsive helpers ----------

bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 800;

/// Centres content and caps its width so it reads well on tablets/desktop.
class PageBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const PageBody({super.key, required this.child, this.maxWidth = 1100});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}

// ---------- Loading / error wrapper ----------

const easeOut = Cubic(0.23, 1, 0.32, 1);
const motionFast = Duration(milliseconds: 200);

/// Loads data from the server and shows a spinner, an error with Retry, or the result.
/// Pass [initial] when you already have the data (skips the first load).
class AsyncView<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final T? initial;
  final double? loadingHeightFactor; // 1 = shrink-wrap the spinner (bottom sheets)
  const AsyncView(
      {super.key, required this.load, required this.builder, this.initial, this.loadingHeightFactor});

  @override
  State<AsyncView<T>> createState() => _AsyncViewState<T>();
}

class _AsyncViewState<T> extends State<AsyncView<T>> {
  late Future<T> _future =
      widget.initial != null ? Future.value(widget.initial as T) : widget.load();

  void _retry() => setState(() => _future = widget.load());

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: _future,
        initialData: widget.initial,
        builder: (context, snap) {
          final Widget child;
          if (snap.connectionState != ConnectionState.done && !snap.hasData) {
            child = widget.loadingHeightFactor == null
                ? const _Placeholder(key: ValueKey('loading'))
                : Center(
                    key: const ValueKey('loading'),
                    heightFactor: widget.loadingHeightFactor,
                    child: const CircularProgressIndicator());
          } else if (snap.hasError) {
            child = Center(
              key: const ValueKey('error'),
              heightFactor: widget.loadingHeightFactor,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cloud_off, size: 48),
                  const SizedBox(height: 12),
                  Text('${snap.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _retry, child: const Text('Try again')),
                ]),
              ),
            );
          } else {
            child = KeyedSubtree(key: const ValueKey('data'), child: widget.builder(context, snap.data as T));
          }
          return AnimatedSwitcher(
            duration: motionFast,
            switchInCurve: easeOut,
            switchOutCurve: easeOut.flipped,
            // passthrough keeps the parent's constraints for both children
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              fit: StackFit.passthrough,
              children: [...previous, if (current != null) current],
            ),
            child: child,
          );
        },
      );
}

// ---------- Navigation helpers ----------

bool _lookingUp = false;

/// Barcode lookup on the server: product page if found, otherwise the "Not found" form.
Future<void> openBarcode(BuildContext context, String code) async {
  if (_lookingUp) return;
  _lookingUp = true;
  final nav = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final spinner = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(canPop: false, child: Center(child: CircularProgressIndicator())));
  // Only slow lookups show a spinner; removing the route skips its exit transition.
  final timer = Timer(const Duration(milliseconds: 300), () => nav.push(spinner));
  void close() {
    timer.cancel();
    if (spinner.isActive) nav.removeRoute(spinner);
  }

  try {
    final detail = await Api.byBarcode(code);
    close();
    if (detail != null) {
      addRecent(detail.summary);
      nav.push(MaterialPageRoute(
          builder: (_) => ProductScreen(productId: detail.summary.id, initial: detail)));
    } else {
      nav.push(MaterialPageRoute(builder: (_) => ManualSubmitScreen(barcode: code)));
    }
  } on ApiException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  } finally {
    close();
    _lookingUp = false;
  }
}

void openProduct(BuildContext context, ProductSummary p) {
  addRecent(p);
  Navigator.push(context, MaterialPageRoute(builder: (_) => ProductScreen(productId: p.id)));
}

// ---------- Colours ----------

/// Neutral blues for the score bands (PRD: no red/green moral framing on the score).
/// The band word is always shown next to the colour.
Color bandColor(String band) => switch (band) {
      'Limit' => const Color(0xFF37474F),
      'Moderate' => const Color(0xFF2F6DA3),
      _ => const Color(0xFF0E7C86), // Better choice
    };

Color levelColor(Level l) => switch (l) {
      Level.low => const Color(0xFF1B8E3E),
      Level.moderate => const Color(0xFFB26A00),
      Level.high => const Color(0xFFDC2626),
    };

// ---------- Small widgets ----------

/// Indian veg (green dot) / non-veg (brown triangle) mark.
class VegMark extends StatelessWidget {
  final bool isVeg;
  final bool unknown; // label doesn't say: grey box with a question mark
  final double size;
  const VegMark({super.key, required this.isVeg, this.unknown = false, this.size = 18});

  @override
  Widget build(BuildContext context) {
    if (unknown) {
      return Tooltip(
        message: 'Veg / non-veg not declared',
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade600, width: 1.6),
              borderRadius: BorderRadius.circular(2)),
          child: Text('?',
              style: TextStyle(fontSize: size * 0.7, fontWeight: FontWeight.bold, color: Colors.grey.shade700)),
        ),
      );
    }
    final c = isVeg ? const Color(0xFF1B8E3E) : const Color(0xFF7B3F00);
    return Tooltip(
      message: isVeg ? 'Vegetarian' : 'Non-vegetarian',
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.18),
        decoration: BoxDecoration(
            border: Border.all(color: c, width: 1.6), borderRadius: BorderRadius.circular(2)),
        child: isVeg
            ? DecoratedBox(decoration: BoxDecoration(color: c, shape: BoxShape.circle))
            : CustomPaint(painter: _TrianglePainter(c)),
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  _TrianglePainter(this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final path = Path()
      ..moveTo(s.width / 2, 0)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TrianglePainter old) => old.color != color;
}

const muted = Color(0xFF55635A);

// DESIGN.md palette
const brandGreen = Color(0xFF45A84A);
const midGreen = Color(0xFF2F9A3C);
const deepGreen = Color(0xFF14532D);
const mint = Color(0xFFD8EEDC);
const peach = Color(0xFFFAE5D6);
const background = Color(0xFFF4F6F3);

/// Screen entry: fades and slides up, 50 ms after the item before it.
class Enter extends StatelessWidget {
  final int index;
  final Widget child;
  const Enter(this.index, {super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = index.clamp(0, 8) * 50;
    final total = 280 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: easeOut),
      builder: (_, t, c) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: c)),
      child: child,
    );
  }
}

/// White rounded panel used to group one topic.
class Panel extends StatelessWidget {
  final Widget child;
  const Panel({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: SizedBox(width: double.infinity, child: child),
        ),
      );
}

/// Soft blocks shown while a screen loads.
class _Placeholder extends StatelessWidget {
  const _Placeholder({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            for (final (i, height) in const [120.0, 76.0, 76.0].indexed)
              Enter(i,
                  child: Container(
                    height: height,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                  )),
          ]),
        ),
      );
}

class ScoreBadge extends StatelessWidget {
  final int score;
  final String band;
  final double size;
  const ScoreBadge({super.key, required this.score, required this.band, this.size = 44});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Score $score, $band',
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: bandColor(band), shape: BoxShape.circle),
          child: Text('$score',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * 0.42)),
        ),
      );
}

/// The score in large type with its place on the 0-100 band scale.
class ScoreHeadline extends StatelessWidget {
  final int score;
  final String band;
  const ScoreHeadline({super.key, required this.score, required this.band});

  @override
  Widget build(BuildContext context) {
    final color = bandColor(band);
    return Semantics(
      label: 'Score $score out of 100, $band',
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 12, children: [
          Text('$score',
              style: TextStyle(fontSize: 88, height: 1, fontWeight: FontWeight.w800, color: color)),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(band, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: color)),
              const Text('out of 100', style: TextStyle(color: muted)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, box) {
          Widget part(int flex, String name) => Expanded(
                flex: flex,
                child: Container(height: 10, color: bandColor(name).withValues(alpha: name == band ? 1 : 0.22)),
              );
          return SizedBox(
            height: 20,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned(
                left: 0,
                right: 0,
                top: 5,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: Row(children: [part(40, 'Limit'), part(30, 'Moderate'), part(30, 'Better choice')]),
                ),
              ),
              Positioned(
                left: (box.maxWidth - 4) * score.clamp(0, 100) / 100,
                child: Container(width: 4, height: 20, color: Theme.of(context).colorScheme.onSurface),
              ),
            ]),
          );
        }),
      ]),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      );
}

/// Row used in search results and recent scans: score circle, name, detail, action pill.
class ProductTile extends StatelessWidget {
  final ProductSummary product;
  const ProductTile({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openProduct(context, p),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            ScoreBadge(score: p.score, band: p.band, size: 50),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      VegMark(isVeg: p.isVeg, unknown: p.vegUnknown, size: 13),
                      const SizedBox(width: 6),
                      Expanded(
                          child: Text(p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700))),
                    ]),
                    const SizedBox(height: 3),
                    Text('${p.band} · ${p.brand ?? 'Unknown brand'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: muted)),
                  ]),
            ),
            const SizedBox(width: 8),
            const DecoratedBox(
              decoration: ShapeDecoration(color: mint, shape: StadiumBorder()),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: Text('View', style: TextStyle(color: deepGreen, fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
