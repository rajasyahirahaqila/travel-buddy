<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Trip extends Model
{
    protected $fillable = [
        'creator_id',
        'trip_name',
        'destination',
        'start_date',
        'end_date',
        'budget',
        'description'
    ];
}