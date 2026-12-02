// Every error the API returns uses the same shape:
// { "error": { "code": "STRING_CODE", "message": "Human readable" } }
export class ApiError extends Error {
  constructor(status, code, message) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.code = code;
  }
}

export const badRequest = (code, message) => new ApiError(400, code, message);
export const forbidden = (code, message) => new ApiError(403, code, message);
export const notFound = (code, message) => new ApiError(404, code, message);
export const conflict = (code, message) => new ApiError(409, code, message);

export function sendError(res, status, code, message) {
  res.status(status).json({ error: { code, message } });
}
