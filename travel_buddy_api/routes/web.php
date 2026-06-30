<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\ExpenseController;

Route::get('/', function () {
    return view('welcome');
});

Route::get('/api/expenses', [ExpenseController::class, 'index']);
Route::post('/api/expenses', [ExpenseController::class, 'store']);
Route::get('/api/expenses/{id}', [ExpenseController::class, 'show']);
Route::put('/api/expenses/{id}', [ExpenseController::class, 'update']);
Route::delete('/api/expenses/{id}', [ExpenseController::class, 'destroy']);