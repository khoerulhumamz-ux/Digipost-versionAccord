import 'dart:convert';
import 'package:http/http.dart' as http;

class FinpayApi {
  FinpayApi({
    required this.baseUrl,
    required this.demoKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl; // e.g. http://10.0.2.2:8000/api
  final String demoKey;
  final http.Client _client;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'X-DIGIPOST-DEMO-KEY': demoKey,
  };

  Future<Map<String, dynamic>> inquiry({
    required String customerNumber,
    required String amount,
  }) async {
    return _post('/finpay/v1/emoney/inquiry', {
      'customerNumber': customerNumber,
      'amount': amount,
    });
  }

  Future<Map<String, dynamic>> topup({
    required String partnerReferenceNo,
    required String customerNumber,
    required String customerName,
    required String amount,
    required String feeAmount,
  }) async {
    return _post('/finpay/v1/emoney/topup', {
      'partnerReferenceNo': partnerReferenceNo,
      'customerNumber': customerNumber,
      'customerName': customerName,
      'amount': amount,
      'feeAmount': feeAmount,
    }, idempotencyKey: partnerReferenceNo);
  }

  Future<Map<String, dynamic>> status({
    required String partnerReferenceNo,
    String? originalReferenceNo,
  }) async {
    return _post('/finpay/v1/emoney/topup-status', {
      'partnerReferenceNo': partnerReferenceNo,
      if (originalReferenceNo != null) 'originalReferenceNo': originalReferenceNo,
    });
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body, {
    String? idempotencyKey,
  }) async {
    final headers = {..._headers};
    if (idempotencyKey != null) headers['Idempotency-Key'] = idempotencyKey;

    final response = await _client.post(
      Uri.parse('$baseUrl$path'),
      headers: headers,
      body: jsonEncode(body),
    );

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid API response (${response.statusCode})');
    }
    if (response.statusCode >= 400) {
      throw Exception(decoded['responseMessage'] ?? 'Request failed');
    }
    return decoded;
  }
}
