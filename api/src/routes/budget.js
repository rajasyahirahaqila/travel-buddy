// GET /api/trips/:tripId/budget
import { Router } from 'express';
import { percentOf } from '../services/budget.js';

export function budgetRouter({ db }) {
  const router = Router({ mergeParams: true });

  router.get('/', async (req, res) => {
    const snap = await db.collection('trips').doc(req.trip.id).collection('expenses').get();
    const byCategory = {};
    const byPayer = {};
    snap.docs.forEach((doc) => {
      const e = doc.data();
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amountCents;
      byPayer[e.paidBy] = (byPayer[e.paidBy] ?? 0) + e.amountCents;
    });

    const budgetCents = req.trip.budgetCents ?? 0;
    const totalSpentCents = req.trip.totalSpentCents ?? 0;
    res.json({
      baseCurrency: req.trip.baseCurrency,
      budgetCents,
      totalSpentCents,
      // Calculated fresh, so an edited budget shows the right percentage.
      percentUsed: percentOf(totalSpentCents, budgetCents),
      byCategory,
      byPayer,
    });
  });

  return router;
}
