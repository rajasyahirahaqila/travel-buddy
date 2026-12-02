// DELETE /api/trips/:tripId  (addition to the spec, owner only)
// Firestore does not delete sub-collections, and the security rules stop the
// app from deleting expenses, so the API removes the trip and everything
// under it with the Admin SDK.
import { Router } from 'express';
import { requireTripOwner } from '../middleware/tripMember.js';

export function tripsRouter({ db }) {
  const router = Router({ mergeParams: true });

  router.delete('/', requireTripOwner, async (req, res) => {
    const tripRef = db.collection('trips').doc(req.trip.id);

    const pending = await db
      .collection('invitations')
      .where('tripId', '==', req.trip.id)
      .where('status', '==', 'pending')
      .get();
    await Promise.all(pending.docs.map((d) => d.ref.update({ status: 'expired' })));

    await db.recursiveDelete(tripRef);
    res.json({ deleted: true, tripId: req.trip.id });
  });

  return router;
}
