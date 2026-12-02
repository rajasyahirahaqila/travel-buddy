// Settlement (spec 7.3). Pure functions, no Firestore.
import { compareUid } from '../util.js';

// expenses: [{ paidBy, amountCents, splits: { uid: cents } }]
// options.memberIds: current members, so people with no expenses still show
// options.nameOf: uid -> display name
export function settle(expenses, { memberIds = [], nameOf = (uid) => uid } = {}) {
  const paid = new Map();
  const share = new Map();
  const add = (map, uid, cents) => map.set(uid, (map.get(uid) ?? 0) + cents);

  for (const e of expenses) {
    add(paid, e.paidBy, e.amountCents);
    for (const [uid, cents] of Object.entries(e.splits ?? {})) add(share, uid, cents);
  }

  // Every UID seen, including members who were later removed from the trip.
  const uids = new Set([...memberIds, ...paid.keys(), ...share.keys()]);

  const balances = [...uids].map((uid) => {
    const paidCents = paid.get(uid) ?? 0;
    const shareCents = share.get(uid) ?? 0;
    return {
      uid,
      name: nameOf(uid),
      paidCents,
      shareCents,
      balanceCents: paidCents - shareCents,
    };
  });

  const remaining = new Map(balances.map((b) => [b.uid, b.balanceCents]));
  const payments = [];

  // Biggest debtor pays biggest creditor until nobody owes anything.
  for (;;) {
    let debtor = null;
    let creditor = null;
    for (const [uid, bal] of remaining) {
      if (bal < 0) {
        const d = debtor === null ? 0 : remaining.get(debtor);
        if (debtor === null || bal < d || (bal === d && compareUid(uid, debtor) < 0)) debtor = uid;
      } else if (bal > 0) {
        const c = creditor === null ? 0 : remaining.get(creditor);
        if (creditor === null || bal > c || (bal === c && compareUid(uid, creditor) < 0)) creditor = uid;
      }
    }
    if (debtor === null || creditor === null) break;

    const amountCents = Math.min(-remaining.get(debtor), remaining.get(creditor));
    payments.push({
      from: debtor,
      fromName: nameOf(debtor),
      to: creditor,
      toName: nameOf(creditor),
      amountCents,
    });
    remaining.set(debtor, remaining.get(debtor) + amountCents);
    remaining.set(creditor, remaining.get(creditor) - amountCents);
  }

  balances.sort((a, b) => a.name.localeCompare(b.name) || compareUid(a.uid, b.uid));
  return { balances, payments };
}
