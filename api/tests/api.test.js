// End-to-end API tests with a fake Firestore, fake Firebase Auth and a fake
// Frankfurter fixed at 1 JPY = 0.03 MYR (spec 7.5).
import request from 'supertest';
import { v2 as cloudinary } from 'cloudinary';
import { createApp } from '../src/app.js';
import {
  USERS, WORKED_EXAMPLE, fakeAuth, fakeFrankfurter, newDb, now, seedKyoto, serverTimestamp, tokenFor,
} from './helpers/fixtures.js';

const CLOUDINARY = { cloudName: 'demo-cloud', apiKey: '1234567890', apiSecret: 'test-secret' };

function setup() {
  const db = newDb();
  const ff = fakeFrankfurter();
  const app = createApp({
    db,
    auth: fakeAuth(),
    serverTimestamp,
    now,
    fetchFn: ff.fetchFn,
    frankfurterBaseUrl: 'https://ff.test/v1',
    cloudinaryConfig: CLOUDINARY,
  });
  const tripId = seedKyoto(db);
  const as = (who) => ({
    get: (url) => request(app).get(url).set('Authorization', `Bearer ${tokenFor(who)}`),
    post: (url, body) => request(app).post(url).set('Authorization', `Bearer ${tokenFor(who)}`).send(body),
    put: (url, body) => request(app).put(url).set('Authorization', `Bearer ${tokenFor(who)}`).send(body),
    delete: (url) => request(app).delete(url).set('Authorization', `Bearer ${tokenFor(who)}`),
  });
  return { db, ff, app, tripId, as };
}

const alertsOf = (db, key, type) =>
  db.list(`users/${USERS[key].uid}/alerts`).filter((a) => !type || a.type === type);

async function addWorkedExample(as, tripId) {
  const results = [];
  for (const { as: who, body } of WORKED_EXAMPLE) {
    const res = await as(who).post(`/api/trips/${tripId}/expenses`, body);
    expect(res.status).toBe(201);
    results.push(res.body);
  }
  return results;
}

describe('health and auth', () => {
  test('GET /health needs no token', async () => {
    const { app } = setup();
    const res = await request(app).get('/health');
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ status: 'ok' });
  });

  test('TC8: API without a token -> 401', async () => {
    const { app, tripId } = setup();
    const res = await request(app).post(`/api/trips/${tripId}/expenses`).send(WORKED_EXAMPLE[0].body);
    expect(res.status).toBe(401);
    expect(res.body.error.code).toBe('UNAUTHENTICATED');
  });

  test('invalid token -> 401', async () => {
    const { app, tripId } = setup();
    const res = await request(app).get(`/api/trips/${tripId}/settlement`).set('Authorization', 'Bearer nope');
    expect(res.status).toBe(401);
  });

  test('non-member -> 403, missing trip -> 404', async () => {
    const { as, tripId } = setup();
    expect((await as('zara').get(`/api/trips/${tripId}/settlement`)).status).toBe(403);
    const missing = await as('maya').get('/api/trips/nope/settlement');
    expect(missing.status).toBe(404);
    expect(missing.body).toEqual({ error: { code: 'TRIP_NOT_FOUND', message: 'Trip not found.' } });
  });
});

