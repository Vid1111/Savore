import 'package:flutter/material.dart';

import '../data/api.dart';
import '../data/models.dart';
import '../widgets.dart';
import 'calculation_screen.dart';
import 'compare_screen.dart';
import 'ingredient_sheet.dart';

/// (server key, label, unit) for each row of the nutrition table.
const _rows = [
  ('energy_kcal', 'Energy', 'kcal'),
  ('protein_g', 'Protein', 'g'),
  ('carbohydrate_g', 'Carbohydrate', 'g'),
  ('total_sugar_g', 'Total sugars', 'g'),
  ('added_sugar_g', 'Added sugar', 'g'),
  ('total_fat_g', 'Total fat', 'g'),
  ('sat_fat_g', 'Saturated fat', 'g'),
  ('trans_fat_g', 'Trans fat', 'g'),
  ('fibre_g', 'Dietary fibre', 'g'),
  ('sodium_mg', 'Sodium', 'mg'),
];

const _levelNames = {
  'added_sugar': 'Added sugar',
  'sat_fat': 'Saturated fat',
  'sodium': 'Sodium',
};

class ProductScreen extends StatelessWidget {
  final int productId;
  final ProductDetail? initial; // already loaded (e.g. right after a barcode lookup)
  const ProductScreen({super.key, required this.productId, this.initial});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Product')),
        body: AsyncView<ProductDetail>(
          initial: initial,
          load: () => Api.product(productId),
          builder: (context, d) => _ProductBody(d),
        ),
      );
}

class _ProductBody extends StatelessWidget {
  final ProductDetail d;
  const _ProductBody(this.d);

  String _fmt(double? v) {
    if (v == null) return 'Not declared';
    return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = d.summary;

    // --- Header ---
    final header = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(p.name, style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w800, height: 1.15)),
      const SizedBox(height: 4),
      Text('${p.brand ?? 'Unknown brand'} · ${p.categoryName}', style: const TextStyle(color: muted)),
      const SizedBox(height: 8),
      Row(children: [
        VegMark(isVeg: p.isVeg, unknown: p.vegUnknown),
        const SizedBox(width: 8),
        Flexible(
          child: Text(p.vegUnknown ? 'Veg / non-veg not declared' : (p.isVeg ? 'Vegetarian' : 'Non-vegetarian')),
        ),
      ]),
    ]);

    // --- Allergens: safety information, so it comes before the score ---
    final allergens = Card(
      color: d.allergens.isEmpty ? null : const Color(0xFFFFF1D6),
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Icon(d.allergens.isEmpty ? Icons.info_outline : Icons.warning_amber, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
                d.allergens.isEmpty ? 'No common allergens declared' : 'Contains: ${d.allergens.join(', ')}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ]),
      ),
    );

    // --- Score ---
    final score = Padding(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ScoreHeadline(score: d.score.score, band: d.score.band),
        if (!d.score.categoryConfirmed)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Category not confirmed: this score uses the Overall half only.',
                style: TextStyle(fontSize: 13, color: muted)),
          ),
        if (!p.verified)
          Card(
            color: const Color(0xFFE3F2FD),
            margin: const EdgeInsets.only(top: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(p.source == 'off'
                  ? 'Unverified: imported from Open Food Facts and not yet checked by our team. '
                      'Compare it with the pack.'
                  : 'Unverified: added by a user, waiting for a reviewer to check it.'),
            ),
          ),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.tonalIcon(
            icon: const Icon(Icons.compare_arrows),
            label: const Text('Compare'),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => CompareScreen(first: p))),
          ),
          TextButton(
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => CalculationScreen(productId: p.id))),
            child: const Text('How was this calculated?'),
          ),
        ]),
      ]),
    );

    // --- Levels ---
    final levels = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle('Nutrient levels (${d.basis})'),
      for (final e in d.labels.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(child: Text(_levelNames[e.key] ?? e.key)),
            Icon(Icons.circle, size: 12, color: levelColor(e.value)),
            const SizedBox(width: 8),
            SizedBox(
                width: 84,
                child: Text(e.value.label, style: const TextStyle(fontWeight: FontWeight.w700))),
          ]),
        ),
      const Text('Provisional: FSSAI front-of-pack thresholds are not yet notified.',
          style: TextStyle(fontSize: 12, color: muted)),
    ]);

    // --- Nutrition table: fits a phone without sideways scrolling ---
    TableRow row(List<String> cells, {bool head = false}) => TableRow(children: [
          for (var i = 0; i < cells.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              child: Text(cells[i],
                  textAlign: i == 0 ? TextAlign.left : TextAlign.right,
                  style: head ? const TextStyle(fontWeight: FontWeight.w700, fontSize: 13) : null),
            ),
        ]);
    String amount(double? v, String unit, String missing) => v == null ? missing : '${_fmt(v)} $unit';
    final table = Table(
      columnWidths: const {
        0: FlexColumnWidth(1.6),
        1: FlexColumnWidth(1.2),
        2: FlexColumnWidth(1.2),
        3: FlexColumnWidth(0.8),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        row(['Nutrient', d.basis, 'per ${_fmt(d.serveSize)} ${d.serveUnit} serve', '%RDA*'], head: true),
        for (final (key, label, unit) in _rows)
          row([
            label,
            amount(d.per100[key], unit, 'Not declared'),
            amount(d.perServe[key], unit, '–'),
            d.rdaPercent[key] == null ? '–' : '${d.rdaPercent[key]}%',
          ]),
      ],
    );

    // --- Ingredients ---
    final ingredients = Wrap(spacing: 8, runSpacing: 8, children: [
      for (final ing in d.ingredients)
        ing.id != null
            ? ActionChip(
                backgroundColor: mint,
                label: Text(ing.insCode == null ? ing.name : '${ing.name} (${ing.insCode})'),
                onPressed: () => showIngredientSheet(context, ing),
              )
            : Chip(backgroundColor: background, label: Text(ing.name)), // not in our reference list: nothing to explain yet
    ]);

    final disclaimer = Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Text(
        'Barcode ${p.barcode}\n'
        '*%RDA uses FSSAI reference values (and ICMR-NIN for protein, carbohydrate and fibre). '
        '${d.disclaimer}'
        '${p.source == 'off' ? '\n\nProduct data: Open Food Facts contributors, licensed under the ODbL.' : ''}',
        style: const TextStyle(fontSize: 12, color: muted),
      ),
    );

    final left = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Enter(0, child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [header, allergens]))),
      Enter(1, child: Panel(child: score)),
      Enter(2, child: Panel(child: levels)),
    ]);
    final right = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Enter(3,
          child: Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle('Nutrition information'),
            table,
          ]))),
      Enter(4,
          child: Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle('Ingredients (tap for details)'),
            ingredients,
          ]))),
      disclaimer,
    ]);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      child: PageBody(
        child: isWide(context)
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: left),
                const SizedBox(width: 48),
                Expanded(child: right),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [left, right]),
      ),
    );
  }
}
