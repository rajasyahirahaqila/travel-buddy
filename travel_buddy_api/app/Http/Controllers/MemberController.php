<?php

namespace App\Http\Controllers;

use App\Models\Trip;
use App\Models\TripMember;
use Illuminate\Http\Request;

class MemberController extends Controller
{
    // GET /api/members?trip_id=1 — confirmed members of a trip,
    // each tagged as owner (creator) or joined.
    public function index(Request $request)
    {
        $trip = Trip::findOrFail($request->trip_id);

        $members = TripMember::with('user')
            ->where('trip_id', $trip->id)
            ->get();

        return response()->json($members->map(function ($m) use ($trip) {
            return [
                'id' => $m->id,
                'user_id' => $m->user_id,
                'name' => $m->user->name,
                'email' => $m->user->email,
                // Owner = the trip creator. Display-only (flat permissions).
                'role' => $m->user_id === $trip->creator_id ? 'Owner' : 'Joined',
                'joined_at' => $m->joined_at,
            ];
        }));
    }
}