<?php

namespace App\Http\Controllers;

use App\Models\Trip;
use Illuminate\Http\Request;

class TripController extends Controller
{
    // GET /api/trips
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

    // GET /api/trips/{id}
    public function show($id)
    {
        $trip = Trip::with([
            'expenses',
            'members',
        ])->findOrFail($id);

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
            'member_count' => $trip->members->count(),
            'description' => $trip->description,
            'cover' => $trip->cover,

            'members' => $trip->members->map(function ($member) {
                return [
                    'id' => $member->id,
                    'name' => $member->name,
                    'email' => $member->email,
                ];
            })->values(),
        ]);
    }

    // POST /api/trips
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