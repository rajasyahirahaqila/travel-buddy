// GET /api/trips/:tripId/settlement
import { Router } from 'express';
import { settle } from '../services/settle.js';

// uid -> display name: trip members first, then users/{uid} for people who
// have left the trip but still appear in old expenses.
export async function memberNames(db, tripRef, uids) {
  const names = new Map();
  const members = await tripRef.collection('members').get();
  members.docs.forEach((doc) => names.set(doc.id, doc.data().name || doc.data().email || 'Member'));

  for (const uid of uids) {
    if (names.has(uid)) continue;
    const user = await db.collection('users').doc(uid).get();
    names.set(uid, (user.exists && user.data().name) || 'Former member');
  }
  return names;
}

export function settlementRouter({ db }) {
  const router = Router({ mergeParams: true });

  router.get('/', async (req, res) => {
    const tripRef = db.collection('trips').doc(req.trip.id);
    const snap = await tripRef.collection('expenses').get();
    const expenses = snap.docs.map((doc) => doc.data());

    const uids = new Set(req.trip.memberIds);
    for (const e of expenses) {
      uids.add(e.paidBy);
      Object.keys(e.splits ?? {}).forEach((uid) => uids.add(uid));
    }
    const names = await memberNames(db, tripRef, uids);

    const { balances, payments } = settle(expenses, {
      memberIds: req.trip.memberIds,
      nameOf: (uid) => names.get(uid) ?? 'Member',
    });

    res.json({ baseCurrency: req.trip.baseCurrency, balances, payments });
  });

  return router;
}