describe('worked example (spec 7.5)', () => {
  test('TC2/TC3: four JPY expenses, totals and settlement', async () => {
    const { db, as, tripId } = setup();
    const results = await addWorkedExample(as, tripId);

    // TC3: original amount, rate, rate date and converted amount are stored.
    const dinner = results[1].expense;
    expect(dinner).toMatchObject({
      currency: 'JPY', originalAmountCents: 3000000, exchangeRate: 0.03,
      rateDate: '2026-11-05', rateStale: false, amountCents: 90000, splitType: 'equal',
      splits: { uid_maya: 22500, uid_liam: 22500, uid_sofia: 22500, uid_raja: 22500 },
      createdBy: USERS.liam.uid, expenseDate: '2026-11-05',
    });
    expect(results.map((r) => r.expense.amountCents)).toEqual([180000, 90000, 36000, 18000]);
    expect(results[2].expense.splits).toEqual({ uid_sofia: 18000, uid_raja: 18000 });

    const last = results[3].budget;
    expect(last).toEqual({ baseCurrency: 'MYR', budgetCents: 650000, totalSpentCents: 324000, percentUsed: 49.8, alertCreated: null });
    expect(db.read(`trips/${tripId}`)).toMatchObject({ totalSpentCents: 324000, percentUsed: 49.8, alert80Sent: false });

    // Rate fetched once, then cached.
    expect(db.read('rates/JPY_MYR_2026-11-05')).toMatchObject({ rate: 0.03 });

    const res = await as('raja').get(`/api/trips/${tripId}/settlement`);
    expect(res.status).toBe(200);
    expect(res.body.baseCurrency).toBe('MYR');
    const bal = Object.fromEntries(res.body.balances.map((b) => [b.name, b.balanceCents]));
    expect(bal).toEqual({ Maya: 108000, Liam: 18000, Sofia: -54000, Raja: -72000 });
    expect(res.body.payments).toEqual([
      { from: 'uid_raja', fromName: 'Raja', to: 'uid_maya', toName: 'Maya', amountCents: 72000 },
      { from: 'uid_sofia', fromName: 'Sofia', to: 'uid_maya', toName: 'Maya', amountCents: 36000 },
      { from: 'uid_sofia', fromName: 'Sofia', to: 'uid_liam', toName: 'Liam', amountCents: 18000 },
    ]);
  });

  test('new_expense alerts go to the other members only', async () => {
    const { db, as, tripId } = setup();
    await as('liam').post(`/api/trips/${tripId}/expenses`, WORKED_EXAMPLE[1].body);
    expect(alertsOf(db, 'liam')).toHaveLength(0);
    const mayaAlerts = alertsOf(db, 'maya', 'new_expense');
    expect(mayaAlerts).toHaveLength(1);
    expect(mayaAlerts[0]).toMatchObject({ tripId, isRead: false, body: 'Liam added "Dinner" (RM 900)' });
  });

  test('TC4/TC6/TC5: 80% alert once for every member, then 100%', async () => {
    const { db, as, tripId } = setup();
    await addWorkedExample(as, tripId);

    const hotel = await as('maya').post(`/api/trips/${tripId}/expenses`, {
      name: 'Hotel', category: 'Lodging', currency: 'JPY', originalAmountCents: 7000000,
      paidBy: USERS.maya.uid, splitType: 'equal',
    });
    expect(hotel.status).toBe(201);
    expect(hotel.body.expense.amountCents).toBe(210000);
    expect(hotel.body.budget).toMatchObject({ totalSpentCents: 534000, percentUsed: 82.2, alertCreated: 'budget_80' });
    for (const who of ['maya', 'liam', 'sofia', 'raja']) {
      const a = alertsOf(db, who, 'budget_80');
      expect(a).toHaveLength(1);
      expect(a[0].body).toBe('Kyoto in Autumn: 82% of your RM 6,500 budget has been used');
    }

    // TC6: still above 80%, no second alert.
    const snack = await as('liam').post(`/api/trips/${tripId}/expenses`, {
      name: 'Snack', category: 'Food', currency: 'MYR', originalAmountCents: 1000, paidBy: USERS.liam.uid, splitType: 'equal',
    });
    expect(snack.body.budget.alertCreated).toBeNull();
    expect(snack.body.expense).toMatchObject({ exchangeRate: 1, amountCents: 1000 });
    expect(alertsOf(db, 'sofia', 'budget_80')).toHaveLength(1);

    // TC5: over 100%.
    const big = await as('sofia').post(`/api/trips/${tripId}/expenses`, {
      name: 'Tea ceremony', category: 'Activities', currency: 'MYR', originalAmountCents: 120000,
      paidBy: USERS.sofia.uid, splitType: 'equal',
    });
    expect(big.body.budget).toMatchObject({ totalSpentCents: 655000, percentUsed: 100.8, alertCreated: 'budget_100' });
    for (const who of ['maya', 'liam', 'sofia', 'raja']) {
      expect(alertsOf(db, who, 'budget_100')).toHaveLength(1);
    }
    expect(alertsOf(db, 'maya', 'budget_100')[0].body).toBe('Kyoto in Autumn is over budget: RM 6,550 of RM 6,500');
  });
});

