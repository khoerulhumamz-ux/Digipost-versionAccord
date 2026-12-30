<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class FinpayTransaction extends Model
{
    protected $fillable = [
        'partner_reference_no', 'provider_reference_no', 'customer_number',
        'customer_name', 'amount', 'fee_amount', 'currency', 'status',
        'idempotency_key', 'request_payload', 'response_payload',
    ];

    protected $casts = [
        'amount' => 'decimal:2',
        'fee_amount' => 'decimal:2',
        'request_payload' => 'array',
        'response_payload' => 'array',
    ];
}
