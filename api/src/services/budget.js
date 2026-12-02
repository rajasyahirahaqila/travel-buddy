// Budget threshold logic (spec 7.4). Pure functions, no Firestore.
import { formatMoney } from '../util.js';

export const round1 = (x) => Math.round(x * 10) / 10;

export function percentOf(totalCents, budgetCents) {
  return budgetCents > 0 ? round1((totalCents / budgetCents) * 100) : 0;
}

// Works out the trip's new totals and whether a budget alert must be sent.
// trip: { totalSpentCents, budgetCents, alert80Sent, alert100Sent }
export function applyBudgetChange(trip, oldAmountCents, newAmountCents) {
  const totalSpentCents = (trip.totalSpentCents ?? 0) - oldAmountCents + newAmountCents;
  const percentUsed = percentOf(totalSpentCents, trip.budgetCents ?? 0);

  let alert80Sent = Boolean(trip.alert80Sent);
  let alert100Sent = Boolean(trip.alert100Sent);
  let alertCreated = null;

  if (percentUsed >= 100 && !alert100Sent) {
    alert100Sent = true;
    alert80Sent = true;
    alertCreated = 'budget_100';
  } else if (percentUsed >= 80 && !alert80Sent) {
    alert80Sent = true;
    alertCreated = 'budget_80';
  }

  // Reset so the alert can fire again if spending goes back up.
  if (percentUsed < 80) alert80Sent = false;
  if (percentUsed < 100) alert100Sent = false;

  return { totalSpentCents, percentUsed, alert80Sent, alert100Sent, alertCreated };
}

// Title and body for a budget alert document.
export function budgetAlertText(trip, type, totalSpentCents, percentUsed) {
  const currency = trip.baseCurrency ?? 'MYR';
  if (type === 'budget_100') {
    return {
      title: `Over budget: ${trip.name}`,
      body: `${trip.name} is over budget: ${formatMoney(currency, totalSpentCents)} of ${formatMoney(currency, trip.budgetCents)}`,
    };
  }
  return {
    title: `Budget alert: ${trip.name}`,
    body: `${trip.name}: ${Math.round(percentUsed)}% of your ${formatMoney(currency, trip.budgetCents)} budget has been used`,
  };
}
