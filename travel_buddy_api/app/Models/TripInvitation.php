<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class TripInvitation extends Model
{
    protected $fillable = [
        'trip_id',
        'invited_by',
        'invitee_email',
        'token',
        'status',
        'expires_at',
    ];

    public function trip()
    {
        return $this->belongsTo(Trip::class);
    }

    public function inviter()
    {
        return $this->belongsTo(User::class, 'invited_by');
    }
}