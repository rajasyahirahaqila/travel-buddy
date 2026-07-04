<?php

namespace App\Mail;

use App\Models\TripInvitation;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Queue\SerializesModels;

class InvitationMail extends Mailable
{
    use Queueable, SerializesModels;

    public TripInvitation $invitation;
    public string $tripName;

    public function __construct(TripInvitation $invitation, string $tripName)
    {
        $this->invitation = $invitation;
        $this->tripName = $tripName;
    }

    public function build()
    {
        // The link the invitee clicks to accept. For a real deployed app
        // this points at your frontend; for now it carries the token.
        $acceptUrl = 'http://localhost:8000/api/invitations/accept?token='
            . $this->invitation->token;

        return $this->subject("You're invited to {$this->tripName}!")
            ->html(
                "<h2>You've been invited to join {$this->tripName} on Travel Buddy!</h2>"
                . "<p>Tap the link below to accept your invitation:</p>"
                . "<p><a href=\"{$acceptUrl}\">Accept Invitation</a></p>"
                . "<p>This invitation expires in 7 days.</p>"
            );
    }
}