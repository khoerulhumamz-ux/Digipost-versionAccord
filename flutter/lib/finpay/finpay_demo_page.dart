import 'package:flutter/material.dart';
import 'finpay_api.dart';

class FinpayDemoPage extends StatefulWidget {
  const FinpayDemoPage({super.key, required this.api});
  final FinpayApi api;

  @override
  State<FinpayDemoPage> createState() => _FinpayDemoPageState();
}

class _FinpayDemoPageState extends State<FinpayDemoPage> {
  final _phone = TextEditingController(text: '081234567890');
  final _amount = TextEditingController(text: '10000');
  final _name = TextEditingController(text: 'Demo DigiPOST User');
  bool _loading = false;
  String? _partnerReference;
  String _result = 'Ready to test Finpay Money SNAP demo.';

  Future<void> _run(Future<Map<String, dynamic>> Function() action) async {
    setState(() => _loading = true);
    try {
      final result = await action();
      setState(() {
        _result = result.toString();
        _partnerReference ??= result['partnerReferenceNo']?.toString();
      });
    } catch (e) {
      setState(() => _result = 'Error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _phone.dispose();
    _amount.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final amount = _amount.text.trim();
    return Scaffold(
      appBar: AppBar(title: const Text('DigiPOST • Finpay Demo')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Finpay Money', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const Text('SNAP sandbox / mock integration'),
          const SizedBox(height: 20),
          TextField(controller: _phone, keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Customer number')),
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Customer name')),
          TextField(controller: _amount, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Amount (IDR)')),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : () => _run(() => widget.api.inquiry(
              customerNumber: _phone.text.trim(), amount: amount)),
            child: const Text('1. Account Inquiry'),
          ),
          FilledButton.tonal(
            onPressed: _loading || _partnerReference == null ? null : () => _run(() =>
              widget.api.topup(
                partnerReferenceNo: _partnerReference!,
                customerNumber: _phone.text.trim(),
                customerName: _name.text.trim(),
                amount: amount,
                feeAmount: '2500',
              )),
            child: const Text('2. Top Up'),
          ),
          OutlinedButton(
            onPressed: _loading || _partnerReference == null ? null : () => _run(() =>
              widget.api.status(partnerReferenceNo: _partnerReference!)),
            child: const Text('3. Check Status'),
          ),
          if (_loading) const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 16),
          SelectableText('Reference: ${_partnerReference ?? "-"}\n\n$_result'),
        ],
      ),
    );
  }
}
