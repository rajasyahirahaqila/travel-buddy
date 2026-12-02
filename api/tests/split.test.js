import { equalSplit, computeSplits } from '../src/services/split.js';

const sum = (splits) => Object.values(splits).reduce((a, b) => a + b, 0);
const members = ['uid_c', 'uid_a', 'uid_b'];

describe('equal split', () => {
  test('worked example: 180000 among 4 is 45000 each', () => {
    const splits = equalSplit(180000, ['m', 'l', 's', 'r'], 'm');
    expect(splits).toEqual({ m: 45000, l: 45000, s: 45000, r: 45000 });
  });

  test('remainder goes to the payer first, then ascending UID', () => {
    // 100 / 3 = 33 r1 -> payer uid_c gets the extra cent
    expect(equalSplit(100, members, 'uid_c')).toEqual({ uid_c: 34, uid_a: 33, uid_b: 33 });
    // 101 / 3 = 33 r2 -> payer, then lowest other UID
    expect(equalSplit(101, members, 'uid_c')).toEqual({ uid_c: 34, uid_a: 34, uid_b: 33 });
  });

  test('payer not a participant: remainder goes in ascending UID order', () => {
    expect(equalSplit(101, members, 'uid_z')).toEqual({ uid_a: 34, uid_b: 34, uid_c: 33 });
  });

  test('sum always equals the amount', () => {
    for (let amount = 0; amount < 500; amount += 7) {
      for (let n = 1; n <= 7; n += 1) {
        const people = Array.from({ length: n }, (_, i) => `u${i}`);
        expect(sum(equalSplit(amount, people, 'u3'))).toBe(amount);
      }
    }
  });
});

describe('computeSplits', () => {
  const base = { amountCents: 36000, paidBy: 'uid_a', memberIds: members };

  test('selected: only chosen members share', () => {
    const splits = computeSplits({ ...base, splitType: 'selected', selectedMembers: ['uid_a', 'uid_b'] });
    expect(splits).toEqual({ uid_a: 18000, uid_b: 18000 });
  });

  test('selected: rejects empty and non-members', () => {
    expect(() => computeSplits({ ...base, splitType: 'selected', selectedMembers: [] })).toThrow(
      expect.objectContaining({ status: 400, code: 'INVALID_SPLIT' }),
    );
    expect(() => computeSplits({ ...base, splitType: 'selected', selectedMembers: ['uid_x'] })).toThrow(
      expect.objectContaining({ status: 400, code: 'INVALID_MEMBER' }),
    );
  });

  test('custom: accepted when the sum matches, zero entries dropped', () => {
    const splits = computeSplits({
      ...base,
      splitType: 'custom',
      customSplits: { uid_a: 20000, uid_b: 16000, uid_c: 0 },
    });
    expect(splits).toEqual({ uid_a: 20000, uid_b: 16000 });
  });

  test('custom: SPLIT_MISMATCH when the sum is wrong', () => {
    expect(() =>
      computeSplits({ ...base, splitType: 'custom', customSplits: { uid_a: 20000, uid_b: 15999 } }),
    ).toThrow(expect.objectContaining({ status: 400, code: 'SPLIT_MISMATCH' }));
  });

  test('custom: rejects fractions, negatives and non-members', () => {
    expect(() => computeSplits({ ...base, splitType: 'custom', customSplits: { uid_a: 35999.5, uid_b: 0.5 } }))
      .toThrow(expect.objectContaining({ code: 'INVALID_SPLIT' }));
    expect(() => computeSplits({ ...base, splitType: 'custom', customSplits: { uid_a: 37000, uid_b: -1000 } }))
      .toThrow(expect.objectContaining({ code: 'INVALID_SPLIT' }));
    expect(() => computeSplits({ ...base, splitType: 'custom', customSplits: { uid_x: 36000 } }))
      .toThrow(expect.objectContaining({ code: 'INVALID_MEMBER' }));
  });

  test('unknown split type', () => {
    expect(() => computeSplits({ ...base, splitType: 'weird' })).toThrow(
      expect.objectContaining({ code: 'INVALID_SPLIT_TYPE' }),
    );
  });
});
