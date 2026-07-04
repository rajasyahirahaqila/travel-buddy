<?php

namespace Database\Seeders;

use App\Models\User;
use App\Models\Trip;
use App\Models\Expense;
use Illuminate\Database\Seeder;

class TripSeeder extends Seeder
{
    public function run(): void
    {
        // 1) Create the trip members (from the Members mockup).
        //    firstOrCreate keeps this safe to re-run — no duplicates.
        $maya  = User::firstOrCreate(
            ['email' => 'maya.chen@email.com'],
            ['name' => 'Maya Chen',  'password' => 'password']
        );
        $liam  = User::firstOrCreate(
            ['email' => 'liam.park@email.com'],
            ['name' => 'Liam Park',  'password' => 'password']
        );
        $sofia = User::firstOrCreate(
            ['email' => 'sofia.r@email.com'],
            ['name' => 'Sofia Rossi', 'password' => 'password']
        );
        $noah  = User::firstOrCreate(
            ['email' => 'noah.kim@email.com'],
            ['name' => 'Noah Kim',   'password' => 'password']
        );

        // 2) Create the Bali trip, owned by Maya.
        $trip = Trip::firstOrCreate(
            ['trip_name' => 'Bali Getaway'],
            [
                'creator_id'  => $maya->id,
                'destination' => 'Bali, Indonesia',
                'start_date'  => '2026-06-14',
                'end_date'    => '2026-06-22',
                'budget'      => 4000,
                'description' => 'Villas in Seminyak. Surf + temples + island hopping.',
            ]
        );

        // 3) Seed the expenses from the Expenses mockup, each linked to
        //    the trip by trip_id and to a payer by paid_by (real FKs).
        $expenses = [
            ['Seminyak Villa (7 nights)', 1200, 'Lodging',    $maya->id],
            ['Round-trip Flights',         680, 'Transport',  $liam->id],
            ['Nusa Penida Dive Trip',      240, 'Activities', $sofia->id],
            ['Dinner — La Favela',         120, 'Food',       $noah->id],
            ['Scooter Rental (week)',      100, 'Transport',  $maya->id],
        ];

        foreach ($expenses as [$name, $amount, $category, $payerId]) {
            Expense::firstOrCreate(
                ['trip_id' => $trip->id, 'expense_name' => $name],
                [
                    'paid_by'    => $payerId,
                    'amount'     => $amount,
                    'category'   => $category,
                    'split_type' => 'Equal',
                ]
            );
        }

        // 4) Seed itinerary activities 
        //    all linked to the trip and created by Maya.
        $activities = [
            ['Arrival & Villa Check-in', '2026-06-14', '14:00', 'Seminyak Villa',        'Lodging'],
            ['Welcome Dinner',           '2026-06-14', '19:30', 'La Favela, Seminyak',   'Food'],
            ['Sunrise Hike',             '2026-06-15', '04:30', 'Mount Batur',           'Activities'],
            ['Scuba Diving',             '2026-06-16', '09:00', 'Nusa Penida',           'Activities'],
            ['Sunset Beach Club',        '2026-06-17', '16:00', 'Potato Head',           'Food'],
        ];

        foreach ($activities as [$name, $date, $time, $location, $category]) {
            \App\Models\Itinerary::firstOrCreate(
                ['trip_id' => $trip->id, 'activity' => $name],
                [
                    'created_by'    => $maya->id,
                    'activity_date' => $date,
                    'start_time'    => $time,
                    'location'      => $location,
                    'category'      => $category,
                ]
            );
        }

        // 5) Link the four users to the trip as members.
        $members = [$maya, $liam, $sofia, $noah];

        foreach ($members as $member) {
            \App\Models\TripMember::firstOrCreate(
                ['trip_id' => $trip->id, 'user_id' => $member->id],
                ['joined_at' => now()],
            );
        }

        // 6) Seed a pending invitation (Ava Patel, from the mockup).
        \App\Models\TripInvitation::firstOrCreate(
            ['trip_id' => $trip->id, 'invitee_email' => 'ava.patel@email.com'],
            [
                'invited_by' => $maya->id,
                'token'      => \Illuminate\Support\Str::random(40),
                'status'     => 'pending',
                'expires_at' => now()->addDays(7),
            ],
        );
    }
}
