// Initialises firebase-admin from FIREBASE_SERVICE_ACCOUNT.
// On Render it holds the whole service account JSON on one line. Locally it
// may instead be a path to the downloaded JSON file (kept out of git).
import fs from 'node:fs';
import { initializeApp, cert, getApps } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';

function loadServiceAccount() {
  const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!raw || !raw.trim()) {
    throw new Error(
      'FIREBASE_SERVICE_ACCOUNT is not set. Put the service account JSON (or a path to it) in api/.env.',
    );
  }
  const text = raw.trim().startsWith('{') ? raw : fs.readFileSync(raw.trim(), 'utf8');
  return JSON.parse(text);
}

export function initFirebase() {
  const app = getApps()[0] ?? initializeApp({ credential: cert(loadServiceAccount()) });
  return {
    db: getFirestore(app),
    auth: getAuth(app),
    serverTimestamp: () => FieldValue.serverTimestamp(),
  };
}
