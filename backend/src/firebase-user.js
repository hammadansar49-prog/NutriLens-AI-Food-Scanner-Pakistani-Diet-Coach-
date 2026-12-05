import { getAuth } from 'firebase-admin/auth';
import { ApiError } from './errors.js';

// The app signs in with Firebase Authentication directly, so its requests carry
// the Firebase ID token. Returns the verified token (uid, auth_time, ...).
export async function firebaseToken(req) {
  const m = /^Bearer (.+)$/.exec(req.headers.authorization || '');
  if (!m) throw new ApiError(401, 'Please log in again.');
  try {
    return await getAuth().verifyIdToken(m[1]);
  } catch {
    throw new ApiError(401, 'Please log in again.');
  }
}