describe('edit and delete', () => {
  test('edit adjusts the total by (new - old) and recalculates splits', async () => {
    const { db, as, tripId } = setup();
    const [first] = await addWorkedExample(as, tripId);
    const id = first.expense.id;

    const res = await as('maya').put(`/api/trips/${tripId}/expenses/${id}`, {
      ...WORKED_EXAMPLE[0].body,
      originalAmountCents: 4000000, // JPY 40,000 -> RM 1,200
      splitType: 'custom',
      customSplits: { uid_maya: 60000, uid_liam: 60000 },
    });
    expect(res.status).toBe(200);
    expect(res.body.expense).toMatchObject({ id, amountCents: 120000, splits: { uid_maya: 60000, uid_liam: 60000 }, createdBy: USERS.maya.uid });
    expect(res.body.budget.totalSpentCents).toBe(324000 - 180000 + 120000);
    expect(db.read(`trips/${tripId}/expenses/${id}`).amountCents).toBe(120000);
  });

  test('only the creator or the trip owner may edit or delete', async () => {
    const { as, tripId } = setup();
    const results = await addWorkedExample(as, tripId);
    const liamsDinner = results[1].expense.id;

    expect((await as('sofia').put(`/api/trips/${tripId}/expenses/${liamsDinner}`, WORKED_EXAMPLE[1].body)).status).toBe(403);
    expect((await as('sofia').delete(`/api/trips/${tripId}/expenses/${liamsDinner}`)).status).toBe(403);
    // Maya owns the trip, so she may.
    expect((await as('maya').put(`/api/trips/${tripId}/expenses/${liamsDinner}`, WORKED_EXAMPLE[1].body)).status).toBe(200);
  });

  test('delete subtracts the amount and resets the 80% flag', async () => {
    const { db, as, tripId } = setup();
    await addWorkedExample(as, tripId);
    const hotel = await as('maya').post(`/api/trips/${tripId}/expenses`, {
      name: 'Hotel', category: 'Lodging', currency: 'JPY', originalAmountCents: 7000000, paidBy: USERS.maya.uid, splitType: 'equal',
    });
    expect(db.read(`trips/${tripId}`).alert80Sent).toBe(true);

    const res = await as('maya').delete(`/api/trips/${tripId}/expenses/${hotel.body.expense.id}`);
    expect(res.status).toBe(200);
    expect(res.body.budget).toMatchObject({ totalSpentCents: 324000, percentUsed: 49.8, alertCreated: null });
    expect(db.read(`trips/${tripId}`).alert80Sent).toBe(false);
    expect(db.read(`trips/${tripId}/expenses/${hotel.body.expense.id}`)).toBeUndefined();

    expect((await as('maya').delete(`/api/trips/${tripId}/expenses/${hotel.body.expense.id}`)).status).toBe(404);
  });
});

describe('expense validation', () => {
  test('bad input -> 400 with the error format', async () => {
    const { as, tripId } = setup();
    const base = WORKED_EXAMPLE[0].body;
    const cases = [
      [{ ...base, name: '' }, 'VALIDATION_ERROR'],
      [{ ...base, originalAmountCents: 12.5 }, 'VALIDATION_ERROR'],
      [{ ...base, originalAmountCents: -5 }, 'VALIDATION_ERROR'],
      [{ ...base, paidBy: 'uid_zara' }, 'INVALID_MEMBER'],
      [{ ...base, splitType: 'custom', customSplits: { uid_maya: 1 } }, 'SPLIT_MISMATCH'],
      [{ ...base, splitType: 'selected', selectedMembers: ['uid_zara'] }, 'INVALID_MEMBER'],
      [{ ...base, expenseDate: '05/11/2026' }, 'VALIDATION_ERROR'],
      [{ ...base, receiptUrl: 'http://insecure.example.com/x.jpg' }, 'VALIDATION_ERROR'],
    ];
    for (const [body, code] of cases) {
      const res = await as('maya').post(`/api/trips/${tripId}/expenses`, body);
      expect([res.status, res.body.error.code]).toEqual([400, code]);
      expect(typeof res.body.error.message).toBe('string');
    }
  });

  test('unsupported currency -> 422', async () => {
    const { as, tripId } = setup();
    const res = await as('maya').post(`/api/trips/${tripId}/expenses`, { ...WORKED_EXAMPLE[0].body, currency: 'XYZ' });
    expect(res.status).toBe(422);
    expect(res.body.error.code).toBe('UNSUPPORTED_CURRENCY');
  });

  test('TC7: Frankfurter unreachable -> cached rate with rateStale, or 503', async () => {
    const { ff, as, tripId } = setup();
    await as('maya').post(`/api/trips/${tripId}/expenses`, { ...WORKED_EXAMPLE[0].body, expenseDate: '2026-11-02' });
    ff.state.down = true;

    const res = await as('maya').post(`/api/trips/${tripId}/expenses`, { ...WORKED_EXAMPLE[1].body, expenseDate: '2026-11-04' });
    expect(res.status).toBe(201);
    expect(res.body.expense).toMatchObject({ rateStale: true, rateDate: '2026-11-02', amountCents: 90000 });

    const thb = await as('maya').post(`/api/trips/${tripId}/expenses`, { ...WORKED_EXAMPLE[1].body, currency: 'THB' });
    expect(thb.status).toBe(503);
    expect(thb.body.error.code).toBe('RATE_UNAVAILABLE');
  });

  test('malformed JSON -> 400 INVALID_JSON', async () => {
    const { app, tripId } = setup();
    const res = await request(app)
      .post(`/api/trips/${tripId}/expenses`)
      .set('Authorization', `Bearer ${tokenFor('maya')}`)
      .set('Content-Type', 'application/json')
      .send('{bad json');
    expect(res.status).toBe(400);
    expect(res.body.error.code).toBe('INVALID_JSON');
  });
});

