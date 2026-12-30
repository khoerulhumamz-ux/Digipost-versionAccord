<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class DemoApiKey
{
    public function handle(Request $request, Closure $next): Response
    {
        $expected = (string) config('finpay.demo_key');
        $provided = (string) $request->header('X-DIGIPOST-DEMO-KEY');

        if (!$expected || !hash_equals($expected, $provided)) {
            return response()->json([
                'responseCode' => '4010000',
                'responseMessage' => 'Unauthorized demo client',
            ], 401);
        }

        return $next($request);
    }
}
