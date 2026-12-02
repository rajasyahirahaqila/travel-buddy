// POST /api/trips/:tripId/invitations      (tripInvitationsRouter)
// POST /api/invitations/:token/accept      (invitationActionsRouter)
// POST /api/invitations/:token/decline     (addition to the spec)
import crypto from 'node:crypto';
import { Router } from 'express';
import { ApiError, badRequest, conflict, forbidden, notFound } from '../errors.js';
import { toDate } from '../util.js';

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const INVITE_DAYS = 7;

// 24 random bytes -> 32 URL-safe characters.
export function newInviteToken() {
  return crypto.randomBytes(24).toString('base64url');
}

export function tripInvitationsRouter({ db, auth, serverTimestamp, now = () => new Date() }) {
  const router = Router({ mergeParams: true });

  router.post('/', async (req, res) => {
    const email = typeof req.body?.email === 'string' ? req.body.email.trim().toLowerCase() : '';
    if (!EMAIL_RE.test(email)) throw badRequest('VALIDATION_ERROR', 'Please enter a valid email address.');

    let invitee;
    try {
      invitee = await auth.getUserByEmail(email);
    } catch (err) {
      if (err?.code === 'auth/user-not-found') {
        throw notFound('USER_NOT_FOUND', 'No Travel Buddy account uses that email.');
      }
      throw err;
    }

    const trip = req.trip;
    if (trip.memberIds.includes(invitee.uid)) {
      throw conflict('ALREADY_MEMBER', 'That person is already a member of this trip.');
    }

    const invitations = db.collection('invitations');
    const pending = await invitations
      .where('tripId', '==', trip.id)
      .where('inviteEmail', '==', email)
      .where('status', '==', 'pending')
      .get();
    const nowDate = now();
    let hasActive = false;
    for (const doc of pending.docs) {
      const expiresAt = toDate(doc.data().expiresAt);
      if (expiresAt && expiresAt <= nowDate) {
        await doc.ref.update({ status: 'expired' });
      } else {
        hasActive = true;
      }
    }
    if (hasActive) throw conflict('INVITE_PENDING', 'That person already has a pending invitation.');

    const inviterSnap = await db
      .collection('trips').doc(trip.id).collection('members').doc(req.user.uid).get();
    const inviterName = (inviterSnap.exists && inviterSnap.data().name) || req.user.name || 'A friend';

    const token = newInviteToken();
    const inviteRef = invitations.doc();
    const alertRef = db.collection('users').doc(invitee.uid).collection('alerts').doc();

    const batch = db.batch();
    batch.set(inviteRef, {
      tripId: trip.id,
      tripName: trip.name,
      invitedBy: req.user.uid,
      invitedByName: inviterName,
      inviteEmail: email,
      token,
      status: 'pending',
      createdAt: serverTimestamp(),
      expiresAt: new Date(nowDate.getTime() + INVITE_DAYS * 24 * 60 * 60 * 1000),
    });
    batch.set(alertRef, {
      tripId: trip.id,
      type: 'invitation',
      title: 'Trip invitation',
      body: `${inviterName} invited you to join ${trip.name}`,
      inviteToken: token,
      isRead: false,
      createdAt: serverTimestamp(),
    });
    await batch.commit();

    res.status(201).json({ invitationId: inviteRef.id });
  });

  return router;
}

export function invitationActionsRouter({ db, serverTimestamp, now = () => new Date() }) {
  const router = Router();

  // Finds the invitation and checks it belongs to the caller and is still open.
  async function loadOpenInvitation(token, user) {
    if (typeof token !== 'string' || token.length < 16) {
      throw notFound('INVITATION_NOT_FOUND', 'Invitation not found.');
    }
    const snap = await db.collection('invitations').where('token', '==', token).limit(1).get();
    if (snap.empty) throw notFound('INVITATION_NOT_FOUND', 'Invitation not found.');
    const doc = snap.docs[0];
    const invite = doc.data();

    if (!user.email || user.email !== invite.inviteEmail) {
      throw forbidden('NOT_INVITEE', 'This invitation was sent to a different email address.');
    }
    if (invite.status !== 'pending') {
      throw new ApiError(410, 'INVITATION_CLOSED', `This invitation has already been ${invite.status}.`);
    }
    const expiresAt = toDate(invite.expiresAt);
    if (expiresAt && expiresAt <= now()) {
      await doc.ref.update({ status: 'expired' });
      throw new ApiError(410, 'INVITATION_EXPIRED', 'This invitation has expired.');
    }
    return { ref: doc.ref, invite };
  }

  // Marks the invitation alert as read so it leaves the "new" list.
  async function markInviteAlertsRead(uid, token) {
    const alerts = await db
      .collection('users').doc(uid).collection('alerts')
      .where('inviteToken', '==', token)
      .get();
    await Promise.all(alerts.docs.map((d) => d.ref.update({ isRead: true })));
  }

  router.post('/:token/accept', async (req, res) => {
    const { ref, invite } = await loadOpenInvitation(req.params.token, req.user);
    const uid = req.user.uid;
    const tripRef = db.collection('trips').doc(invite.tripId);
    const userRef = db.collection('users').doc(uid);

    await db.runTransaction(async (tx) => {
      const inviteSnap = await tx.get(ref);
      const tripSnap = await tx.get(tripRef);
      const userSnap = await tx.get(userRef);

      if (!inviteSnap.exists || inviteSnap.data().status !== 'pending') {
        throw new ApiError(410, 'INVITATION_CLOSED', 'This invitation is no longer open.');
      }
      if (!tripSnap.exists) {
        tx.update(ref, { status: 'expired' });
        return;
      }

      const memberIds = tripSnap.data().memberIds ?? [];
      if (!memberIds.includes(uid)) {
        tx.update(tripRef, { memberIds: [...memberIds, uid] });
      }
      const profile = userSnap.exists ? userSnap.data() : {};
      tx.set(tripRef.collection('members').doc(uid), {
        name: profile.name || req.user.name || req.user.email.split('@')[0],
        email: req.user.email,
        role: 'member',
        joinedAt: serverTimestamp(),
      });
      tx.update(ref, { status: 'accepted', respondedAt: serverTimestamp() });
    });

    const tripSnap = await tripRef.get();
    await markInviteAlertsRead(uid, req.params.token);
    if (!tripSnap.exists) {
      throw new ApiError(410, 'TRIP_DELETED', 'This trip has been deleted.');
    }
    res.json({ tripId: invite.tripId });
  });

  router.post('/:token/decline', async (req, res) => {
    const { ref, invite } = await loadOpenInvitation(req.params.token, req.user);
    await ref.update({ status: 'declined', respondedAt: serverTimestamp() });
    await markInviteAlertsRead(req.user.uid, req.params.token);
    res.json({ tripId: invite.tripId });
  });

  return router;
}
