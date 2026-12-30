# DigiPOST Finpay SNAP Demo (Laravel 12 + Flutter)

Starter integration package for a **sandbox/demo** implementation of Finpay Money SNAP.
This is an integration overlay, not a complete Laravel installation. Create a Laravel 12
project and copy `backend/` into it; copy `flutter/lib/` into your Flutter app.

## Scope included
- B2B access-token request using `X-TIMESTAMP`, `X-CLIENT-KEY`, `X-SIGNATURE`.
- SNAP request signing helper (RSA-SHA256 signature for SNAP API requests).
- Finpay Money account inquiry, top-up, and top-up-status client methods.
- Laravel API façade for Flutter; credentials stay on the server.
- Mock mode for end-to-end UI testing without Finpay credentials.
- Transaction persistence, idempotency key, status endpoint, webhook placeholder.
- Flutter service + minimal demo screen.

## Important protocol note
Finpay's public SNAP page describes the endpoint paths and required headers/body fields,
but the partner onboarding pack may specify certificate format, signature canonicalization,
token response details, callback rules, and environment-specific values. Confirm those
details with Finpay before enabling real sandbox traffic. The signer below implements a
common SNAP RSA-SHA256 pattern and is isolated so it can be adjusted without changing
controllers or Flutter.

## Architecture
Flutter -> DigiPOST Laravel API -> Finpay SNAP
- Flutter never receives Finpay private keys, client secret, access token, or partner credentials.
- Laravel creates a transaction reference and signs server-to-server requests.
- `FINPAY_MOCK=true` uses deterministic simulated responses and does not call Finpay.

## Requirements
- PHP 8.2+, Laravel 12, OpenSSL enabled
- MySQL/PostgreSQL
- Flutter 3.x, Dart 3.x
- For production: TLS, secret manager/KMS, queue, rate limits, audit logs, callback IP/signature validation.

## Run locally on Windows
The `backend/` directory is a complete Laravel 12 project and `flutter/` is a runnable Flutter
application. The demo uses the `db_digipost` MySQL database and mock Finpay responses by default.

1. Install PHP 8.2+ with `pdo_mysql`, Composer, Flutter 3.x, and MySQL.
2. In `backend/.env`, set `DB_CONNECTION=mysql`, `DB_HOST=127.0.0.1`, `DB_PORT=3306`,
   `DB_DATABASE=db_digipost`, `DB_USERNAME`, `DB_PASSWORD`, and a local
   `DIGIPOST_DEMO_KEY`. Keep `FINPAY_MOCK=true` for the demo.
3. Start the API in one terminal:
   ```powershell
   cd backend
   composer install
   php artisan key:generate
   php artisan migrate
   php artisan serve --host=0.0.0.0 --port=8000
   ```
4. Start Flutter Web in another terminal:
   ```powershell
   cd flutter
   flutter pub get
   flutter run -d chrome --dart-define=DIGIPOST_DEMO_KEY=change-this-demo-key
   ```
   Set `API_BASE_URL` with `--dart-define` if Laravel is not at `http://127.0.0.1:8000/api`.
   For an Android emulator, use `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api`.
   Never use the sample demo key outside local testing; do not commit `.env`.

5. Mock API test:
   ```bash
   curl -X POST http://127.0.0.1:8000/api/finpay/v1/emoney/inquiry \
     -H "Content-Type: application/json" \
     -H "X-DIGIPOST-DEMO-KEY: change-this-demo-key" \
     -d '{"customerNumber":"081234567890","amount":"10000.00"}'
   ```
   Use returned `partnerReferenceNo` for top-up and status requests.

## Flutter
- Add `http: ^1.2.2` to `pubspec.yaml`.
- Copy `flutter/lib/finpay/` into your app.
- Set `baseUrl` to your reachable Laravel URL. Android emulator uses `http://10.0.2.2:8000/api`.
  A physical phone needs your PC LAN IP, e.g. `http://192.168.x.x:8000/api`.
- Run with:
  ```bash
  flutter pub get
  flutter run
  ```

## API contract (DigiPOST façade)
All routes below require `X-DIGIPOST-DEMO-KEY` in demo mode. Replace this demo guard
with your existing Sanctum/JWT authentication before integrating into the real DigiPOST app.

| Method | Path | Purpose |
|---|---|---|
| POST | `/api/finpay/v1/emoney/inquiry` | Validate customer and amount; call Finpay account inquiry |
| POST | `/api/finpay/v1/emoney/topup` | Submit top-up; idempotent by `Idempotency-Key` |
| POST | `/api/finpay/v1/emoney/topup-status` | Query top-up status |
| GET | `/api/finpay/v1/transactions/{partnerReferenceNo}` | Read local transaction status |
| POST | `/api/finpay/v1/callback` | Callback placeholder; secure before use |

### Request examples
Inquiry:
```json
{"customerNumber":"081234567890","amount":"10000.00"}
```
Top up:
```json
{"partnerReferenceNo":"DGP-...","customerNumber":"081234567890","customerName":"Demo User","amount":"10000.00","feeAmount":"2500.00"}
```
Status:
```json
{"partnerReferenceNo":"DGP-...","originalReferenceNo":"FINPAY-...","serviceCode":"51"}
```

## Security / production checklist
- Replace demo key with DigiPOST's Sanctum/JWT or API Gateway identity.
- Store Finpay client key, private key, and credentials in GCP Secret Manager/KMS; use Cloud Run service account IAM.
- Never put Finpay credentials or signatures in Flutter.
- Validate timestamp skew and signature; enforce unique `X-EXTERNAL-ID` and idempotency.
- Persist raw provider response only after redaction; never log access tokens, private keys, OTPs, or full account credentials.
- Verify callback signature, timestamp, replay window, and transaction ownership before updating status.
- Use queue/outbox for callbacks and reconciliation; implement reversal/refund only per Finpay's approved specification.
- Add TLS, IP allowlisting where required, rate limits, alerting, audit trail, and reconciliation.
- Do not point this demo at production. No real-money operation is enabled by default.

## Known integration items to confirm with Finpay
1. Exact signature string/canonicalization and private-key/certificate requirements.
2. Token response fields, expiry, and whether `grantType` is `client_credentials`.
3. Whether Money top-up uses synchronous response, callback, or both.
4. Required `serviceCode`, channel code, merchant identifiers, and amount/fee rules.
5. Sandbox credentials, callback registration, IP allowlist, and test customer numbers.

## Documentation
Finpay SNAP: https://docs.finpay.id/finpay-money/linkage/snap
SNAP development base URL shown in docs: `https://snapstag.finnet.co.id`
