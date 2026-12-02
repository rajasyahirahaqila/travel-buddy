// Currency conversion with Frankfurter and a Firestore rate cache (spec 7.1).
//
// Frankfurter v1 (checked 2026-12-02):
//   GET {base}/latest?base=JPY&symbols=MYR
//   GET {base}/2026-11-07?base=JPY&symbols=MYR
//   -> 200 {"amount":1.0,"base":"JPY","date":"2026-11-06","rates":{"MYR":0.025637}}
//   Weekends and holidays return the previous working day (see "date").
//   Unknown currency or a future date -> 404 {"message":"not found"}.
//   GET {base}/currencies -> {"AUD":"Australian Dollar", ...}
//
// Because a 404 does not say *why*, currencies are checked against the
// supported list first, and future dates are clamped to today.
//
// The rate means: 1 unit of `from` = `rate` units of `to`, so
// amountCents (in `to`) = Math.round(originalAmountCents (in `from`) * rate).
import { ApiError, badRequest } from '../errors.js';
import { isValidDateString, todayString } from '../util.js';

export const DEFAULT_FRANKFURTER_URL = 'https://api.frankfurter.dev/v1';

// Currencies Frankfurter v1 supports (ECB reference rates). Used when the
// live /currencies list cannot be fetched.
export const FALLBACK_CURRENCIES = [
  'AUD', 'BGN', 'BRL', 'CAD', 'CHF', 'CNY', 'CZK', 'DKK', 'EUR', 'GBP',
  'HKD', 'HUF', 'IDR', 'ILS', 'INR', 'ISK', 'JPY', 'KRW', 'MXN', 'MYR',
  'NOK', 'NZD', 'PHP', 'PLN', 'RON', 'SEK', 'SGD', 'THB', 'TRY', 'USD',
  'ZAR',
];

const CURRENCY_RE = /^[A-Z]{3}$/;
const CURRENCIES_TTL_MS = 6 * 60 * 60 * 1000;

export function normalizeCurrency(code) {
  return typeof code === 'string' ? code.trim().toUpperCase() : '';
}

export function convertCents(originalAmountCents, rate) {
  return Math.round(originalAmountCents * rate);
}

export function createCurrencyService({
  db,
  serverTimestamp,
  fetchFn = globalThis.fetch,
  baseUrl = DEFAULT_FRANKFURTER_URL,
  timeoutMs = 5000,
  now = () => new Date(),
}) {
  const fallbackSet = new Set(FALLBACK_CURRENCIES);
  let liveSet = null;
  let liveFetchedAt = 0;

  async function fetchJson(url) {
    const res = await fetchFn(url, {
      headers: { Accept: 'application/json' },
      signal: AbortSignal.timeout(timeoutMs),
    });
    if (!res.ok) {
      const err = new Error(`Frankfurter returned HTTP ${res.status}`);
      err.httpStatus = res.status;
      throw err;
    }
    return res.json();
  }

  async function liveCurrencies() {
    if (liveSet && now().getTime() - liveFetchedAt < CURRENCIES_TTL_MS) return liveSet;
    try {
      const data = await fetchJson(`${baseUrl}/currencies`);
      liveSet = new Set(Object.keys(data));
      liveFetchedAt = now().getTime();
    } catch {
      // Keep whatever we had; the caller falls back to the fixed list.
    }
    return liveSet;
  }

  // Common currencies are answered from the fixed list without a network
  // call; anything else is checked against Frankfurter's live list.
  async function isSupported(code) {
    if (!CURRENCY_RE.test(code)) return false;
    if (fallbackSet.has(code)) return true;
    const live = await liveCurrencies();
    return live ? live.has(code) : false;
  }

  async function latestCachedRate(from, to) {
    const snap = await db
      .collection('rates')
      .where('from', '==', from)
      .where('to', '==', to)
      .get();
    let best = null;
    snap.docs.forEach((doc) => {
      const d = doc.data();
      if (typeof d.rate === 'number' && (!best || d.date > best.date)) best = d;
    });
    return best;
  }

  // Returns { from, to, date, rate, stale }.
  async function getRate(fromCode, toCode, date) {
    const from = normalizeCurrency(fromCode);
    const to = normalizeCurrency(toCode);
    const today = todayString(now());

    let requestDate = date ?? today;
    if (!isValidDateString(requestDate)) {
      throw badRequest('INVALID_DATE', 'date must be a valid date in YYYY-MM-DD format.');
    }
    if (requestDate > today) requestDate = today;

    for (const code of [from, to]) {
      if (!CURRENCY_RE.test(code)) {
        throw new ApiError(422, 'UNSUPPORTED_CURRENCY', `"${code}" is not a valid currency code.`);
      }
    }

    if (from === to) return { from, to, date: requestDate, rate: 1, stale: false };

    for (const code of [from, to]) {
      if (!(await isSupported(code))) {
        throw new ApiError(422, 'UNSUPPORTED_CURRENCY', `${code} is not a supported currency.`);
      }
    }

    const ratesCol = db.collection('rates');
    const cacheRef = ratesCol.doc(`${from}_${to}_${requestDate}`);
    const cached = await cacheRef.get();
    if (cached.exists) {
      const c = cached.data();
      return { from, to, date: c.date, rate: c.rate, stale: false };
    }

    try {
      const path = requestDate === today ? 'latest' : requestDate;
      const data = await fetchJson(
        `${baseUrl}/${path}?base=${encodeURIComponent(from)}&symbols=${encodeURIComponent(to)}`,
      );
      const rate = data?.rates?.[to];
      if (typeof rate !== 'number' || !(rate > 0)) {
        throw new Error('Frankfurter response did not contain a rate');
      }
      const rateDate = isValidDateString(data.date) ? data.date : requestDate;
      const doc = { from, to, date: rateDate, rate, fetchedAt: serverTimestamp() };

      await cacheRef.set(doc);
      if (rateDate !== requestDate) {
        await ratesCol.doc(`${from}_${to}_${rateDate}`).set(doc);
      }
      return { from, to, date: rateDate, rate, stale: false };
    } catch (err) {
      if (err instanceof ApiError) throw err;
      console.warn(`[currency] ${from}->${to} ${requestDate}: ${err.message}`);

      const fallback = await latestCachedRate(from, to);
      if (fallback) {
        return { from, to, date: fallback.date, rate: fallback.rate, stale: true };
      }
      throw new ApiError(
        503,
        'RATE_UNAVAILABLE',
        `The ${from} to ${to} exchange rate is unavailable right now. Please try again later.`,
      );
    }
  }

  return { getRate, isSupported };
}
