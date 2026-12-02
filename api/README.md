# Travel Buddy API

The group's in-house web service for ITT632. Node.js + Express, deployed on Render.
It converts foreign-currency expenses (Frankfurter), splits them, works out the
settlement, keeps each trip's budget total and writes budget alerts, handles
invitations, and signs Cloudinary uploads. It reads and writes Cloud Firestore
with the Firebase Admin SDK.

## Run locally

```bash
cd api
npm install
cp .env.example .env    # then fill in the values
npm run dev             # http://localhost:3000/health
```

`FIREBASE_SERVICE_ACCOUNT` can be a path to the downloaded key file, for example
`./serviceAccount.json`. Both `.env` and the key file are git-ignored. Never commit them.

## Tests

```bash
npm test
```

The tests run against an in-memory Firestore, a fake Firebase Auth and a fake
Frankfurter fixed at 1 JPY = 0.03 MYR. They cover splitting, settlement, budget
thresholds, currency conversion with caching and fallback, every endpoint, and
the worked example from the report (Raja → Maya RM 720, Sofia → Maya RM 360,
Sofia → Liam RM 180; adding a JPY 70,000 hotel gives 82.2% and one 80% alert
per member).

## Seed data (TC2)

```bash
npm run seed
```

This creates four accounts (`maya.seed@example.com`, `liam.seed@…`,
`sofia.seed@…` and `raja.seed@…`, password `TravelBuddy123` or `SEED_PASSWORD`)
and the trip "Kyoto in Autumn" with the four expenses. Log in to the app as any
of them and open Settle Up.

## Endpoints

Every `/api` route needs `Authorization: Bearer <Firebase ID token>`. Errors
always look like `{ "error": { "code": "...", "message": "..." } }`. Money is in
integer cents.

| Method | Path | Who |
|---|---|---|
| GET | `/health` | anyone |
| POST | `/api/trips/:tripId/expenses` | member |
| PUT / DELETE | `/api/trips/:tripId/expenses/:expenseId` | expense creator or trip owner |
| GET | `/api/trips/:tripId/settlement` | member |
| GET | `/api/trips/:tripId/budget` | member |
| POST | `/api/trips/:tripId/invitations` | member |
| DELETE | `/api/trips/:tripId` | trip owner (deletes all sub-collections) |
| POST | `/api/invitations/:token/accept` | invitee |
| POST | `/api/invitations/:token/decline` | invitee |
| GET | `/api/currency/rate?from=JPY&to=MYR&date=YYYY-MM-DD` | any user |
| GET | `/api/upload-signature?folder=covers\|receipts\|avatars` | any user |

`DELETE /api/trips/:tripId`, `/decline` and the `avatars` upload folder go beyond the change spec. The
Firestore rules stop the app from deleting expenses, and the Alerts screen
already had a Decline button.

## Layout

- `src/index.js`: starts the server (loads `.env`, connects Firebase, listens on `PORT`).
- `src/app.js`: builds the Express app; dependencies are passed in so tests can use fakes.
- `src/services/split.js`, `settle.js` and `budget.js`: pure functions.
- `src/services/currency.js`: Frankfurter v1 and the `rates` cache.
- `src/services/expenseOps.js`: the add/edit/delete budget transaction.

## Deploy on Render

- Web Service, Node, free plan. Root directory: `api`.
- Build `npm install`, start `npm start`, health check path `/health`.
- Environment: `FIREBASE_SERVICE_ACCOUNT` (the whole JSON on one line),
  `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`.
