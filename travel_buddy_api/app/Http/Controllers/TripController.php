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
                'cover' => $trip->cover,
            ];
        }));
    }

    // GET /api/trips/{id} — one trip, same summary shape
    public function show($id)
    {
        $trip = Trip::with('expenses', 'members')->findOrFail($id);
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
            'cover' => $trip->cover,
        ]);
    }

    // POST /api/trips — create a new trip.
    public function store(Request $request)
    {
        $trip = Trip::create([
            'creator_id' => $request->creator_id,
            'trip_name' => $request->trip_name,
            'destination' => $request->destination,
            'start_date' => $request->start_date,
            'end_date' => $request->end_date,
            'budget' => $request->budget ?? 0,
            'description' => $request->description,
            'cover' => $request->cover ?? 'sunset',
        ]);

        return response()->json($trip, 201);
    }
}