describe('budget summary', () => {
  test('byCategory and byPayer', async () => {
    const { as, tripId } = setup();
    await addWorkedExample(as, tripId);
    const res = await as('liam').get(`/api/trips/${tripId}/budget`);
    expect(res.status).toBe(200);
    expect(res.body).toEqual({
      baseCurrency: 'MYR',
      budgetCents: 650000,
      totalSpentCents: 324000,
      percentUsed: 49.8,
      byCategory: { Lodging: 180000, Food: 108000, Activities: 36000 },
      byPayer: { uid_maya: 180000, uid_liam: 90000, uid_sofia: 36000, uid_raja: 18000 },
    });
  });
});

describe('invitations', () => {
  async function removeRaja(db, tripId) {
    const trip = db.read(`trips/${tripId}`);
    db._set(`trips/${tripId}`, { ...trip, memberIds: trip.memberIds.filter((u) => u !== USERS.raja.uid) });
  }

  test('invite, alert with token, accept', async () => {
    const { db, as, tripId } = setup();
    const res = await as('liam').post(`/api/trips/${tripId}/invitations`, { email: ' Zara@Example.com ' });
    expect(res.status).toBe(201);

    const invite = db.read(`invitations/${res.body.invitationId}`);
    expect(invite).toMatchObject({ tripId, tripName: 'Kyoto in Autumn', invitedBy: USERS.liam.uid, inviteEmail: 'zara@example.com', status: 'pending' });
    expect(invite.token).toMatch(/^[A-Za-z0-9_-]{32}$/);
    expect(invite.expiresAt.getTime() - now().getTime()).toBe(7 * 24 * 3600 * 1000);

    const [alert] = alertsOf(db, 'zara', 'invitation');
    expect(alert).toMatchObject({ tripId, inviteToken: invite.token, isRead: false, body: 'Liam invited you to join Kyoto in Autumn' });

    // Wrong person.
    expect((await as('raja').post(`/api/invitations/${invite.token}/accept`)).status).toBe(403);

    const accept = await as('zara').post(`/api/invitations/${invite.token}/accept`);
    expect(accept.status).toBe(200);
    expect(accept.body).toEqual({ tripId });
    expect(db.read(`trips/${tripId}`).memberIds).toContain(USERS.zara.uid);
    expect(db.read(`trips/${tripId}/members/${USERS.zara.uid}`)).toMatchObject({ name: 'Zara', email: 'zara@example.com', role: 'member' });
    expect(db.read(`invitations/${res.body.invitationId}`).status).toBe('accepted');
    expect(alertsOf(db, 'zara', 'invitation')[0].isRead).toBe(true);

    // Second accept: closed.
    expect((await as('zara').post(`/api/invitations/${invite.token}/accept`)).status).toBe(410);
  });

  test('USER_NOT_FOUND, ALREADY_MEMBER, INVITE_PENDING', async () => {
    const { as, tripId } = setup();
    const unknown = await as('maya').post(`/api/trips/${tripId}/invitations`, { email: 'nobody@example.com' });
    expect([unknown.status, unknown.body.error.code]).toEqual([404, 'USER_NOT_FOUND']);

    const member = await as('maya').post(`/api/trips/${tripId}/invitations`, { email: 'liam@example.com' });
    expect([member.status, member.body.error.code]).toEqual([409, 'ALREADY_MEMBER']);

    expect((await as('maya').post(`/api/trips/${tripId}/invitations`, { email: 'zara@example.com' })).status).toBe(201);
    const dup = await as('maya').post(`/api/trips/${tripId}/invitations`, { email: 'zara@example.com' });
    expect([dup.status, dup.body.error.code]).toEqual([409, 'INVITE_PENDING']);

    const bad = await as('maya').post(`/api/trips/${tripId}/invitations`, { email: 'not-an-email' });
    expect(bad.status).toBe(400);
  });

  test('decline and expiry', async () => {
    const { db, as, tripId } = setup();
    await removeRaja(db, tripId);

    const r1 = await as('maya').post(`/api/trips/${tripId}/invitations`, { email: 'raja@example.com' });
    const t1 = db.read(`invitations/${r1.body.invitationId}`).token;
    expect((await as('raja').post(`/api/invitations/${t1}/decline`)).status).toBe(200);
    expect(db.read(`invitations/${r1.body.invitationId}`).status).toBe('declined');
    expect((await as('raja').post(`/api/invitations/${t1}/accept`)).status).toBe(410);

    const r2 = await as('maya').post(`/api/trips/${tripId}/invitations`, { email: 'raja@example.com' });
    const inv = db.read(`invitations/${r2.body.invitationId}`);
    db._set(`invitations/${r2.body.invitationId}`, { ...inv, expiresAt: new Date(now().getTime() - 1000) });
    const late = await as('raja').post(`/api/invitations/${inv.token}/accept`);
    expect([late.status, late.body.error.code]).toEqual([410, 'INVITATION_EXPIRED']);
    expect(db.read(`invitations/${r2.body.invitationId}`).status).toBe('expired');

    expect((await as('raja').post('/api/invitations/unknown-token-1234567890/accept')).status).toBe(404);
  });

  test('a removed member who comes back keeps their old expenses in the settlement', async () => {
    const { db, as, tripId } = setup();
    await addWorkedExample(as, tripId);
    await removeRaja(db, tripId);
    db.store.delete(`trips/${tripId}/members/${USERS.raja.uid}`);

    const res = await as('maya').get(`/api/trips/${tripId}/settlement`);
    const raja = res.body.balances.find((b) => b.uid === USERS.raja.uid);
    expect(raja).toMatchObject({ name: 'Raja', balanceCents: -72000 });
    expect(res.body.payments).toHaveLength(3);
  });
});

