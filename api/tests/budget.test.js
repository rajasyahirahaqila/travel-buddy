import { applyBudgetChange, budgetAlertText, percentOf, round1 } from '../src/services/budget.js';

const trip = (over = {}) => ({
  name: 'Kyoto in Autumn',
  baseCurrency: 'MYR',
  budgetCents: 650000,
  totalSpentCents: 0,
  alert80Sent: false,
  alert100Sent: false,
  ...over,
});

test('round1 and percentOf', () => {
  expect(round1(49.846)).toBe(49.8);
  expect(percentOf(324000, 650000)).toBe(49.8);
  expect(percentOf(534000, 650000)).toBe(82.2);
  expect(percentOf(100, 0)).toBe(0);
});

test('below 80%: no alert', () => {
  const r = applyBudgetChange(trip(), 0, 324000);
  expect(r).toEqual({ totalSpentCents: 324000, percentUsed: 49.8, alert80Sent: false, alert100Sent: false, alertCreated: null });
});

test('crossing 80% creates budget_80 once', () => {
  const first = applyBudgetChange(trip({ totalSpentCents: 324000 }), 0, 210000);
  expect(first).toMatchObject({ totalSpentCents: 534000, percentUsed: 82.2, alertCreated: 'budget_80', alert80Sent: true });

  const second = applyBudgetChange(trip({ totalSpentCents: 534000, alert80Sent: true }), 0, 1000);
  expect(second.alertCreated).toBeNull();
  expect(second.alert80Sent).toBe(true);
});

test('crossing 100% creates budget_100 and sets both flags', () => {
  const r = applyBudgetChange(trip({ totalSpentCents: 534000, alert80Sent: true }), 0, 200000);
  expect(r).toMatchObject({ alertCreated: 'budget_100', alert80Sent: true, alert100Sent: true });
});

test('jumping straight past 100% sends only budget_100', () => {
  const r = applyBudgetChange(trip(), 0, 700000);
  expect(r.alertCreated).toBe('budget_100');
  expect(r.alert80Sent).toBe(true);
});

test('dropping below thresholds resets the flags', () => {
  const r = applyBudgetChange(trip({ totalSpentCents: 700000, alert80Sent: true, alert100Sent: true }), 200000, 0);
  expect(r).toMatchObject({ totalSpentCents: 500000, alert80Sent: false, alert100Sent: false, alertCreated: null });

  const mid = applyBudgetChange(trip({ totalSpentCents: 700000, alert80Sent: true, alert100Sent: true }), 100000, 0);
  expect(mid).toMatchObject({ percentUsed: 92.3, alert80Sent: true, alert100Sent: false, alertCreated: null });
});

test('zero budget never alerts', () => {
  const r = applyBudgetChange(trip({ budgetCents: 0 }), 0, 999999);
  expect(r).toMatchObject({ percentUsed: 0, alertCreated: null });
});

test('alert text matches the report', () => {
  expect(budgetAlertText(trip(), 'budget_80', 534000, 82.2).body).toBe(
    'Kyoto in Autumn: 82% of your RM 6,500 budget has been used',
  );
  expect(budgetAlertText(trip(), 'budget_100', 700050, 107.7).body).toBe(
    'Kyoto in Autumn is over budget: RM 7,000.50 of RM 6,500',
  );
});
