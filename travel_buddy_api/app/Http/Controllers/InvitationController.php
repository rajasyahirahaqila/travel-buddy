<?php

namespace App\Http\Controllers;

use App\Models\Trip;
use App\Models\TripMember;
use App\Models\TripInvitation;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use App\Mail\InvitationMail;
use Illuminate\Support\Facades\Mail;

class InvitationController extends Controller
{
    // GET /api/invitations?trip_id=1 — pending invitations for a trip.
    public function index(Request $request)
    {
        $invites = TripInvitation::where('trip_id', $request->trip_id)
            ->where('status', 'pending')
            ->get();

        return response()->json($invites->map(function ($inv) {
            return [
                'id' => $inv->id,
                'invitee_email' => $inv->invitee_email,
                'status' => $inv->status,
                'expires_at' => $inv->expires_at,
            ];
        }));
    }

    // POST /api/invitations — create a new pending invitation.
    public function store(Request $request)
    {
        $invitation = TripInvitation::create([
            'trip_id' => $request->trip_id,
            'invited_by' => $request->invited_by,
            'invitee_email' => $request->invitee_email,
            'token' => Str::random(40),
            'status' => 'pending',
            'expires_at' => now()->addDays(7),
        ]);

        // Send the invitation email.
        $trip = Trip::find($request->trip_id);
        Mail::to($invitation->invitee_email)
            ->send(new InvitationMail($invitation, $trip->trip_name));
        return response()->json($invitation, 201);
    }

    // POST /api/invitations/accept — accept by token.
    public function accept(Request $request)
    {
        $invitation = TripInvitation::where('token', $request->token)
            ->where('status', 'pending')
            ->first();

        if (!$invitation) {
            return response()->json(['message' => 'Invalid or expired invitation'], 404);
        }

        // The invitee must already have a user account (matched by email).
        $user = User::where('email', $invitation->invitee_email)->first();

        if (!$user) {
            return response()->json([
                'message' => 'Please register with this email first, then accept.'
            ], 422);
        }

        // Add them to the trip (unique constraint prevents duplicates).
        TripMember::firstOrCreate(
            ['trip_id' => $invitation->trip_id, 'user_id' => $user->id],
            ['joined_at' => now()],
        );

        $invitation->update(['status' => 'accepted']);

        return response(
            '<h2>Invitation accepted!</h2><p>You have joined the trip. You can close this page.</p>'
        )->header('Content-Type', 'text/html');
    }
}
