// Small shared helpers: dates, money formatting and timestamps.

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;

// True for a real calendar date in "YYYY-MM-DD" form.
export function isValidDateString(value) {
  if (typeof value !== 'string' || !DATE_RE.test(value)) return false;
  const d = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

// Today's date (UTC) as "YYYY-MM-DD". Frankfurter also works in UTC.
export function todayString(now = new Date()) {
  return now.toISOString().slice(0, 10);
}

// Plain string comparison, used everywhere the spec says "ascending UID order".
export function compareUid(a, b) {
  if (a < b) return -1;
  if (a > b) return 1;
  return 0;
}

// "RM" for Malaysian ringgit, the ISO code for everything else.
export function currencyLabel(code) {
  return code === 'MYR' ? 'RM' : code;
}

// 650000 -> "6,500", 90050 -> "900.50".
export function formatCents(cents) {
  const sign = cents < 0 ? '-' : '';
  const abs = Math.abs(cents);
  const whole = String(Math.floor(abs / 100)).replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  const frac = abs % 100;
  return frac === 0 ? `${sign}${whole}` : `${sign}${whole}.${String(frac).padStart(2, '0')}`;
}

// ("MYR", 650000) -> "RM 6,500".
export function formatMoney(currency, cents) {
  return `${currencyLabel(currency)} ${formatCents(cents)}`;
}

// Firestore Timestamp, Date or ISO string -> Date (or null).
export function toDate(value) {
  if (!value) return null;
  if (value instanceof Date) return value;
  if (typeof value.toDate === 'function') return value.toDate();
  const d = new Date(value);
  return Number.isNaN(d.getTime()) ? null : d;
}

// Firestore Timestamp / Date -> ISO string, for JSON responses.
export function toIso(value) {
  const d = toDate(value);
  return d ? d.toISOString() : null;
}
