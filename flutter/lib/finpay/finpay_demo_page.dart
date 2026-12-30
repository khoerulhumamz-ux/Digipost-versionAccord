import 'package:material_ui/material_ui.dart';

import 'finpay_api.dart';

class FinpayDemoPage extends StatefulWidget {
  const FinpayDemoPage({super.key, required this.api});

  final FinpayApi api;

  @override
  State<FinpayDemoPage> createState() => _FinpayDemoPageState();
}

class _FinpayDemoPageState extends State<FinpayDemoPage> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController(text: '081234567890');
  final _amount = TextEditingController(text: '10000');
  final _name = TextEditingController(text: 'Demo DigiPOST User');
  bool _loading = false;
  String? _partnerReference;
  String? _resultTitle;
  String? _resultMessage;
  String? _transactionStatus;
  bool _hasError = false;

  Future<void> _run(Future<Map<String, dynamic>> Function() action) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _hasError = false;
    });

    try {
      final result = await action();
      final responseData = result['data'];
      final nestedData = responseData is Map ? responseData : null;
      final provider = result['provider'];
      final providerData = provider is Map ? provider : null;
      final response = providerData ?? nestedData ?? result;
      final reference =
          result['partnerReferenceNo'] ??
          nestedData?['partner_reference_no'] ??
          nestedData?['partnerReferenceNo'];
      final status =
          nestedData?['status'] ??
          response['transactionStatusDesc'] ??
          response['transactionStatus'];

      if (!mounted) return;
      setState(() {
        if (reference != null) _partnerReference = reference.toString();
        _transactionStatus = status?.toString();
        _resultTitle =
            result['responseMessage']?.toString() ??
            response['responseMessage']?.toString() ??
            'Permintaan berhasil';
        _resultMessage =
            response['transactionStatusDesc']?.toString() ??
            response['customerName']?.toString() ??
            'Respons demo berhasil diterima.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _resultTitle = 'Permintaan belum berhasil';
        _resultMessage = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _selectAmount(int amount) {
    setState(() => _amount.text = amount.toString());
  }

  String _rupiah(String value) {
    final amount = int.tryParse(value) ?? 0;
    final digits = amount.toString();
    final grouped = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (match) => '${match[1]}.',
    );
    return 'Rp $grouped';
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
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 22),
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: const BorderSide(color: Color(0xFFE7ECF4)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _sectionNumber('01'),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Detail pelanggan',
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF172B4D),
                                        ),
                                      ),
                                      SizedBox(height: 3),
                                      Text(
                                        'Masukkan nomor akun Finpay Money',
                                        style: TextStyle(
                                          color: Color(0xFF75829A),
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            TextFormField(
                              controller: _phone,
                              keyboardType: TextInputType.phone,
                              decoration: _inputDecoration(
                                label: 'Nomor ponsel',
                                hint: 'Contoh: 081234567890',
                                icon: Icons.phone_iphone_rounded,
                              ),
                              validator: (value) {
                                final number = value?.trim() ?? '';
                                if (number.isEmpty) {
                                  return 'Nomor ponsel wajib diisi';
                                }
                                if (number.length < 8) {
                                  return 'Periksa kembali nomor ponsel';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              controller: _name,
                              textCapitalization: TextCapitalization.words,
                              decoration: _inputDecoration(
                                label: 'Nama pelanggan',
                                hint: 'Nama sesuai akun',
                                icon: Icons.person_outline_rounded,
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Nama pelanggan wajib diisi'
                                  : null,
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Pilih nominal',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF344563),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 9,
                              runSpacing: 9,
                              children: [10000, 25000, 50000]
                                  .map((value) => _amountChip(value, colors))
                                  .toList(),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              key: const Key('amount-input'),
                              controller: _amount,
                              keyboardType: TextInputType.number,
                              decoration: _inputDecoration(
                                label: 'Nominal lainnya',
                                hint: 'Masukkan nominal',
                                icon: Icons.payments_outlined,
                                prefixText: 'Rp ',
                              ),
                              validator: (value) {
                                final amount = num.tryParse(value ?? '');
                                if (amount == null || amount < 1) {
                                  return 'Nominal minimal Rp 1';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 20),
                            _buildPaymentSummary(),
                            const SizedBox(height: 22),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: FilledButton.icon(
                                onPressed: _loading
                                    ? null
                                    : () => _run(
                                        () => widget.api.inquiry(
                                          customerNumber: _phone.text.trim(),
                                          amount: _amount.text.trim(),
                                        ),
                                      ),
                                icon: _loading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.search_rounded,
                                        size: 20,
                                      ),
                                label: Text(
                                  _loading ? 'Memproses...' : 'Cek akun',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: OutlinedButton.icon(
                                onPressed: _loading || _partnerReference == null
                                    ? null
                                    : () => _run(
                                        () => widget.api.topup(
                                          partnerReferenceNo:
                                              _partnerReference!,
                                          customerNumber: _phone.text.trim(),
                                          customerName: _name.text.trim(),
                                          amount: _amount.text.trim(),
                                          feeAmount: '2500',
                                        ),
                                      ),
                                icon: const Icon(
                                  Icons.account_balance_wallet_outlined,
                                  size: 19,
                                ),
                                label: const Text(
                                  'Lanjutkan top up',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: TextButton.icon(
                                onPressed: _loading || _partnerReference == null
                                    ? null
                                    : () => _run(
                                        () => widget.api.status(
                                          partnerReferenceNo:
                                              _partnerReference!,
                                        ),
                                      ),
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 18,
                                ),
                                label: const Text('Periksa status transaksi'),
                              ),
                            ),
                            if (_resultTitle != null) ...[
                              const SizedBox(height: 12),
                              _buildResultCard(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 15,
                        color: Color(0xFF8290A5),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Demo aman • Tidak ada transaksi uang sungguhan',
                        style: TextStyle(
                          color: Color(0xFF8290A5),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF123C7A), Color(0xFF1768B5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF155EEF).withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'DigiPOST',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.circle, size: 7, color: Color(0xFF159447)),
                    SizedBox(width: 6),
                    Text(
                      'MODE DEMO',
                      style: TextStyle(
                        color: Color(0xFF166534),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          const Text(
            'Top up lebih mudah',
            style: TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Isi saldo Finpay Money dalam beberapa langkah.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountChip(int amount, ColorScheme colors) {
    final isSelected = _amount.text == amount.toString();
    return ChoiceChip(
      label: Text(_rupiah(amount.toString())),
      selected: isSelected,
      onSelected: (_) => _selectAmount(amount),
      showCheckmark: false,
      labelStyle: TextStyle(
        color: isSelected ? colors.primary : const Color(0xFF52627A),
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      backgroundColor: const Color(0xFFF8FAFD),
      selectedColor: const Color(0xFFEAF1FF),
      side: BorderSide(
        color: isSelected
            ? colors.primary.withValues(alpha: 0.45)
            : const Color(0xFFE3E9F2),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _buildPaymentSummary() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFD),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE9EEF5)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Nominal top up',
                  style: TextStyle(color: Color(0xFF75829A), fontSize: 13),
                ),
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _amount,
                builder: (context, value, _) => Text(
                  _rupiah(value.text),
                  style: const TextStyle(
                    color: Color(0xFF344563),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Biaya layanan',
                  style: TextStyle(color: Color(0xFF75829A), fontSize: 13),
                ),
              ),
              Text(
                'Rp 2.500',
                style: TextStyle(
                  color: Color(0xFF344563),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    final color = _hasError ? const Color(0xFFB42318) : const Color(0xFF16794A);
    final background = _hasError
        ? const Color(0xFFFFF4F2)
        : const Color(0xFFF0FBF5);
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: _hasError ? const Color(0xFFFAD4CE) : const Color(0xFFD5F2E0),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _hasError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline,
            color: color,
            size: 21,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _resultTitle ?? '',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                if (_resultMessage != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _resultMessage!,
                    style: const TextStyle(
                      color: Color(0xFF52627A),
                      fontSize: 13,
                    ),
                  ),
                ],
                if (_transactionStatus != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Status: $_transactionStatus',
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (_partnerReference != null) ...[
                  const SizedBox(height: 8),
                  SelectableText(
                    'Ref: $_partnerReference',
                    style: const TextStyle(
                      color: Color(0xFF52627A),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionNumber(String value) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        value,
        style: const TextStyle(
          color: Color(0xFF155EEF),
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    String? prefixText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefixText,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: const Color(0xFFFBFCFE),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE1E7F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE1E7F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF155EEF), width: 1.5),
      ),
    );
  }
}
