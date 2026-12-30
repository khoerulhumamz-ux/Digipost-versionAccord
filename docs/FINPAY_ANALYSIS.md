# Analisis integrasi DigiPOST x Finpay Money SNAP

## 1. Fungsi integrasi
Finpay Money Linkage SNAP menjadi provider di belakang backend DigiPOST. Aplikasi Flutter hanya
memanggil API internal DigiPOST; tidak memanggil host Finpay secara langsung.

## 2. Alur transaksi
1. User memasukkan nomor customer dan nominal.
2. Flutter -> `POST /finpay/v1/emoney/inquiry`.
3. Laravel meminta access token B2B jika belum tersedia, kemudian memanggil account-inquiry.
4. Backend mengembalikan hasil inquiry dan `partnerReferenceNo`.
5. User konfirmasi; Flutter -> topup dengan reference dan `Idempotency-Key`.
6. Laravel menyimpan transaksi PENDING sebelum call provider.
7. Backend memanggil topup, menyimpan reference provider dan status.
8. Flutter menampilkan hasil dan dapat polling status.
9. Callback/reconciliation memperbarui status akhir setelah signature diverifikasi.

## 3. Endpoint yang dicakup dokumentasi publik
Dokumentasi SNAP yang diberikan memuat:
- `POST /oauth/v1.0/access-token/b2b` dengan `X-TIMESTAMP`, `X-CLIENT-KEY`, `X-SIGNATURE`, body `grantType`.
- `POST /v1.0/emoney/account-inquiry` dengan partnerReferenceNo, customerNumber, amount, transactionDate.
- `POST /v1.0/emoney/topup` dengan customerNumber, customerName, amount, feeAmount, transactionDate.
- `POST /v1.0/emoney/topup-status` dengan originalPartnerReferenceNo, originalReferenceNo, serviceCode.
Semua request transaksi memerlukan Bearer token dan header SNAP seperti X-TIMESTAMP,
X-PARTNER-ID, X-SIGNATURE, X-EXTERNAL-ID, serta Content-Type/Accept.

## 4. Pemisahan tanggung jawab
- Flutter: form, konfirmasi, loading/error, riwayat dan status.
- Laravel: autentikasi DigiPOST, validasi, transaksi, idempotency, token cache, signing,
  provider adapter, audit, callback verification.
- Finpay: account inquiry, topup, status, settlement sesuai kontrak.

## 5. Status dan ketahanan transaksi
Status minimal lokal:
- PENDING: transaksi dibuat / menunggu provider.
- SUCCESS: provider menyatakan berhasil.
- FAILED: provider menyatakan gagal.
- UNKNOWN: timeout/network error sehingga hasil belum diketahui.

Jangan otomatis mengulang topup pada timeout. Lakukan status inquiry terlebih dahulu memakai
partner reference yang sama. Gunakan idempotency key unik dan database unique constraint.

## 6. Risiko / hal yang wajib dikonfirmasi
Dokumen publik menampilkan schema endpoint, tetapi belum cukup untuk memastikan detail partner:
- canonical string untuk signature dan jenis sertifikat/private key.
- respons token dan TTL sesungguhnya.
- response code final serta field reference status.
- callback payload, signature, IP range, retry policy.
- service code, channel ID, merchant/partner IDs dan aturan fee.
Karena itu signer dibuat terisolasi dan demo default memakai mock mode.

## 7. Security controls untuk DigiPOST
- Simpan private key, client key, partner ID, secret di GCP Secret Manager/KMS.
- Gunakan service account IAM untuk mengambil secret.
- Flutter tidak boleh menyimpan provider secret atau bearer token Finpay.
- Ganti demo header key dengan Sanctum/JWT yang sudah dipakai DigiPOST.
- Terapkan TLS, rate limit, timestamp/replay protection, unique external ID, idempotency.
- Verifikasi callback sebelum menerima update status.
- Redact PII dan credential di log; audit perubahan status.
- Rekonsiliasi transaksi dan settlement secara berkala.
- Uji duplicate request, timeout setelah request terkirim, callback duplikat, status unknown,
  invalid signature, token expiry, dan provider 5xx.

## 8. Batas demo
Package ini bukan sertifikasi Finpay dan tidak menjamin dapat langsung digunakan ke sandbox
tanpa parameter onboarding. Mock mode sengaja aktif agar alur FE bisa diuji aman terlebih dahulu.
