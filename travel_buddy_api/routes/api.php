<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\ExpenseController;
use App\Http\Controllers\TripController;
use App\Http\Controllers\ItineraryController;

Route::get('/expenses', [ExpenseController::class, 'index']);
Route::post('/expenses', [ExpenseController::class, 'store']);
Route::get('/expenses/{id}', [ExpenseController::class, 'show']);
Route::put('/expenses/{id}', [ExpenseController::class, 'update']);
Route::delete('/expenses/{id}', [ExpenseController::class, 'destroy']);


Route::get('/trips', [TripController::class, 'index']);
Route::get('/trips/{id}', [TripController::class, 'show']);

Route::get('/itineraries', [ItineraryController::class, 'index']);
Route::post('/itineraries', [ItineraryController::class, 'store']);
Route::get('/itineraries/{id}', [ItineraryController::class, 'show']);
Route::put('/itineraries/{id}', [ItineraryController::class, 'update']);
Route::delete('/itineraries/{id}', [ItineraryController::class, 'destroy']);