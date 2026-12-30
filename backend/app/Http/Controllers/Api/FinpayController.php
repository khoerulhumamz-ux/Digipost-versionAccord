<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\FinpayTransaction;
use App\Services\Finpay\FinpaySnapClient;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Throwable;

class FinpayController extends Controller
{
    public function __construct(private FinpaySnapClient $finpay) {}

    public function inquiry(Request $request)
    {
        $data = $request->validate([
            'customerNumber' => ['required', 'string', 'max:40'],
            'amount' => ['required', 'numeric', 'min:1', 'max:100000000'],
        ]);

        $payload = [
            'partnerReferenceNo' => 'DGP-' . now()->format('YmdHis') . Str::upper(Str::random(5)),
            'customerNumber' => $data['customerNumber'],
            'amount' => ['value' => number_format((float) $data['amount'], 2, '.', ''), 'currency' => 'IDR'],
            'transactionDate' => now()->toIso8601String(),
        ];

        try {
            $provider = $this->finpay->post('/v1.0/emoney/account-inquiry', $payload);
            return response()->json([
                'responseCode' => $provider['responseCode'] ?? '2001500',
                'responseMessage' => $provider['responseMessage'] ?? 'Inquiry processed',
                'data' => $provider,
                'partnerReferenceNo' => $payload['partnerReferenceNo'],
                'demoMode' => (bool) config('finpay.mock'),
            ]);
        } catch (Throwable $e) {
            report($e);
            return response()->json(['responseCode' => '5020000', 'responseMessage' => 'Finpay inquiry failed'], 502);
        }
    }

    public function topup(Request $request)
    {
        $data = $request->validate([
            'partnerReferenceNo' => ['required', 'string', 'max:64'],
            'customerNumber' => ['required', 'string', 'max:40'],
            'customerName' => ['required', 'string', 'max:120'],
            'amount' => ['required', 'numeric', 'min:1', 'max:100000000'],
            'feeAmount' => ['required', 'numeric', 'min:0', 'max:10000000'],
        ]);

        $idempotency = $request->header('Idempotency-Key') ?: $data['partnerReferenceNo'];
        $existing = FinpayTransaction::where('idempotency_key', $idempotency)->first();
        if ($existing) return response()->json(['data' => $existing, 'idempotentReplay' => true]);

        $payload = [
            'partnerReferenceNo' => $data['partnerReferenceNo'],
            'customerNumber' => $data['customerNumber'],
            'customerName' => $data['customerName'],
            'amount' => ['value' => number_format((float) $data['amount'], 2, '.', ''), 'currency' => 'IDR'],
            'feeAmount' => ['value' => number_format((float) $data['feeAmount'], 2, '.', ''), 'currency' => 'IDR'],
            'transactionDate' => now()->toIso8601String(),
        ];

        $trx = DB::transaction(function () use ($data, $idempotency, $payload) {
            return FinpayTransaction::create([
                'partner_reference_no' => $data['partnerReferenceNo'],
                'customer_number' => $data['customerNumber'],
                'customer_name' => $data['customerName'],
                'amount' => $data['amount'],
                'fee_amount' => $data['feeAmount'],
                'status' => 'PENDING',
                'idempotency_key' => $idempotency,
                'request_payload' => $payload,
            ]);
        });

        try {
            $provider = $this->finpay->post('/v1.0/emoney/topup', $payload);
            $status = strtoupper($provider['transactionStatus'] ?? 'PENDING');
            $trx->update([
                'provider_reference_no' => $provider['referenceNo'] ?? null,
                'status' => in_array($status, ['SUCCESS', 'FAILED', 'PENDING']) ? $status : 'PENDING',
                'response_payload' => $provider,
            ]);

            return response()->json([
                'responseCode' => $provider['responseCode'] ?? '2001600',
                'responseMessage' => $provider['responseMessage'] ?? 'Top up submitted',
                'data' => $trx->fresh(),
                'provider' => $provider,
                'demoMode' => (bool) config('finpay.mock'),
            ], 202);
        } catch (Throwable $e) {
            report($e);
            $trx->update(['status' => 'UNKNOWN']);
            return response()->json([
                'responseCode' => '5020000',
                'responseMessage' => 'Provider result unknown; check status before retrying',
                'partnerReferenceNo' => $trx->partner_reference_no,
            ], 502);
        }
    }

    public function status(Request $request)
    {
        $data = $request->validate([
            'partnerReferenceNo' => ['required', 'string'],
            'originalReferenceNo' => ['nullable', 'string'],
            'serviceCode' => ['nullable', 'string'],
        ]);

        $payload = [
            'originalPartnerReferenceNo' => $data['partnerReferenceNo'],
            'originalReferenceNo' => $data['originalReferenceNo'] ?? '',
            'serviceCode' => $data['serviceCode'] ?? config('finpay.service_code'),
        ];

        try {
            $provider = $this->finpay->post('/v1.0/emoney/topup-status', $payload);
            $trx = FinpayTransaction::where('partner_reference_no', $data['partnerReferenceNo'])->first();
            if ($trx) {
                $providerStatus = strtoupper($provider['transactionStatus'] ?? '');
                if (in_array($providerStatus, ['SUCCESS', 'FAILED', 'PENDING'])) {
                    $trx->update(['status' => $providerStatus, 'response_payload' => $provider]);
                }
            }
            return response()->json(['data' => $provider, 'transaction' => $trx?->fresh()]);
        } catch (Throwable $e) {
            report($e);
            return response()->json(['responseCode' => '5020000', 'responseMessage' => 'Status inquiry failed'], 502);
        }
    }

    public function show(string $partnerReferenceNo)
    {
        $trx = FinpayTransaction::where('partner_reference_no', $partnerReferenceNo)->firstOrFail();
        return response()->json(['data' => $trx]);
    }

    public function callback(Request $request)
    {
        // TODO: verify Finpay callback signature, timestamp/replay window and transaction ownership.
        // Do not expose this endpoint publicly until callback authentication is implemented.
        return response()->json([
            'responseCode' => '4010000',
            'responseMessage' => 'Callback verification is not configured',
        ], 401);
    }
}
