// Expense splitting (spec 7.2). Pure functions, no Firestore.
import { ApiError, badRequest } from '../errors.js';
import { compareUid } from '../util.js';

export const SPLIT_TYPES = ['equal', 'selected', 'custom'];

function assertSum(splits, amountCents) {
  const sum = Object.values(splits).reduce((a, b) => a + b, 0);
  if (sum !== amountCents) {
    // Should be impossible; guards against a bug ever saving wrong totals.
    throw new Error(`Split sum ${sum} does not equal amount ${amountCents}`);
  }
}

// Divides amountCents equally. Leftover cents go 1 each, starting with
// paidBy if they are a participant, then the others in ascending UID order.
export function equalSplit(amountCents, participants, paidBy) {
  if (!Number.isInteger(amountCents) || amountCents < 0) {
    throw new Error('amountCents must be a non-negative integer');
  }
  const unique = [...new Set(participants)];
  if (unique.length === 0) {
    throw badRequest('NO_PARTICIPANTS', 'At least one member must share this expense.');
  }

  const n = unique.length;
  const base = Math.floor(amountCents / n);
  let remainder = amountCents - base * n;

  const splits = {};
  for (const uid of unique) splits[uid] = base;

  const sorted = [...unique].sort(compareUid);
  const order = unique.includes(paidBy)
    ? [paidBy, ...sorted.filter((uid) => uid !== paidBy)]
    : sorted;

  for (let i = 0; remainder > 0; i += 1, remainder -= 1) {
    splits[order[i]] += 1;
  }

  assertSum(splits, amountCents);
  return splits;
}

// Returns the splits map { uid: cents } for an expense, or throws a 400.
export function computeSplits({
  splitType,
  amountCents,
  paidBy,
  memberIds,
  selectedMembers,
  customSplits,
}) {
  const members = new Set(memberIds);

  if (splitType === 'equal') {
    return equalSplit(amountCents, memberIds, paidBy);
  }

  if (splitType === 'selected') {
    if (!Array.isArray(selectedMembers) || selectedMembers.length === 0) {
      throw badRequest('INVALID_SPLIT', 'Select at least one member to share this expense.');
    }
    for (const uid of selectedMembers) {
      if (typeof uid !== 'string' || !members.has(uid)) {
        throw badRequest('INVALID_MEMBER', 'Every selected person must be a member of this trip.');
      }
    }
    return equalSplit(amountCents, selectedMembers, paidBy);
  }

  if (splitType === 'custom') {
    if (!customSplits || typeof customSplits !== 'object' || Array.isArray(customSplits)) {
      throw badRequest('INVALID_SPLIT', 'customSplits must be an object of { uid: cents }.');
    }
    const splits = {};
    let sum = 0;
    for (const [uid, cents] of Object.entries(customSplits)) {
      if (!members.has(uid)) {
        throw badRequest('INVALID_MEMBER', 'Every person in a custom split must be a member of this trip.');
      }
      if (!Number.isInteger(cents) || cents < 0) {
        throw badRequest('INVALID_SPLIT', 'Custom split amounts must be whole, non-negative cents.');
      }
      sum += cents;
      if (cents > 0) splits[uid] = cents;
    }
    if (sum !== amountCents) {
      throw new ApiError(
        400,
        'SPLIT_MISMATCH',
        `Custom amounts add up to ${(sum / 100).toFixed(2)} but the expense is ${(amountCents / 100).toFixed(2)}.`,
      );
    }
    return splits;
  }

  throw badRequest('INVALID_SPLIT_TYPE', `splitType must be one of: ${SPLIT_TYPES.join(', ')}.`);
}
