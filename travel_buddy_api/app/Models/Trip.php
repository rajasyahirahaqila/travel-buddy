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
        'description',
        'cover',
    ];

    public function expenses()
    {
        return $this->hasMany(Expense::class);
    }

    public function creator()
    {
        return $this->belongsTo(User::class, 'creator_id');
    }

    public function members()
    {
        return $this->belongsToMany(
            User::class,
            'trip_members',
            'trip_id',
            'user_id'
        );
    }
}