// Shared test setup: fake Auth, fake Frankfurter, and the worked-example
// trip "Kyoto in Autumn" from spec 7.5.
import { FakeFirestore } from './fakeFirestore.js';

export const NOW = new Date('2026-11-05T04:00:00Z'); // a Thursday
export const now = () => new Date(NOW);
export const serverTimestamp = () => new Date(NOW);

export const USERS = {
  maya: { uid: 'uid_maya', email: 'maya@example.com', name: 'Maya' },
  liam: { uid: 'uid_liam', email: 'liam@example.com', name: 'Liam' },
  sofia: { uid: 'uid_sofia', email: 'sofia@example.com', name: 'Sofia' },
  raja: { uid: 'uid_raja', email: 'raja@example.com', name: 'Raja' },
  zara: { uid: 'uid_zara', email: 'zara@example.com', name: 'Zara' }, // not on the trip
};

export const tokenFor = (key) => `token-${key}`;

export function fakeAuth() {
  return {
    async verifyIdToken(token) {
      const key = Object.keys(USERS).find((k) => tokenFor(k) === token);
      if (!key) {
        const err = new Error('Decoding Firebase ID token failed');
        err.code = 'auth/argument-error';
        throw err;
      }
      const u = USERS[key];
      return { uid: u.uid, email: u.email, name: u.name };
    },
    async getUserByEmail(email) {
      const u = Object.values(USERS).find((x) => x.email === email);
      if (!u) {
        const err = new Error('There is no user record corresponding to the provided identifier.');
        err.code = 'auth/user-not-found';
        throw err;
      }
      return { uid: u.uid, email: u.email, displayName: u.name };
    },
  };
}

// Fake Frankfurter v1. rates: { 'JPY_MYR': 0.03 }. Records every URL.
export function fakeFrankfurter({ rates = { JPY_MYR: 0.03 }, latestDate = '2026-11-05' } = {}) {
  const calls = [];
  const state = { down: false };
  const currencies = { EUR: 'Euro', JPY: 'Japanese Yen', MYR: 'Malaysian Ringgit', THB: 'Thai Baht', USD: 'United States Dollar' };

  async function fetchFn(url) {
    calls.push(url);
    if (state.down) throw new TypeError('fetch failed');

    const u = new URL(url);
    const last = u.pathname.split('/').pop();
    const json = (status, body) => ({ ok: status === 200, status, json: async () => body });

    if (last === 'currencies') return json(200, currencies);

    const base = u.searchParams.get('base');
    const to = u.searchParams.get('symbols');
    const rate = rates[`${base}_${to}`];
    if (rate === undefined) return json(404, { message: 'not found' });

    // Weekend dates return the previous Friday, like the real service.
    let date = last === 'latest' ? latestDate : last;
    const day = new Date(`${date}T00:00:00Z`).getUTCDay();
    if (day === 6 || day === 0) {
      const back = day === 6 ? 1 : 2;
      date = new Date(new Date(`${date}T00:00:00Z`).getTime() - back * 86400000).toISOString().slice(0, 10);
    }
    return json(200, { amount: 1.0, base, date, rates: { [to]: rate } });
  }

  return { fetchFn, calls, state };
}

// Creates the Kyoto trip with the four members and no expenses.
export function seedKyoto(db, { tripId = 'kyoto', budgetCents = 650000 } = {}) {
  const members = [USERS.maya, USERS.liam, USERS.sofia, USERS.raja];
  db._set(`trips/${tripId}`, {
    name: 'Kyoto in Autumn',
    destination: 'Kyoto, Japan',
    startDate: '2026-11-05',
    endDate: '2026-11-12',
    budgetCents,
    baseCurrency: 'MYR',
    createdBy: USERS.maya.uid,
    memberIds: members.map((m) => m.uid),
    totalSpentCents: 0,
    percentUsed: 0,
    alert80Sent: false,
    alert100Sent: false,
    createdAt: NOW,
  });
  for (const m of members) {
    db._set(`trips/${tripId}/members/${m.uid}`, {
      name: m.name,
      email: m.email,
      role: m.uid === USERS.maya.uid ? 'owner' : 'member',
      joinedAt: NOW,
    });
    db._set(`users/${m.uid}`, { name: m.name, email: m.email, createdAt: NOW });
  }
  db._set(`users/${USERS.zara.uid}`, { name: 'Zara', email: USERS.zara.email, createdAt: NOW });
  return tripId;
}

export function newDb() {
  return new FakeFirestore();
}

// The four expenses of the worked example (spec 7.5), as API request bodies.
export const WORKED_EXAMPLE = [
  {
    as: 'maya',
    body: { name: 'Machiya townhouse', category: 'Lodging', currency: 'JPY', originalAmountCents: 6000000, paidBy: USERS.maya.uid, splitType: 'equal' },
  },
  {
    as: 'liam',
    body: { name: 'Dinner', category: 'Food', currency: 'JPY', originalAmountCents: 3000000, paidBy: USERS.liam.uid, splitType: 'equal' },
  },
  {
    as: 'sofia',
    body: {
      name: 'Kimono rental', category: 'Activities', currency: 'JPY', originalAmountCents: 1200000,
      paidBy: USERS.sofia.uid, splitType: 'selected', selectedMembers: [USERS.sofia.uid, USERS.raja.uid],
    },
  },
  {
    as: 'raja',
    body: { name: 'Ramen lunch', category: 'Food', currency: 'JPY', originalAmountCents: 600000, paidBy: USERS.raja.uid, splitType: 'equal' },
  },
];
