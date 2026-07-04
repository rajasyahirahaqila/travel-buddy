<?php

namespace App\Http\Controllers;

use App\Models\Itinerary;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Http\Request;

class ItineraryController extends Controller
{
    // GET /api/itineraries?trip_id=1 — activities for one trip,
    // ordered by date then start time (ready for day-grouping in Flutter).
    public function index(Request $request)
    {
        $query = Itinerary::query();

        // Optionally filter to a single trip.
        if ($request->has('trip_id')) {
            $query->where('trip_id', $request->trip_id);
        }

        $items = $query
            ->orderBy('activity_date')
            ->orderBy('start_time')
            ->get();

        return response()->json($items->map(function ($item) {
            return [
                'id' => $item->id,
                'trip_id' => $item->trip_id,
                'activity' => $item->activity,
                'activity_date' => $item->activity_date,
                'start_time' => $item->start_time,
                'end_time' => $item->end_time,
                'location' => $item->location,
                'category' => $item->category,
                'notes' => $item->notes,
            ];
        }));
    }

    // POST /api/itineraries — create a new activity.
    public function store(Request $request)
    {
        $item = Itinerary::create([
            'trip_id' => $request->trip_id,
            'created_by' => $request->created_by,
            'activity' => $request->activity,
            'activity_date' => $request->activity_date,
            'start_time' => $request->start_time,
            'end_time' => $request->end_time,
            'location' => $request->location,
            'category' => $request->category ?? 'Activities',
            'notes' => $request->notes,
        ]);

        return response()->json($item, 201);
    }

    // GET /api/itineraries/{id} — one activity.
    public function show($id)
    {
        return response()->json(Itinerary::findOrFail($id));
    }

    // PUT /api/itineraries/{id} — edit an existing activity.
    public function update(Request $request, $id)
    {
        $item = Itinerary::findOrFail($id);

        $item->update([
            'activity' => $request->activity,
            'activity_date' => $request->activity_date,
            'start_time' => $request->start_time,
            'end_time' => $request->end_time,
            'location' => $request->location,
            'category' => $request->category ?? 'Activities',
            'notes' => $request->notes,
        ]);

        return response()->json($item);
    }

    // DELETE /api/itineraries/{id} — remove an activity.
    public function destroy($id)
    {
        Itinerary::findOrFail($id)->delete();

        return response()->json([
            'message' => 'Activity deleted successfully'
        ]);
    }
}