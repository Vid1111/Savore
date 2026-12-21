import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:savore/widgets.dart';

void main() {
  testWidgets('AsyncView with data already loaded shows no spinner', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: AsyncView<String>(initial: 'ready', load: () async => 'x', builder: (_, v) => Text(v))));
    expect(find.text('ready'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('Barcode spinner appears only for slow lookups and survives Back', (tester) async {
    final slow = MockClient((_) async {
      await Future<void>.delayed(const Duration(seconds: 1));
      return http.Response('{"detail":"boom"}', 500);
    });
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) =>
                      TextButton(onPressed: () => openBarcode(context, '123456'), child: const Text('go'))))));
      await tester.tap(find.text('go'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('go'), findsOneWidget);
    }, () => slow);
  });
}
