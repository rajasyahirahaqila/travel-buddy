// GET /api/currency/rate?from=JPY&to=MYR&date=YYYY-MM-DD
import { Router } from 'express';
import { badRequest } from '../errors.js';

export function currencyRouter({ currency }) {
  const router = Router();

  router.get('/rate', async (req, res) => {
    const { from, to, date } = req.query;
    if (typeof from !== 'string' || typeof to !== 'string' || !from || !to) {
      throw badRequest('VALIDATION_ERROR', 'from and to are required, e.g. ?from=JPY&to=MYR.');
    }
    if (date !== undefined && typeof date !== 'string') {
      throw badRequest('INVALID_DATE', 'date must be in YYYY-MM-DD format.');
    }
    res.json(await currency.getRate(from, to, date || undefined));
  });

  return router;
}
