import { getAuth } from 'firebase-admin/auth';
import { ApiError } from './errors.js';
import { firebaseToken } from './firebase-user.js';
import { mailEnabled, sendChangeEmail, sendPasswordChangedEmail, sendWelcomeEmail } from './mail.js';

// The app signs in with Firebase directly, so these calls carry the Firebase ID token.
// Each email can only follow a sign-in or sign-up of the last few minutes, so the
// routes cannot be used to send mail at will.
const RECENT_MS = 10 * 60 * 1000;
const welcomed = new Set();

async function caller(req) {
  if (!mailEnabled()) throw new ApiError(503, 'Email is not set up on this server.');
  const token = await firebaseToken(req);
  const user = await getAuth().getUser(token.uid);
  if (!user.email) throw new ApiError(400, 'This account has no email address.');
  return { token, user };
}

const recentSignIn = (token) => Date.now() - token.auth_time * 1000 < RECENT_MS;

export const accountMail = {
  async welcome(req) {
    const { user } = await caller(req);
    if (welcomed.has(user.uid) || Date.now() - Date.parse(user.metadata.creationTime) > RECENT_MS) return;
    welcomed.add(user.uid);
    await sendWelcomeEmail(user);
  },

  async passwordChanged(req) {
    const { token, user } = await caller(req);
    if (!recentSignIn(token)) throw new ApiError(401, 'Please log in again.');
    await sendPasswordChangedEmail(user);
  },

  async changeEmail(req, input) {
    const { token, user } = await caller(req);
    if (!recentSignIn(token)) throw new ApiError(401, 'Please log in again.');
    const email = String(input?.new_email ?? '').trim().toLowerCase();
    if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new ApiError(400, 'Enter a valid email address.');
    try {
      await sendChangeEmail(user, email);
    } catch (e) {
      if (e.code === 'auth/email-already-exists') throw new ApiError(409, 'This email address is already registered.');
      throw e;
    }
  },
};
