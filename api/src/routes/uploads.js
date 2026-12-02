// GET /api/upload-signature?folder=covers|receipts|avatars
// Signs a Cloudinary upload so the app never holds the API secret.
import { Router } from 'express';
import { v2 as cloudinary } from 'cloudinary';
import { ApiError, badRequest } from '../errors.js';

// 'avatars' is an addition to the spec for profile photos.
const ALLOWED_FOLDERS = ['covers', 'receipts', 'avatars'];

export function uploadsRouter({ cloudinaryConfig, now = () => new Date() }) {
  const router = Router();

  router.get('/', (req, res) => {
    const { cloudName, apiKey, apiSecret } = cloudinaryConfig ?? {};
    if (!cloudName || !apiKey || !apiSecret) {
      throw new ApiError(503, 'UPLOADS_NOT_CONFIGURED', 'Photo uploads are not set up on the server.');
    }

    const { folder } = req.query;
    if (!ALLOWED_FOLDERS.includes(folder)) {
      throw badRequest('INVALID_FOLDER', `folder must be one of: ${ALLOWED_FOLDERS.join(', ')}.`);
    }

    const fullFolder = `travel_buddy/${folder}`;
    const timestamp = Math.round(now().getTime() / 1000);
    const signature = cloudinary.utils.api_sign_request(
      { folder: fullFolder, timestamp },
      apiSecret,
    );

    res.json({ cloudName, apiKey, timestamp, signature, folder: fullFolder });
  });

  return router;
}
