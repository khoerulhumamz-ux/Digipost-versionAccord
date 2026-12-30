<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('finpay_transactions', function (Blueprint $table) {
            $table->id();
            $table->string('partner_reference_no', 64)->unique();
            $table->string('provider_reference_no', 100)->nullable()->index();
            $table->string('customer_number', 40)->index();
            $table->string('customer_name')->nullable();
            $table->decimal('amount', 18, 2);
            $table->decimal('fee_amount', 18, 2)->default(0);
            $table->char('currency', 3)->default('IDR');
            $table->string('status', 24)->default('PENDING')->index();
            $table->string('idempotency_key', 100)->nullable()->unique();
            $table->json('request_payload')->nullable();
            $table->json('response_payload')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('finpay_transactions');
    }
};
