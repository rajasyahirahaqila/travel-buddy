// Creates the worked-example trip "Kyoto in Autumn" (spec 7.5) in the real
// Firebase project, for acceptance test TC2.
//
//   cd api && npm run seed
//
// It creates (or reuses) four Firebase Auth accounts, their users/{uid}
// profiles, the trip with its members, and the four JPY expenses at a fixed
// 1 JPY = 0.03 MYR. Running it again replaces the trip. Log in to the app as
// any of the four accounts and open Settle Up to see:
//   Raja -> Maya RM 720.00, Sofia -> Maya RM 360.00, Sofia -> Liam RM 180.00
import 'dotenv/config';
import { initFirebase } from '../src/firebase.js';
import { createExpenseOps } from '../src/services/expenseOps.js';

const TRIP_ID = 'seed-kyoto-in-autumn';
const PASSWORD = process.env.SEED_PASSWORD || 'TravelBuddy123';
const RATE_DATE = '2026-11-05';

const PEOPLE = [
  { key: 'maya', name: 'Maya', email: 'maya.seed@example.com' },
  { key: 'liam', name: 'Liam', email: 'liam.seed@example.com' },
  { key: 'sofia', name: 'Sofia', email: 'sofia.seed@example.com' },
  { key: 'raja', name: 'Raja', email: 'raja.seed@example.com' },
];

const EXPENSES = [
  { by: 'maya', name: 'Machiya townhouse', category: 'Lodging', yen: 60000, splitType: 'equal' },
  { by: 'liam', name: 'Dinner', category: 'Food', yen: 30000, splitType: 'equal' },
  { by: 'sofia', name: 'Kimono rental', category: 'Activities', yen: 12000, splitType: 'selected', selected: ['sofia', 'raja'] },
  { by: 'raja', name: 'Ramen lunch', category: 'Food', yen: 6000, splitType: 'equal' },
];

async function ensureUser(auth, db, serverTimestamp, person) {
  let user;
  try {
    user = await auth.getUserByEmail(person.email);
    await auth.updateUser(user.uid, { password: PASSWORD, displayName: person.name });
  } catch (err) {
    if (err?.code !== 'auth/user-not-found') throw err;
    user = await auth.createUser({ email: person.email, password: PASSWORD, displayName: person.name });
  }
  const userRef = db.collection('users').doc(user.uid);
  await db.recursiveDelete(userRef.collection('alerts'));
  await userRef.set({ name: person.name, email: person.email, phone: '', createdAt: serverTimestamp() });
  return user.uid;
}

async function main() {
  const { db, auth, serverTimestamp } = initFirebase();

  const uid = {};
  for (const p of PEOPLE) {
    uid[p.key] = await ensureUser(auth, db, serverTimestamp, p);
    console.log(`user ${p.name.padEnd(6)} ${p.email}  uid=${uid[p.key]}`);
  }

  const tripRef = db.collection('trips').doc(TRIP_ID);
  await db.recursiveDelete(tripRef);

  const memberIds = PEOPLE.map((p) => uid[p.key]);
  const trip = {
    name: 'Kyoto in Autumn',
    destination: 'Kyoto, Japan',
    startDate: '2026-11-05',
    endDate: '2026-11-12',
    budgetCents: 650000,
    baseCurrency: 'MYR',
    description: 'Worked example from the ITT632 report (seed data).',
    cover: 'city',
    coverImageUrl: '',
    createdBy: uid.maya,
    memberIds,
    totalSpentCents: 0,
    percentUsed: 0,
    alert80Sent: false,
    alert100Sent: false,
    createdAt: serverTimestamp(),
  };
  const batch = db.batch();
  batch.set(tripRef, trip);
  for (const p of PEOPLE) {
    batch.set(tripRef.collection('members').doc(uid[p.key]), {
      name: p.name,
      email: p.email,
      role: p.key === 'maya' ? 'owner' : 'member',
      joinedAt: serverTimestamp(),
    });
  }
  await batch.commit();

  // Same code path as the API, with the fixed test rate instead of Frankfurter.
  const fixedRate = {
    async getRate(from, to) {
      return { from, to, date: RATE_DATE, rate: from === to ? 1 : 0.03, stale: false };
    },
  };
  const ops = createExpenseOps({ db, serverTimestamp, currency: fixedRate });

  let budget;
  for (const e of EXPENSES) {
    const result = await ops.create({
      tripId: TRIP_ID,
      trip: { id: TRIP_ID, ...trip },
      user: { uid: uid[e.by], email: '', name: e.by },
      body: {
        name: e.name,
        category: e.category,
        currency: 'JPY',
        originalAmountCents: e.yen * 100,
        paidBy: uid[e.by],
        splitType: e.splitType,
        selectedMembers: e.selected?.map((k) => uid[k]),
        expenseDate: RATE_DATE,
      },
    });
    budget = result.budget;
    console.log(`expense ${e.name.padEnd(18)} RM ${(result.expense.amountCents / 100).toFixed(2)}`);
  }

  console.log(`\ntrip ${TRIP_ID}: totalSpentCents=${budget.totalSpentCents} percentUsed=${budget.percentUsed}`);
  console.log(`password for all four accounts: ${PASSWORD}`);
}

main().then(
  () => process.exit(0),
  (err) => {
    console.error(err);
    process.exit(1);
  },
);