describe('currency, uploads and trip delete', () => {
  test('GET /api/currency/rate', async () => {
    const { as } = setup();
    const res = await as('maya').get('/api/currency/rate?from=JPY&to=MYR');
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ from: 'JPY', to: 'MYR', date: '2026-11-05', rate: 0.03, stale: false });
    expect((await as('maya').get('/api/currency/rate?from=JPY')).status).toBe(400);
    expect((await as('maya').get('/api/currency/rate?from=QQQ&to=MYR')).status).toBe(422);
  });

  test('GET /api/upload-signature signs folder + timestamp', async () => {
    const { as } = setup();
    const res = await as('maya').get('/api/upload-signature?folder=receipts');
    expect(res.status).toBe(200);
    const timestamp = Math.round(now().getTime() / 1000);
    expect(res.body).toEqual({
      cloudName: 'demo-cloud',
      apiKey: '1234567890',
      timestamp,
      folder: 'travel_buddy/receipts',
      signature: cloudinary.utils.api_sign_request({ folder: 'travel_buddy/receipts', timestamp }, 'test-secret'),
    });
    expect(JSON.stringify(res.body)).not.toContain('test-secret');
    expect((await as('maya').get('/api/upload-signature?folder=avatars')).body.folder).toBe('travel_buddy/avatars');
    expect((await as('maya').get('/api/upload-signature?folder=other')).status).toBe(400);
  });

  test('DELETE /api/trips/:tripId removes everything, owner only', async () => {
    const { db, as, tripId } = setup();
    await addWorkedExample(as, tripId);
    const inv = await as('maya').post(`/api/trips/${tripId}/invitations`, { email: 'zara@example.com' });

    expect((await as('liam').delete(`/api/trips/${tripId}`)).status).toBe(403);

    const res = await as('maya').delete(`/api/trips/${tripId}`);
    expect(res.status).toBe(200);
    expect([...db.store.keys()].filter((k) => k.startsWith(`trips/${tripId}`))).toEqual([]);
    expect(db.read(`invitations/${inv.body.invitationId}`).status).toBe('expired');
  });

  test('unknown route -> 404 in the error format', async () => {
    const { as } = setup();
    const res = await as('maya').get('/api/nothing-here');
    expect(res.status).toBe(404);
    expect(res.body.error.code).toBe('NOT_FOUND');
  });
});
