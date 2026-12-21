import 'package:flutter/material.dart';

import '../data/api.dart';
import '../data/models.dart';
import '../widgets.dart';
import 'compare_screen.dart';
import 'manual_submit_screen.dart';
import 'scanner_screen.dart';
import 'search_results_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _scan(BuildContext context) async {
    final code = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const ScannerScreen()));
    if (code != null && context.mounted) openBarcode(context, code);
  }

  Future<void> _typeBarcode(BuildContext context) async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Type barcode'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'e.g. 8901000000011'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('Look up')),
        ],
      ),
    );
    if (code != null && code.trim().isNotEmpty && context.mounted) {
      openBarcode(context, code);
    }
  }

  void _search(BuildContext context, String q) => Navigator.push(context,
      MaterialPageRoute(builder: (_) => SearchResultsScreen(query: q)));

  @override
  Widget build(BuildContext context) {
    void open(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

    // Green header: headline, search pill, hero card.
    final header = Container(
      decoration: const BoxDecoration(
          color: brandGreen, borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 18, 20, 24),
      child: PageBody(
        maxWidth: 640,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Savoré', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          const Text('Know what’s inside\nthe pack',
              style: TextStyle(color: Colors.white, fontSize: 30, height: 1.12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          SearchBar(
            hintText: 'Search products or brands',
            leading: const Icon(Icons.search),
            elevation: const WidgetStatePropertyAll(0),
            backgroundColor: const WidgetStatePropertyAll(Colors.white),
            onSubmitted: (q) => _search(context, q),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: midGreen, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Check a food in seconds',
                  style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              _ScanPill(onTap: () => _scan(context)),
              const SizedBox(height: 6),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => _typeBarcode(context),
                child: const Text('Type barcode', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ]),
      ),
    );

    Widget action(Color color, IconData icon, String title, String line, VoidCallback onTap) => Expanded(
          child: Card(
            color: color,
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(icon, color: deepGreen),
                  const SizedBox(height: 10),
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(line, style: const TextStyle(fontSize: 12.5)),
                  const SizedBox(height: 8),
                  const Icon(Icons.arrow_forward, size: 18),
                ]),
              ),
            ),
          ),
        );

    final body = Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: PageBody(
        maxWidth: 640,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Enter(1,
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  action(mint, Icons.compare_arrows, 'Compare products', 'Two packs side by side',
                      () => open(const CompareScreen())),
                  const SizedBox(width: 12),
                  action(peach, Icons.add_box_outlined, 'Add a product', 'Not found? Send it in',
                      () => open(const ManualSubmitScreen())),
                ]),
              )),
          const SizedBox(height: 12),
          Enter(2,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final q in const ['Noodles', 'Biscuits', 'Oats', 'Chocolate', 'Peanuts', 'Drink'])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(label: Text(q), onPressed: () => _search(context, q)),
                    ),
                ]),
              )),
          Enter(3,
              child: Row(children: [
                const Expanded(child: SectionTitle('Recent scans')),
                TextButton(onPressed: () => _search(context, ''), child: const Text('See more')),
              ])),
          Enter(4,
              child: ValueListenableBuilder<List<ProductSummary>>(
                valueListenable: recentScans,
                builder: (context, list, _) => list.isEmpty
                    ? const Panel(
                        child: Text('No scans yet. Try barcode 8901000000011, or search “noodles”.',
                            style: TextStyle(color: muted)))
                    : Column(children: [for (final p in list) ProductTile(product: p)]),
              )),
        ]),
      ),
    );

    return Scaffold(
      body: SingleChildScrollView(child: Column(children: [header, body])),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Scan',
        backgroundColor: brandGreen,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        onPressed: () => _scan(context),
        child: const Icon(Icons.qr_code_scanner, size: 28),
      ),
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        height: 68,
        padding: EdgeInsets.zero,
        shape: const CircularNotchedRectangle(),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          TextButton.icon(
              onPressed: () => _search(context, ''),
              icon: const Icon(Icons.list),
              label: const Text('Browse')),
          const SizedBox(width: 56),
          TextButton.icon(
              onPressed: () => open(const CompareScreen()),
              icon: const Icon(Icons.compare_arrows),
              label: const Text('Compare')),
        ]),
      ),
    );
  }
}

/// Primary action: pill with a round arrow knob and chevrons.
class _ScanPill extends StatelessWidget {
  final VoidCallback onTap;
  const _ScanPill({required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const Padding(
            padding: EdgeInsets.all(6),
            child: Row(children: [
              CircleAvatar(
                  radius: 22,
                  backgroundColor: deepGreen,
                  child: Icon(Icons.arrow_forward, color: Colors.white)),
              Expanded(
                child: Text('Scan barcode',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: deepGreen, fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              ExcludeSemantics(child: Icon(Icons.keyboard_double_arrow_right, color: brandGreen)),
              SizedBox(width: 10),
            ]),
          ),
        ),
      );
}
