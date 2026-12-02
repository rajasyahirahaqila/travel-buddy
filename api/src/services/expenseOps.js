// Add, edit and delete expenses. Each change runs the budget transaction
// (spec 7.4): the expense, the trip totals and any alerts are written
// together, so they can never disagree.
import { ApiError, badRequest, forbidden, notFound } from '../errors.js';
import { isValidDateString, todayString, formatMoney, toIso } from '../util.js';
import { computeSplits, SPLIT_TYPES } from './split.js';
import { applyBudgetChange, budgetAlertText } from './budget.js';
import { convertCents, normalizeCurrency } from './currency.js';

const MAX_TEXT = 200;
const MAX_NOTES = 1000;

function optionalString(value, field, max) {
  if (value === undefined || value === null || value === '') return '';
  if (typeof value !== 'string') throw badRequest('VALIDATION_ERROR', `${field} must be text.`);
  const trimmed = value.trim();
  if (trimmed.length > max) {
    throw badRequest('VALIDATION_ERROR', `${field} must be at most ${max} characters.`);
  }
  return trimmed;
}

// Checks the request body and returns a clean copy.
export function validateExpenseBody(body, today) {
  if (!body || typeof body !== 'object') {
    throw badRequest('VALIDATION_ERROR', 'Request body must be a JSON object.');
  }

  const name = optionalString(body.name, 'name', MAX_TEXT);
  if (!name) throw badRequest('VALIDATION_ERROR', 'name is required.');

  const category = optionalString(body.category, 'category', 50);
  if (!category) throw badRequest('VALIDATION_ERROR', 'category is required.');

  const notes = optionalString(body.notes, 'notes', MAX_NOTES);

  const currency = normalizeCurrency(body.currency);
  if (!currency) throw badRequest('VALIDATION_ERROR', 'currency is required.');

  const { originalAmountCents } = body;
  if (!Number.isInteger(originalAmountCents) || originalAmountCents <= 0) {
    throw badRequest('VALIDATION_ERROR', 'originalAmountCents must be a positive whole number.');
  }
  if (originalAmountCents > 100_000_000_000) {
    throw badRequest('VALIDATION_ERROR', 'originalAmountCents is too large.');
  }

  if (typeof body.paidBy !== 'string' || !body.paidBy) {
    throw badRequest('VALIDATION_ERROR', 'paidBy is required.');
  }

  if (!SPLIT_TYPES.includes(body.splitType)) {
    throw badRequest('INVALID_SPLIT_TYPE', `splitType must be one of: ${SPLIT_TYPES.join(', ')}.`);
  }

  let receiptUrl = '';
  if (body.receiptUrl) {
    if (typeof body.receiptUrl !== 'string' || !/^https:\/\/\S+$/.test(body.receiptUrl)) {
      throw badRequest('VALIDATION_ERROR', 'receiptUrl must be an https URL.');
    }
    receiptUrl = body.receiptUrl;
  }

  const expenseDate = body.expenseDate ?? today;
  if (!isValidDateString(expenseDate)) {
    throw badRequest('VALIDATION_ERROR', 'expenseDate must be a valid date in YYYY-MM-DD format.');
  }

  return {
    name,
    category,
    notes,
    currency,
    originalAmountCents,
    paidBy: body.paidBy,
    splitType: body.splitType,
    selectedMembers: body.selectedMembers,
    customSplits: body.customSplits,
    receiptUrl,
    expenseDate,
  };
}

