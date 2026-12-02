// Verifies "Authorization: Bearer <Firebase ID token>" and sets
// req.user = { uid, email, name }.
import { sendError } from '../errors.js';

export function requireAuth(auth) {
  return async (req, res, next) => {
    const header = req.get('Authorization') ?? '';
    const match = header.match(/^Bearer\s+(.+)$/i);
    if (!match) {
      sendError(res, 401, 'UNAUTHENTICATED', 'Please log in again (missing token).');
      return;
    }
    try {
      const decoded = await auth.verifyIdToken(match[1].trim());
      req.user = {
        uid: decoded.uid,
        email: (decoded.email ?? '').toLowerCase(),
        name: decoded.name ?? '',
      };
      next();
    } catch {
      sendError(res, 401, 'UNAUTHENTICATED', 'Your session has expired. Please log in again.');
    }
  };
}
