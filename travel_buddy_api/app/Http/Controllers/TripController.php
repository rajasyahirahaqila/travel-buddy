<?php

namespace App\Http\Controllers;

use App\Models\Trip;
use Illuminate\Http\Request;

class TripController extends Controller
{
    // GET /api/trips — list every trip with its budget summary
    public function index()
    {
        $trips = Trip::with('expenses')->latest()->get();

        return response()->json($trips->map(function ($trip) {
            $totalSpent = $trip->expenses->sum('amount');

            return [
                'id' => $trip->id,
                'trip_name' => $trip->trip_name,
                'destination' => $trip->destination,
                'start_date' => $trip->start_date,
                'end_date' => $trip->end_date,
                'budget' => $trip->budget,
                'total_spent' => $totalSpent,
                'remaining' => $trip->budget - $totalSpent,
                'expense_count' => $trip->expenses->count(),
                'description' => $trip->description,
            ];
        }));
    }

    // GET /api/trips/{id} — one trip, same summary shape
    public function show($id)
    {
        $trip = Trip::with('expenses')->findOrFail($id);
        $totalSpent = $trip->expenses->sum('amount');

        return response()->json([
            'id' => $trip->id,
            'trip_name' => $trip->trip_name,
            'destination' => $trip->destination,
            'start_date' => $trip->start_date,
            'end_date' => $trip->end_date,
            'budget' => $trip->budget,
            'total_spent' => $totalSpent,
            'remaining' => $trip->budget - $totalSpent,
            'expense_count' => $trip->expenses->count(),
            'description' => $trip->description,
        ]);
    }
}