<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('trip_invitations', function (Blueprint $table) {
            $table->id();

            $table->foreignId('trip_id')
                ->constrained('trips')
                ->cascadeOnDelete();

            // Which member sent the invite.
            $table->foreignId('invited_by')
                ->constrained('users')
                ->cascadeOnDelete();

            // The email of the person being invited.
            $table->string('invitee_email');

            // Secret random string used in the invite link.
            $table->string('token')->unique();

            // Invitation lifecycle state.
            $table->enum('status', ['pending', 'accepted', 'declined', 'expired'])
                ->default('pending');

            $table->timestamp('expires_at')->nullable();

            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('trip_invitations');
    }
};