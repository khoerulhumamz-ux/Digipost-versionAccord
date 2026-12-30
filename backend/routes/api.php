<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\FinpayController;
use App\Http\Middleware\DemoApiKey;

Route::prefix('finpay/v1')->middleware([DemoApiKey::class])->group(function () {
    Route::post('/emoney/inquiry', [FinpayController::class, 'inquiry']);
    Route::post('/emoney/topup', [FinpayController::class, 'topup']);
    Route::post('/emoney/topup-status', [FinpayController::class, 'status']);
    Route::get('/transactions/{partnerReferenceNo}', [FinpayController::class, 'show']);
});
Route::post('/finpay/v1/callback', [FinpayController::class, 'callback']); // secure before real use
