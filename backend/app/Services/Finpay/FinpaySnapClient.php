<?php

namespace App\Services\Finpay;

use App\Security\SnapSignature;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;
use RuntimeException;

class FinpaySnapClient
{
    public function __construct(private SnapSignature $signer) {}

    public function accessToken(): string
    {
        if (config('finpay.mock')) return 'mock-access-token';

        return Cache::remember('finpay.snap.access_token', 3000, function () {
            $timestamp = now()->toIso8601String();
            $endpoint = '/oauth/v1.0/access-token/b2b';
            $body = json_encode(['grantType' => config('finpay.grant_type')], JSON_UNESCAPED_SLASHES);
            $signature = $this->signer->accessTokenSignature(
                (string) config('finpay.client_key'), $timestamp
            );

            $response = Http::baseUrl(config('finpay.base_url'))
                ->timeout(config('finpay.timeout'))
                ->withHeaders([
                    'X-TIMESTAMP' => $timestamp,
                    'X-CLIENT-KEY' => config('finpay.client_key'),
                    'X-SIGNATURE' => $signature,
                    'Accept' => 'application/json',
                    'Content-Type' => 'application/json',
                ])->withBody($body, 'application/json')->post($endpoint);

            $response->throw();
            $token = $response->json('accessToken');

            if (!$token) throw new RuntimeException('Finpay access token missing in response.');
            return $token;
        });
    }

    public function post(string $endpoint, array $payload): array
    {
        if (config('finpay.mock')) return $this->mockResponse($endpoint, $payload);

        $token = $this->accessToken();
        $timestamp = now()->toIso8601String();
        $externalId = (string) Str::uuid();
        $body = json_encode($payload, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
        $signature = $this->signer->apiSignature('POST', $endpoint, $token, $body, $timestamp);

        $response = Http::baseUrl(config('finpay.base_url'))
            ->timeout(config('finpay.timeout'))
            ->withToken($token)
            ->withHeaders([
                'X-TIMESTAMP' => $timestamp,
                'X-PARTNER-ID' => config('finpay.partner_id'),
                'X-SIGNATURE' => $signature,
                'X-EXTERNAL-ID' => $externalId,
                'CHANNEL-ID' => config('finpay.channel_id'),
                'Accept' => 'application/json',
                'Content-Type' => 'application/json',
            ])->withBody($body, 'application/json')->post($endpoint);

        $response->throw();
        return $response->json() ?? [];
    }

    private function mockResponse(string $endpoint, array $payload): array
    {
        if (str_contains($endpoint, 'account-inquiry')) {
            return [
                'responseCode' => '2001500',
                'responseMessage' => 'Successful',
                'customerNumber' => $payload['customerNumber'] ?? '',
                'customerName' => 'DEMO FINPAY USER',
                'accountStatus' => 'ACTIVE',
                'amount' => $payload['amount'] ?? ['value' => '0.00', 'currency' => 'IDR'],
            ];
        }

        if (str_contains($endpoint, 'topup-status')) {
            return [
                'responseCode' => '2001600',
                'responseMessage' => 'Successful',
                'latestTransactionStatus' => '00',
                'transactionStatusDesc' => 'SUCCESS (MOCK)',
                'originalPartnerReferenceNo' => $payload['originalPartnerReferenceNo'] ?? '',
                'originalReferenceNo' => $payload['originalReferenceNo'] ?? 'MOCK-' . Str::upper(Str::random(10)),
            ];
        }

        return [
            'responseCode' => '2001600',
            'responseMessage' => 'Successful',
            'referenceNo' => 'MOCK-' . Str::upper(Str::random(12)),
            'partnerReferenceNo' => $payload['partnerReferenceNo'] ?? '',
            'transactionStatus' => 'SUCCESS',
        ];
    }
}
