<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\ExpenseController;
use App\Http\Controllers\TripController;
use App\Http\Controllers\ItineraryController;
use App\Http\Controllers\MemberController;
use App\Http\Controllers\InvitationController;
use App\Http\Controllers\AuthController;

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);
Route::post('/logout', [AuthController::class, 'logout']);
Route::get('/me', [AuthController::class, 'me']);
Route::put('/me', [AuthController::class, 'updateMe']);

Route::get('/expenses', [ExpenseController::class, 'index']);
Route::post('/expenses', [ExpenseController::class, 'store']);
Route::get('/expenses/{id}', [ExpenseController::class, 'show']);
Route::put('/expenses/{id}', [ExpenseController::class, 'update']);
Route::delete('/expenses/{id}', [ExpenseController::class, 'destroy']);

Route::get('/trips', [TripController::class, 'index']);
Route::get('/trips/{id}', [TripController::class, 'show']);
Route::post('/trips', [TripController::class, 'store']);

Route::get('/itineraries', [ItineraryController::class, 'index']);
Route::post('/itineraries', [ItineraryController::class, 'store']);
Route::get('/itineraries/{id}', [ItineraryController::class, 'show']);
Route::put('/itineraries/{id}', [ItineraryController::class, 'update']);
Route::delete('/itineraries/{id}', [ItineraryController::class, 'destroy']);

Route::get('/members', [MemberController::class, 'index']);
Route::delete('/members/{id}', [MemberController::class, 'destroy']);

Route::get('/invitations', [InvitationController::class, 'index']);
Route::post('/invitations', [InvitationController::class, 'store']);
Route::post('/invitations/accept', [InvitationController::class, 'accept']);
Route::get('/invitations/accept', [InvitationController::class, 'accept']);
