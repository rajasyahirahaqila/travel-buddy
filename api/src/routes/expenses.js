// POST   /api/trips/:tripId/expenses
// PUT    /api/trips/:tripId/expenses/:expenseId
// DELETE /api/trips/:tripId/expenses/:expenseId
import { Router } from 'express';

export function expensesRouter({ expenseOps }) {
  const router = Router({ mergeParams: true });

  router.post('/', async (req, res) => {
    const result = await expenseOps.create({
      tripId: req.params.tripId,
      trip: req.trip,
      body: req.body,
      user: req.user,
    });
    res.status(201).json(result);
  });

  router.put('/:expenseId', async (req, res) => {
    const result = await expenseOps.update({
      tripId: req.params.tripId,
      trip: req.trip,
      expenseId: req.params.expenseId,
      body: req.body,
      user: req.user,
    });
    res.json(result);
  });

  router.delete('/:expenseId', async (req, res) => {
    const result = await expenseOps.remove({
      tripId: req.params.tripId,
      expenseId: req.params.expenseId,
      user: req.user,
    });
    res.json(result);
  });

  return router;
}
