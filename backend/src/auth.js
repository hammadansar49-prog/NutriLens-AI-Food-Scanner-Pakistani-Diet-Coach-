import { createHmac, randomBytes, randomUUID, scrypt, timingSafeEqual } from 'node:crypto';
import { promisify } from 'node:util';
import { ApiError } from './errors.js';

const scryptAsync = promisify(scrypt);
const SESSION_SECONDS = 24 * 60 * 60;

async function hashPassword(password) {
  const salt = randomBytes(16);
  const key = await scryptAsync(password, salt, 64);
  return ['scrypt', salt.toString('hex'), key.toString('hex')].join('$');
}

async function verifyPassword(password, stored) {
  const [, salt, key] = stored.split('$');
  const expected = Buffer.from(key, 'hex');
  const actual = await scryptAsync(password, Buffer.from(salt, 'hex'), expected.length);
  return timingSafeEqual(actual, expected);
}

const text = (v) => (typeof v === 'string' ? v.trim() : '');

export function authService(db, secret) {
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

  return {
    authenticate,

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
      const user = { user_id: randomUUID(), name, email, password_hash: await hashPassword(password), created_at: new Date() };
      try {
        await users.insertOne(user);
      } catch (e) {
        if (e.code !== 11000) throw e;
        const message = 'This email address is already registered.';
        throw new ApiError(409, message, { email: message });
      }
      return { token: issue(user.user_id), user: { user_id: user.user_id, name, email } };
    },

    // UC-02
    async login(input) {
      const email = text(input.email).toLowerCase();
      const password = typeof input.password === 'string' ? input.password : '';
      const user = email && password.length <= 128 ? await users.findOne({ email }) : null;
      if (!user || !(await verifyPassword(password, user.password_hash))) throw new ApiError(401, 'Incorrect email or password.');
      return { token: issue(user.user_id), user: { user_id: user.user_id, name: user.name, email: user.email } };
    },

    logout(session) {
      for (const [jti, exp] of revoked) if (exp <= now()) revoked.delete(jti);
      revoked.set(session.jti, session.exp);
    },
  };
}
