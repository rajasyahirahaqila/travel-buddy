// Initialises firebase-admin from FIREBASE_SERVICE_ACCOUNT.
// On Render it holds the whole service account JSON on one line. Locally it
// may instead be a path to the downloaded JSON file (kept out of git).
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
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
  if (raw.trim().startsWith('{')) return JSON.parse(raw);
  // A relative path is taken from the api/ folder, wherever the command runs.
  const apiDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
  return JSON.parse(fs.readFileSync(path.resolve(apiDir, raw.trim()), 'utf8'));
}

export function initFirebase() {
  const app = getApps()[0] ?? initializeApp({ credential: cert(loadServiceAccount()) });
  return {
    db: getFirestore(app),
    auth: getAuth(app),
    serverTimestamp: () => FieldValue.serverTimestamp(),
  };
}