export function createExpenseOps({ db, serverTimestamp, currency, now = () => new Date() }) {
  const tripRefOf = (tripId) => db.collection('trips').doc(tripId);
  const alertRefOf = (uid) => db.collection('users').doc(uid).collection('alerts').doc();

  function writeBudgetAlerts(tx, trip, tripId, budget) {
    if (!budget.alertCreated) return;
    const { title, body } = budgetAlertText(
      trip,
      budget.alertCreated,
      budget.totalSpentCents,
      budget.percentUsed,
    );
    for (const uid of trip.memberIds) {
      tx.set(alertRefOf(uid), {
        tripId,
        type: budget.alertCreated,
        title,
        body,
        isRead: false,
        createdAt: serverTimestamp(),
      });
    }
  }

  function budgetResponse(trip, budget) {
    return {
      baseCurrency: trip.baseCurrency,
      budgetCents: trip.budgetCents,
      totalSpentCents: budget.totalSpentCents,
      percentUsed: budget.percentUsed,
      alertCreated: budget.alertCreated,
    };
  }

  function tripUpdate(budget) {
    return {
      totalSpentCents: budget.totalSpentCents,
      percentUsed: budget.percentUsed,
      alert80Sent: budget.alert80Sent,
      alert100Sent: budget.alert100Sent,
    };
  }

  async function rateFor(input, baseCurrency) {
    const r = await currency.getRate(input.currency, baseCurrency, input.expenseDate);
    return { exchangeRate: r.rate, rateDate: r.date, rateStale: r.stale };
  }

  function amountFrom(input, rateInfo) {
    const amountCents = convertCents(input.originalAmountCents, rateInfo.exchangeRate);
    if (amountCents <= 0) {
      throw badRequest('AMOUNT_TOO_SMALL', 'The converted amount is less than one cent.');
    }
    return amountCents;
  }

  // POST /api/trips/:tripId/expenses
  async function create({ tripId, trip, body, user }) {
    const input = validateExpenseBody(body, todayString(now()));
    const rateInfo = await rateFor(input, trip.baseCurrency);
    const amountCents = amountFrom(input, rateInfo);

    const tripRef = tripRefOf(tripId);
    const expenseRef = tripRef.collection('expenses').doc();
    const nowIso = now().toISOString();

    return db.runTransaction(async (tx) => {
      // All reads first.
      const tripSnap = await tx.get(tripRef);
      const creatorSnap = await tx.get(tripRef.collection('members').doc(user.uid));
      if (!tripSnap.exists) throw notFound('TRIP_NOT_FOUND', 'This trip no longer exists.');
      const t = { id: tripId, ...tripSnap.data() };

      if (!t.memberIds.includes(user.uid)) {
        throw forbidden('NOT_A_MEMBER', 'You are not a member of this trip.');
      }
      if (t.baseCurrency !== trip.baseCurrency) {
        throw new ApiError(409, 'BASE_CURRENCY_CHANGED', 'The trip currency changed. Please try again.');
      }
      if (!t.memberIds.includes(input.paidBy)) {
        throw badRequest('INVALID_MEMBER', 'The person who paid must be a member of this trip.');
      }

      const splits = computeSplits({ ...input, amountCents, memberIds: t.memberIds });
      const budget = applyBudgetChange(t, 0, amountCents);

      const data = {
        name: input.name,
        category: input.category,
        notes: input.notes,
        paidBy: input.paidBy,
        currency: input.currency,
        originalAmountCents: input.originalAmountCents,
        exchangeRate: rateInfo.exchangeRate,
        rateDate: rateInfo.rateDate,
        rateStale: rateInfo.rateStale,
        amountCents,
        splitType: input.splitType,
        splits,
        receiptUrl: input.receiptUrl,
        expenseDate: input.expenseDate,
        createdBy: user.uid,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      };

      tx.set(expenseRef, data);
      tx.update(tripRef, tripUpdate(budget));
      writeBudgetAlerts(tx, t, tripId, budget);

      // Let everyone else know a new expense was added.
      const creatorName = (creatorSnap.exists && creatorSnap.data().name) || user.name || 'A member';
      for (const uid of t.memberIds) {
        if (uid === user.uid) continue;
        tx.set(alertRefOf(uid), {
          tripId,
          type: 'new_expense',
          title: `New expense in ${t.name}`,
          body: `${creatorName} added "${input.name}" (${formatMoney(t.baseCurrency, amountCents)})`,
          isRead: false,
          createdAt: serverTimestamp(),
        });
      }

      return {
        expense: { id: expenseRef.id, ...data, createdAt: nowIso, updatedAt: nowIso },
        budget: budgetResponse(t, budget),
      };
    });
  }

  function assertCanChange(trip, expense, user) {
    if (expense.createdBy !== user.uid && trip.createdBy !== user.uid) {
      throw forbidden('NOT_ALLOWED', 'Only the person who added this expense or the trip owner can change it.');
    }
  }

  // PUT /api/trips/:tripId/expenses/:expenseId
  async function update({ tripId, trip, expenseId, body, user }) {
    const input = validateExpenseBody(body, todayString(now()));
    const tripRef = tripRefOf(tripId);
    const expenseRef = tripRef.collection('expenses').doc(expenseId);

    const before = await expenseRef.get();
    if (!before.exists) throw notFound('EXPENSE_NOT_FOUND', 'This expense no longer exists.');
    const old = before.data();
    assertCanChange(trip, old, user);

    // Keep the original rate if the amount, currency and date did not change,
    // so editing the name or split does not silently change the total.
    const sameMoney =
      old.currency === input.currency &&
      old.originalAmountCents === input.originalAmountCents &&
      old.expenseDate === input.expenseDate &&
      typeof old.exchangeRate === 'number';
    const rateInfo = sameMoney
      ? { exchangeRate: old.exchangeRate, rateDate: old.rateDate, rateStale: Boolean(old.rateStale) }
      : await rateFor(input, trip.baseCurrency);
    const amountCents = amountFrom(input, rateInfo);
    const nowIso = now().toISOString();

    return db.runTransaction(async (tx) => {
      const tripSnap = await tx.get(tripRef);
      const expSnap = await tx.get(expenseRef);
      if (!tripSnap.exists) throw notFound('TRIP_NOT_FOUND', 'This trip no longer exists.');
      if (!expSnap.exists) throw notFound('EXPENSE_NOT_FOUND', 'This expense no longer exists.');
      const t = { id: tripId, ...tripSnap.data() };
      const current = expSnap.data();

      if (!t.memberIds.includes(user.uid)) {
        throw forbidden('NOT_A_MEMBER', 'You are not a member of this trip.');
      }
      assertCanChange(t, current, user);
      if (t.baseCurrency !== trip.baseCurrency) {
        throw new ApiError(409, 'BASE_CURRENCY_CHANGED', 'The trip currency changed. Please try again.');
      }
      // A payer who has since left the trip may stay on their old expense.
      if (!t.memberIds.includes(input.paidBy) && input.paidBy !== current.paidBy) {
        throw badRequest('INVALID_MEMBER', 'The person who paid must be a member of this trip.');
      }

      const splits = computeSplits({ ...input, amountCents, memberIds: t.memberIds });
      const budget = applyBudgetChange(t, current.amountCents ?? 0, amountCents);

      const data = {
        name: input.name,
        category: input.category,
        notes: input.notes,
        paidBy: input.paidBy,
        currency: input.currency,
        originalAmountCents: input.originalAmountCents,
        exchangeRate: rateInfo.exchangeRate,
        rateDate: rateInfo.rateDate,
        rateStale: rateInfo.rateStale,
        amountCents,
        splitType: input.splitType,
        splits,
        receiptUrl: input.receiptUrl,
        expenseDate: input.expenseDate,
        createdBy: current.createdBy,
        createdAt: current.createdAt ?? serverTimestamp(),
        updatedAt: serverTimestamp(),
      };

      tx.set(expenseRef, data);
      tx.update(tripRef, tripUpdate(budget));
      writeBudgetAlerts(tx, t, tripId, budget);

      return {
        expense: { id: expenseId, ...data, createdAt: toIso(current.createdAt) ?? nowIso, updatedAt: nowIso },
        budget: budgetResponse(t, budget),
      };
    });
  }

  // DELETE /api/trips/:tripId/expenses/:expenseId
  async function remove({ tripId, expenseId, user }) {
    const tripRef = tripRefOf(tripId);
    const expenseRef = tripRef.collection('expenses').doc(expenseId);

    return db.runTransaction(async (tx) => {
      const tripSnap = await tx.get(tripRef);
      const expSnap = await tx.get(expenseRef);
      if (!tripSnap.exists) throw notFound('TRIP_NOT_FOUND', 'This trip no longer exists.');
      if (!expSnap.exists) throw notFound('EXPENSE_NOT_FOUND', 'This expense no longer exists.');
      const t = { id: tripId, ...tripSnap.data() };
      const current = expSnap.data();

      if (!t.memberIds.includes(user.uid)) {
        throw forbidden('NOT_A_MEMBER', 'You are not a member of this trip.');
      }
      assertCanChange(t, current, user);

      const budget = applyBudgetChange(t, current.amountCents ?? 0, 0);
      tx.delete(expenseRef);
      tx.update(tripRef, tripUpdate(budget));
      writeBudgetAlerts(tx, t, tripId, budget);

      return { budget: budgetResponse(t, budget) };
    });
  }

  return { create, update, remove };
}
