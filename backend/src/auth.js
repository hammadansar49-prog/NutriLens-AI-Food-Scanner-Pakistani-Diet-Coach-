import { createHmac, randomUUID, timingSafeEqual } from 'node:crypto';
import { getAuth } from 'firebase-admin/auth';
import { check } from './db.js';
import { ApiError } from './errors.js';
import { mailEnabled, sendResetEmail } from './mail.js';

const SESSION_SECONDS = 24 * 60 * 60;

// Firebase Authentication over REST: the admin library cannot verify a password.
async function identity(method, apiKey, input) {
  const emulator = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  const host = emulator ? `http://${emulator}/identitytoolkit.googleapis.com` : 'https://identitytoolkit.googleapis.com';
  const res = await fetch(`${host}/v1/accounts:${method}?key=${apiKey}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(input),
    signal: AbortSignal.timeout(15000),
  });
  const data = await res.json();
  if (res.ok) return data;
  // "CODE" or "CODE : details"
  const code = String(data.error?.message).split(' ')[0];
  if (code === 'TOO_MANY_ATTEMPTS_TRY_LATER' || code === 'RESET_PASSWORD_EXCEED_LIMIT') throw new ApiError(429, 'Too many attempts. Please try again later.');
  throw Object.assign(new Error(`Firebase Authentication: ${code}`), { code });
}

const WRONG_LOGIN = ['INVALID_LOGIN_CREDENTIALS', 'EMAIL_NOT_FOUND', 'INVALID_PASSWORD', 'INVALID_EMAIL', 'USER_DISABLED'];

const text = (v) => (typeof v === 'string' ? v.trim() : '');

export function authService(db, secret, apiKey) {
  const users = db.collection('users');
  // Logged-out sessions until they expire. In memory: the ERD has no session entity.
  const revoked = new Map();
  const sign = (body) => createHmac('sha256', secret).update(body).digest('base64url');
  const now = () => Math.floor(Date.now() / 1000);

  function issue(userId) {
    const payload = { sub: userId, jti: randomUUID(), exp: now() + SESSION_SECONDS };
    const body = Buffer.from(JSON.stringify(payload)).toString('base64url');
    return `${body}.${sign(body)}`;
  }

  function authenticate(header) {
    const match = /^Bearer ([\w-]+)\.([\w-]+)$/.exec(header ?? '');
    if (!match) throw new ApiError(401, 'Please log in.');
    const expected = Buffer.from(sign(match[1]));
    const given = Buffer.from(match[2]);
    if (given.length !== expected.length || !timingSafeEqual(given, expected)) throw new ApiError(401, 'Please log in.');
    const session = JSON.parse(Buffer.from(match[1], 'base64url').toString());
    if (session.exp <= now() || revoked.has(session.jti)) throw new ApiError(401, 'Please log in.');
    return session;
  }

  async function verifyPassword(email, password) {
    try {
      await identity('signInWithPassword', apiKey, { email, password, returnSecureToken: true });
      return true;
    } catch (e) {
      if (WRONG_LOGIN.includes(e.code)) return false;
      throw e;
    }
  }

  return {
    authenticate,
    verifyPassword,

    // UC-01
    async register(input) {
      const name = text(input.name);
      const email = text(input.email).toLowerCase();
      const password = typeof input.password === 'string' ? input.password : '';
      const fields = {};
      if (!name || name.length > 100) fields.name = 'Enter your name.';
      if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) fields.email = 'Enter a valid email address.';
      if (password.length < 8 || password.length > 128) fields.password = 'Password must be 8 to 128 characters.';
      if (Object.keys(fields).length) throw new ApiError(400, 'Please correct the highlighted fields.', fields);
      const user = { user_id: randomUUID(), name, email, created_at: new Date() };
      try {
        await getAuth().createUser({ uid: user.user_id, email, password, displayName: name });
      } catch (e) {
        if (e.code !== 'auth/email-already-exists') throw e;
        const message = 'This email address is already registered.';
        throw new ApiError(409, message, { email: message });
      }
      try {
        await users.doc(user.user_id).create(check('users', user));
      } catch (e) {
        await getAuth().deleteUser(user.user_id).catch(() => {});
        throw e;
      }
      return { token: issue(user.user_id), user: { user_id: user.user_id, name, email } };
    },

    // UC-02
    async login(input) {
      const email = text(input.email).toLowerCase();
      const password = typeof input.password === 'string' ? input.password : '';
      const wrong = new ApiError(401, 'Incorrect email or password.');
      if (!email || !password || password.length > 128) throw wrong;
      let account;
      try {
        account = await identity('signInWithPassword', apiKey, { email, password, returnSecureToken: true });
      } catch (e) {
        throw WRONG_LOGIN.includes(e.code) ? wrong : e;
      }
      const user = (await users.doc(account.localId).get()).data();
      if (!user) throw wrong;
      return { token: issue(user.user_id), user: { user_id: user.user_id, name: user.name, email: user.email } };
    },

    // UC-02, 2a. The answer is the same whether or not the email is registered.
    async resetPassword(input) {
      const email = text(input.email).toLowerCase();
      if (!email) throw new ApiError(400, 'Enter your email address.');
      if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new ApiError(400, 'Enter a valid email address.');
      if (mailEnabled()) return sendResetEmail(email);
      try {
        await identity('sendOobCode', apiKey, { requestType: 'PASSWORD_RESET', email });
      } catch (e) {
        if (e.code === 'INVALID_EMAIL') throw new ApiError(400, 'Enter a valid email address.');
        if (e.code !== 'EMAIL_NOT_FOUND') throw e;
      }
    },

    logout(session) {
      for (const [jti, exp] of revoked) if (exp <= now()) revoked.delete(jti);
      revoked.set(session.jti, session.exp);
    },
  };
}
