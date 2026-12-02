import { settle } from '../src/services/settle.js';
import { equalSplit } from '../src/services/split.js';

const names = { maya: 'Maya', liam: 'Liam', sofia: 'Sofia', raja: 'Raja' };
const nameOf = (uid) => names[uid] ?? uid;
const all = ['maya', 'liam', 'sofia', 'raja'];

// Spec 7.5 worked example, already converted to MYR cents.
const workedExample = [
  { paidBy: 'maya', amountCents: 180000, splits: equalSplit(180000, all, 'maya') },
  { paidBy: 'liam', amountCents: 90000, splits: equalSplit(90000, all, 'liam') },
  { paidBy: 'sofia', amountCents: 36000, splits: equalSplit(36000, ['sofia', 'raja'], 'sofia') },
  { paidBy: 'raja', amountCents: 18000, splits: equalSplit(18000, all, 'raja') },
];

test('worked example balances and payments', () => {
  const { balances, payments } = settle(workedExample, { memberIds: all, nameOf });

  const byUid = Object.fromEntries(balances.map((b) => [b.uid, b]));
  expect(byUid.maya).toMatchObject({ paidCents: 180000, shareCents: 72000, balanceCents: 108000 });
  expect(byUid.liam).toMatchObject({ paidCents: 90000, shareCents: 72000, balanceCents: 18000 });
  expect(byUid.sofia).toMatchObject({ paidCents: 36000, shareCents: 90000, balanceCents: -54000 });
  expect(byUid.raja).toMatchObject({ paidCents: 18000, shareCents: 90000, balanceCents: -72000 });

  // Sorted by name.
  expect(balances.map((b) => b.name)).toEqual(['Liam', 'Maya', 'Raja', 'Sofia']);

  expect(payments).toEqual([
    { from: 'raja', fromName: 'Raja', to: 'maya', toName: 'Maya', amountCents: 72000 },
    { from: 'sofia', fromName: 'Sofia', to: 'maya', toName: 'Maya', amountCents: 36000 },
    { from: 'sofia', fromName: 'Sofia', to: 'liam', toName: 'Liam', amountCents: 18000 },
  ]);
});

test('ties are broken by lower UID', () => {
  const expenses = [{ paidBy: 'a', amountCents: 300, splits: { a: 100, b: 100, c: 100 } }];
  const { payments } = settle(expenses);
  expect(payments.map((p) => [p.from, p.to, p.amountCents])).toEqual([
    ['b', 'a', 100],
    ['c', 'a', 100],
  ]);
});

test('removed members still count; members with nothing show a zero balance', () => {
  const expenses = [{ paidBy: 'gone', amountCents: 1000, splits: { gone: 500, maya: 500 } }];
  const { balances, payments } = settle(expenses, { memberIds: ['maya', 'liam'], nameOf });
  expect(balances.find((b) => b.uid === 'liam').balanceCents).toBe(0);
  expect(balances.find((b) => b.uid === 'gone').balanceCents).toBe(500);
  expect(payments).toEqual([{ from: 'maya', fromName: 'Maya', to: 'gone', toName: 'gone', amountCents: 500 }]);
});

test('no expenses, no payments', () => {
  expect(settle([], { memberIds: all, nameOf }).payments).toEqual([]);
});

test('all balances reach zero for random data', () => {
  const people = ['p1', 'p2', 'p3', 'p4', 'p5'];
  let seed = 42;
  const rand = (n) => {
    seed = (seed * 16807) % 2147483647;
    return seed % n;
  };
  const expenses = Array.from({ length: 30 }, () => {
    const amount = 1 + rand(100000);
    const payer = people[rand(5)];
    const sharers = people.filter(() => rand(2) === 0);
    const who = sharers.length ? sharers : [payer];
    return { paidBy: payer, amountCents: amount, splits: equalSplit(amount, who, payer) };
  });
  const { balances, payments } = settle(expenses);
  const remaining = Object.fromEntries(balances.map((b) => [b.uid, b.balanceCents]));
  for (const p of payments) {
    remaining[p.from] += p.amountCents;
    remaining[p.to] -= p.amountCents;
  }
  expect(Object.values(remaining).every((v) => v === 0)).toBe(true);
  expect(payments.length).toBeLessThan(people.length);
});
