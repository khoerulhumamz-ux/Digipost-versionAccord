import 'package:material_ui/material_ui.dart';

import 'finpay/finpay_api.dart';
import 'finpay/finpay_demo_page.dart';

void main() {
  const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );
  const demoKey = String.fromEnvironment(
    'DIGIPOST_DEMO_KEY',
    defaultValue: 'change-this-demo-key',
  );

  runApp(
    DigiPostApp(
      api: FinpayApi(baseUrl: apiBaseUrl, demoKey: demoKey),
    ),
  );
}

class DigiPostApp extends StatelessWidget {
  const DigiPostApp({super.key, required this.api});

  final FinpayApi api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DigiPOST Finpay Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF155EEF)),
        useMaterial3: true,
      ),
      home: FinpayDemoPage(api: api),
    );
  }
}
