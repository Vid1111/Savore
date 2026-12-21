import 'package:flutter/material.dart';

import '../data/api.dart';
import '../data/models.dart';
import '../widgets.dart';

/// "How was this calculated?": both halves of the score with sources (from the server).
class CalculationScreen extends StatelessWidget {
  final int productId;
  const CalculationScreen({super.key, required this.productId});

  Future<(ProductSummary, ScoreDetail)> _load() async {
    final detail = await Api.product(productId);
    return (detail.summary, detail.score);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('How was this calculated?')),
        body: AsyncView<(ProductSummary, ScoreDetail)>(
          load: _load,
          builder: (context, data) => _Body(product: data.$1, score: data.$2),
        ),
      );
}

String _signed(double v) => v > 0 ? '+${v.toStringAsFixed(2)}' : v.toStringAsFixed(2);

class _Body extends StatelessWidget {
  final ProductSummary product;
  final ScoreDetail score;
  const _Body({required this.product, required this.score});

  Widget _half(BuildContext context, String title, ScoreHalf half) {
    final t = Theme.of(context).textTheme;
    Widget line(String label, String value, {String? note}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label),
                if (note != null) Text(note, style: const TextStyle(fontSize: 12, color: muted)),
              ]),
            ),
            const SizedBox(width: 12),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        );
    final sources = {for (final f in half.factors) f.source};
    return Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle(title),
      Text('${half.score.toStringAsFixed(1)} / 100',
          style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      line('Starting points', '${half.start}'),
      for (final f in half.factors) line(f.label, _signed(f.points), note: f.note),
      const SizedBox(height: 8),
      Text('Source: ${sources.join('; ')}', style: const TextStyle(fontSize: 12, color: muted)),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    final overall = _half(context, 'Overall half (same for every food)', score.overall);
    final category = score.category == null
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle('Category half not available'),
            Text(score.note ?? 'Category rules are not available for this product yet.'),
          ])
        : _half(context, 'Category half (compared with ${product.categoryName})', score.category!);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: PageBody(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(product.name,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          ScoreHeadline(score: score.score, band: score.band),
          const SizedBox(height: 16),
          Text(
              '${score.blendW} × Overall ${score.overall.score.toStringAsFixed(1)} + '
              '${1 - score.blendW} × Category ${(score.category?.score ?? score.overall.score).toStringAsFixed(1)} '
              '= ${score.scoreExact} → ${score.score}'),
          if (isWide(context))
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: overall),
              const SizedBox(width: 48),
              Expanded(child: category),
            ])
          else ...[
            overall,
            category,
          ],
          const SectionTitle('Bands'),
          const Text('0–39 Limit · 40–69 Moderate · 70–100 Better choice. '
              'The 50/50 blend is a team design choice, not an official FSSAI formula.'),
          const SectionTitle('Sources'),
          const Text(
            '• FSS (Labelling & Display) Regulations 2020: reference values for %RDA\n'
            '• FSS (Advertising & Claims) Regulations 2018: Schedule I “low” levels\n'
            '• WHO South-East Asia Nutrient Profile Model 2017: category thresholds\n'
            '• ICMR-NIN Dietary Guidelines for Indians 2024\n'
            '• Codex General Standard for Food Additives / INS list',
          ),
        ]),
      ),
    );
  }
}
