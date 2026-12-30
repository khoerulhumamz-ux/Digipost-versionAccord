import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:digipost_finpay/finpay/finpay_api.dart';
import 'package:digipost_finpay/main.dart';

void main() {
  testWidgets('shows the top-up form and lets users choose a preset amount', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      DigiPostApp(
        api: FinpayApi(
          baseUrl: 'http://127.0.0.1:8000/api',
          demoKey: 'test-key',
        ),
      ),
    );

    expect(find.text('Top up lebih mudah'), findsOneWidget);
    expect(find.text('Detail pelanggan'), findsOneWidget);
    expect(find.text('Cek akun'), findsOneWidget);
    expect(find.text('Lanjutkan top up'), findsOneWidget);

    await tester.tap(find.text('Rp 25.000'));
    await tester.pump();

    final amountField = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('amount-input')),
        matching: find.byType(TextField),
      ),
    );
    expect(amountField.controller!.text, '25000');
  });
}
