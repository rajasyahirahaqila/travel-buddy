// Entry point: loads .env, connects to Firebase and starts the server.
// The Express app itself is built in app.js so tests can use it directly.
import 'dotenv/config';
import { createApp } from './app.js';
import { initFirebase } from './firebase.js';
import { DEFAULT_FRANKFURTER_URL } from './services/currency.js';

const { db, auth, serverTimestamp } = initFirebase();

const app = createApp({
  db,
  auth,
  serverTimestamp,
  frankfurterBaseUrl: process.env.FRANKFURTER_BASE_URL || DEFAULT_FRANKFURTER_URL,
  cloudinaryConfig: {
    cloudName: process.env.CLOUDINARY_CLOUD_NAME,
    apiKey: process.env.CLOUDINARY_API_KEY,
    apiSecret: process.env.CLOUDINARY_API_SECRET,
  },
  logRequests: true,
});

const port = Number(process.env.PORT) || 3000;
app.listen(port, () => {
  console.log(`Travel Buddy API listening on port ${port}`);
});
