<?php

namespace App\Security;

use RuntimeException;

class SnapSignature
{
    /**
     * Common SNAP asymmetric signature pattern: RSA-SHA256 over
     * clientKey + "|" + timestamp, Base64 encoded.
     * Confirm exact canonicalization with Finpay's partner technical pack.
     */
    public function accessTokenSignature(string $clientKey, string $timestamp): string
    {
        return $this->sign($clientKey . '|' . $timestamp);
    }

    /**
     * Common SNAP transaction signature:
     * HTTP_METHOD:ENDPOINT:ACCESS_TOKEN:LOWERCASE_HEX(SHA256(minified JSON)):TIMESTAMP
     * RSA-SHA256 then Base64.
     * Confirm this exact string against your issued Finpay specification.
     */
    public function apiSignature(
        string $method,
        string $endpoint,
        string $accessToken,
        string $rawBody,
        string $timestamp
    ): string {
        $bodyHash = strtolower(hash('sha256', $rawBody));
        $stringToSign = strtoupper($method) . ':' . $endpoint . ':' .
            $accessToken . ':' . $bodyHash . ':' . $timestamp;

        return $this->sign($stringToSign);
    }

    private function sign(string $payload): string
    {
        $path = config('finpay.private_key_path');
        $fullPath = str_starts_with($path, '/') ? $path : storage_path('app/' . ltrim($path, '/'));

        if (!is_file($fullPath)) {
            throw new RuntimeException('Finpay private key file not found.');
        }

        $key = openssl_pkey_get_private(
            file_get_contents($fullPath),
            config('finpay.private_key_passphrase') ?: ''
        );

        if (!$key) {
            throw new RuntimeException('Unable to load Finpay private key.');
        }

        $signature = '';
        $ok = openssl_sign($payload, $signature, $key, OPENSSL_ALGO_SHA256);
        openssl_free_key($key);

        if (!$ok) {
            throw new RuntimeException('Unable to sign SNAP request.');
        }

        return base64_encode($signature);
    }
}
