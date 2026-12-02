// Builds the Express app. Everything it talks to (Firestore, Firebase Auth,
// fetch, the clock) is passed in, so tests can swap in fakes.
import express from 'express';
import cors from 'cors';
import { ApiError, sendError } from './errors.js';
import { requireAuth } from './middleware/auth.js';
import { requireTripMember } from './middleware/tripMember.js';
import { createCurrencyService, DEFAULT_FRANKFURTER_URL } from './services/currency.js';
import { createExpenseOps } from './services/expenseOps.js';
import { expensesRouter } from './routes/expenses.js';
import { settlementRouter } from './routes/settlement.js';
import { budgetRouter } from './routes/budget.js';
import { tripInvitationsRouter, invitationActionsRouter } from './routes/invitations.js';
import { currencyRouter } from './routes/currency.js';
import { uploadsRouter } from './routes/uploads.js';
import { tripsRouter } from './routes/trips.js';

export function createApp(deps) {
  const {
    db,
    auth,
    serverTimestamp,
    now = () => new Date(),
    fetchFn = globalThis.fetch,
    frankfurterBaseUrl = DEFAULT_FRANKFURTER_URL,
    cloudinaryConfig = {},
    logRequests = false,
  } = deps;

  const currency =
    deps.currency ??
    createCurrencyService({ db, serverTimestamp, fetchFn, baseUrl: frankfurterBaseUrl, now });
  const expenseOps = createExpenseOps({ db, serverTimestamp, currency, now });
  const ctx = { db, auth, serverTimestamp, now, currency, expenseOps, cloudinaryConfig };

  const app = express();
  app.disable('x-powered-by');
  app.use(cors());
  app.use(express.json({ limit: '100kb' }));

  if (logRequests) {
    app.use((req, res, next) => {
      const start = Date.now();
      res.on('finish', () => {
        console.log(`${req.method} ${req.originalUrl.split('?')[0]} ${res.statusCode} ${Date.now() - start}ms`);
      });
      next();
    });
  }

  app.get('/health', (req, res) => res.json({ status: 'ok' }));

  // Everything under /api needs a valid Firebase ID token.
  app.use('/api', requireAuth(auth));

  const trip = express.Router({ mergeParams: true });
  trip.use('/expenses', expensesRouter(ctx));
  trip.use('/settlement', settlementRouter(ctx));
  trip.use('/budget', budgetRouter(ctx));
  trip.use('/invitations', tripInvitationsRouter(ctx));
  trip.use('/', tripsRouter(ctx));
  app.use('/api/trips/:tripId', requireTripMember(db), trip);

  app.use('/api/invitations', invitationActionsRouter(ctx));
  app.use('/api/currency', currencyRouter(ctx));
  app.use('/api/upload-signature', uploadsRouter(ctx));

  app.use((req, res) => sendError(res, 404, 'NOT_FOUND', `No route for ${req.method} ${req.path}`));

  // eslint-disable-next-line no-unused-vars
  app.use((err, req, res, next) => {
    if (err instanceof ApiError) {
      sendError(res, err.status, err.code, err.message);
      return;
    }
    if (err?.type === 'entity.parse.failed') {
      sendError(res, 400, 'INVALID_JSON', 'The request body is not valid JSON.');
      return;
    }
    if (err?.type === 'entity.too.large') {
      sendError(res, 413, 'PAYLOAD_TOO_LARGE', 'The request body is too large.');
      return;
    }
    console.error(err);
    sendError(res, 500, 'INTERNAL', 'Something went wrong on the server. Please try again.');
  });

  return app;
}
