import { createCurrencyService, convertCents } from '../src/services/currency.js';
import { fakeFrankfurter, newDb, now, serverTimestamp } from './helpers/fixtures.js';

function setup(opts) {
  const db = newDb();
  const ff = fakeFrankfurter(opts);
  const currency = createCurrencyService({ db, serverTimestamp, fetchFn: ff.fetchFn, baseUrl: 'https://ff.test/v1', now });
  return { db, ff, currency };
}

test('convertCents uses the rate on the x100 amount', () => {
  expect(convertCents(6000000, 0.03)).toBe(180000);
  expect(convertCents(3000000, 0.03)).toBe(90000);
  expect(convertCents(7000000, 0.03)).toBe(210000);
});

test('same currency: rate 1, no lookup', async () => {
  const { ff, currency } = setup();
  await expect(currency.getRate('MYR', 'myr', '2026-11-01')).resolves.toEqual({
    from: 'MYR', to: 'MYR', date: '2026-11-01', rate: 1, stale: false,
  });
  expect(ff.calls).toHaveLength(0);
});

test('today uses /latest and is then served from the cache', async () => {
  const { db, ff, currency } = setup();
  const r = await currency.getRate('JPY', 'MYR');
  expect(r).toEqual({ from: 'JPY', to: 'MYR', date: '2026-11-05', rate: 0.03, stale: false });
  expect(ff.calls).toEqual(['https://ff.test/v1/latest?base=JPY&symbols=MYR']);
  expect(db.read('rates/JPY_MYR_2026-11-05')).toMatchObject({ from: 'JPY', to: 'MYR', date: '2026-11-05', rate: 0.03 });

  await currency.getRate('JPY', 'MYR', '2026-11-05');
  expect(ff.calls).toHaveLength(1);
});

test('a weekend date stores the previous working day as the rate date', async () => {
  const { db, ff, currency } = setup();
  const r = await currency.getRate('JPY', 'MYR', '2026-11-01'); // Sunday
  expect(r.date).toBe('2026-10-30');
  expect(ff.calls[0]).toBe('https://ff.test/v1/2026-11-01?base=JPY&symbols=MYR');
  expect(db.read('rates/JPY_MYR_2026-11-01').date).toBe('2026-10-30');
  expect(db.read('rates/JPY_MYR_2026-10-30')).toBeDefined();
});

test('future dates are treated as today', async () => {
  const { ff, currency } = setup();
  await currency.getRate('JPY', 'MYR', '2027-01-01');
  expect(ff.calls[0]).toContain('/latest?');
});

test('unsupported currency -> 422', async () => {
  const { currency } = setup();
  await expect(currency.getRate('XYZ', 'MYR')).rejects.toMatchObject({ status: 422, code: 'UNSUPPORTED_CURRENCY' });
  await expect(currency.getRate('JP', 'MYR')).rejects.toMatchObject({ status: 422 });
});

test('invalid date -> 400', async () => {
  const { currency } = setup();
  await expect(currency.getRate('JPY', 'MYR', '2026-02-30')).rejects.toMatchObject({ status: 400, code: 'INVALID_DATE' });
});

test('Frankfurter down: most recent cached rate, marked stale', async () => {
  const { ff, currency } = setup();
  await currency.getRate('JPY', 'MYR', '2026-10-28');
  await currency.getRate('JPY', 'MYR', '2026-11-02');
  ff.state.down = true;
  const r = await currency.getRate('JPY', 'MYR', '2026-11-04');
  expect(r).toEqual({ from: 'JPY', to: 'MYR', date: '2026-11-02', rate: 0.03, stale: true });
});

test('Frankfurter down and nothing cached -> 503', async () => {
  const { ff, currency } = setup({ rates: { THB_MYR: 0.13 } });
  ff.state.down = true;
  await expect(currency.getRate('THB', 'MYR')).rejects.toMatchObject({ status: 503, code: 'RATE_UNAVAILABLE' });
});
