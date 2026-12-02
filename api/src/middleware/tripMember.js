// Loads trips/{tripId}: 404 if it does not exist, 403 if the caller is not
// a member. Sets req.trip = { id, ...data }.
import { forbidden, notFound } from '../errors.js';

export function requireTripMember(db) {
  return async (req, res, next) => {
    const { tripId } = req.params;
    const snap = await db.collection('trips').doc(tripId).get();
    if (!snap.exists) throw notFound('TRIP_NOT_FOUND', 'Trip not found.');
    const trip = { id: snap.id, ...snap.data() };
    if (!Array.isArray(trip.memberIds) || !trip.memberIds.includes(req.user.uid)) {
      throw forbidden('NOT_A_MEMBER', 'You are not a member of this trip.');
    }
    req.trip = trip;
    next();
  };
}

export function requireTripOwner(req, res, next) {
  if (req.trip.createdBy !== req.user.uid) {
    throw forbidden('NOT_OWNER', 'Only the trip owner can do this.');
  }
  next();
}
