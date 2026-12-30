<?php

return [
    'mock' => env('FINPAY_MOCK', true),
    'base_url' => env('FINPAY_BASE_URL', 'https://snapstag.finnet.co.id'),
    'client_key' => env('FINPAY_CLIENT_KEY'),
    'partner_id' => env('FINPAY_PARTNER_ID'),
    'channel_id' => env('FINPAY_CHANNEL_ID'),
    'private_key_path' => env('FINPAY_PRIVATE_KEY_PATH', 'storage/app/finpay/private.pem'),
    'private_key_passphrase' => env('FINPAY_PRIVATE_KEY_PASSPHRASE'),
    'client_secret' => env('FINPAY_CLIENT_SECRET'),
    'grant_type' => env('FINPAY_GRANT_TYPE', 'client_credentials'),
    'service_code' => env('FINPAY_SERVICE_CODE', '51'),
    'timeout' => (int) env('FINPAY_TIMEOUT', 25),
    'demo_key' => env('DIGIPOST_DEMO_KEY'),
];
