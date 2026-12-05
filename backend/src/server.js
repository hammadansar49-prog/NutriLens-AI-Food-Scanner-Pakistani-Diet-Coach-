import { readFileSync } from 'node:fs';
import http from 'node:http';
import https from 'node:https';
import { accountService } from './account.js';
import { authService } from './auth.js';
import { connect } from './db.js';
import { startDiscovery } from './discovery.js';
import { ApiError } from './errors.js';
import { accountMail } from './account-mail.js';
import { firebaseToken } from './firebase-user.js';
import { mealService } from './meals.js';
import { imageService, MAX_IMAGE_BYTES } from './images.js';
import { profileService } from './profile.js';

const { FIREBASE_PROJECT_ID, FIREBASE_WEB_API_KEY, TOKEN_SECRET, TLS_KEY, TLS_CERT, HOST = '127.0.0.1', PORT = '3000', UPLOAD_DIR = 'uploads' } = process.env;
if (!FIREBASE_PROJECT_ID || !FIREBASE_WEB_API_KEY || !TOKEN_SECRET || TOKEN_SECRET.length < 32) {
  console.error('Set FIREBASE_PROJECT_ID, FIREBASE_WEB_API_KEY and TOKEN_SECRET (32+ characters) in .env');
  process.exit(1);
}
if (!TLS_KEY !== !TLS_CERT) {
  console.error('Set both TLS_KEY and TLS_CERT, or neither');
  process.exit(1);
}

const db = connect(FIREBASE_PROJECT_ID);
const auth = authService(db, TOKEN_SECRET, FIREBASE_WEB_API_KEY);
const profiles = profileService(db);
const images = imageService(db, UPLOAD_DIR);
const meals = mealService(db, process.env.AI_URL || 'http://127.0.0.1:5000');
const account = accountService(db, UPLOAD_DIR, auth.verifyPassword);

const routes = {
  'POST /api/auth/register': { run: async (r) => [201, await auth.register(await body(r))] },
  'POST /api/auth/login': { run: async (r) => [200, await auth.login(await body(r))] },
  'POST /api/auth/reset-password': { run: async (r) => (await auth.resetPassword(await body(r)), [204]) },
  // Account emails in the app's design (backend/src/mail.js), signed in with the Firebase ID token.
  'POST /api/mail/welcome': { run: async (r) => (await accountMail.welcome(r), [204]) },
  'POST /api/mail/password-changed': { run: async (r) => (await accountMail.passwordChanged(r), [204]) },
  'POST /api/mail/change-email': { run: async (r) => (await accountMail.changeEmail(r, await body(r)), [204]) },
  // FR-05 to FR-15, signed in with the Firebase ID token (fb).
  'GET /api/foods': { fb: true, run: async () => [200, await meals.foods()] },
  'POST /api/recognize': { fb: true, run: async (r, u) => [200, await meals.recognize(u.uid, query(r).image_id, await raw(r, MAX_IMAGE_BYTES))] },
  'GET /api/nutrition': { fb: true, run: async (r) => [200, await meals.nutrition(query(r).food_id, Number(query(r).grams))] },
  'POST /api/meals': { fb: true, run: async (r, u) => [201, await meals.log(u.uid, await body(r))] },
  'GET /api/meals': { fb: true, run: async (r, u) => [200, await meals.day(u.uid, String(query(r).date))] },
  'GET /api/history': { fb: true, run: async (r, u) => [200, await meals.history(u.uid, query(r).period, String(query(r).end))] },
  'GET /api/recommendations': { fb: true, run: async (r, u) => [200, await meals.recommendations(u.uid, String(query(r).date))] },
  'GET /api/alerts': { fb: true, run: async (_, u) => [200, await meals.alerts(u.uid)] },
  'POST /api/alerts/read': { fb: true, run: async (r, u) => (await meals.readAlert(u.uid, (await body(r)).alert_id), [204]) },
  'POST /api/auth/logout': { secure: true, run: async (_, s) => (auth.logout(s), [204]) },
  'GET /api/profile': { secure: true, run: async (_, s) => [200, await profiles.get(s.sub)] },
  'PUT /api/profile': { secure: true, run: async (r, s) => [200, await profiles.save(s.sub, await body(r))] },
  'GET /api/account': { secure: true, run: async (_, s) => [200, await account.get(s.sub)] },
  'PUT /api/account': { secure: true, run: async (r, s) => [200, await account.update(s.sub, await body(r))] },
  'PUT /api/account/photo': { secure: true, run: async (r, s) => [200, await account.setPhoto(s.sub, await raw(r, MAX_IMAGE_BYTES))] },
  'GET /api/account/photo': { secure: true, run: async (_, s) => [200, await account.photo(s.sub)] },
  'POST /api/images': { secure: true, run: async (r, s) => [201, await images.upload(s.sub, await raw(r, MAX_IMAGE_BYTES))] },
};

const query = (req) => Object.fromEntries(new URL(req.url, 'http://x').searchParams);

async function raw(req, limit) {
  const chunks = [];
  let size = 0;
  for await (const c of req) {
    size += c.length;
    if (size <= limit) chunks.push(c);
  }
  if (size > limit) throw new ApiError(413, 'Request is too large.');
  return Buffer.concat(chunks);
}

async function body(req) {
  const data = await raw(req, 16384);
  let value;
  try {
    value = JSON.parse(data.toString());
  } catch {
    throw new ApiError(400, 'Request body must be JSON.');
  }
  if (!value || typeof value !== 'object' || Array.isArray(value)) throw new ApiError(400, 'Request body must be a JSON object.');
  return value;
}

async function handle(req, res) {
  let status, data;
  try {
    const route = routes[`${req.method} ${req.url.split('?')[0]}`];
    if (!route) throw new ApiError(404, 'Not found.');
    [status, data] = await route.run(req, route.fb ? await firebaseToken(req) : route.secure && auth.authenticate(req.headers.authorization));
  } catch (e) {
    const known = e instanceof ApiError;
    if (!known) console.error(e);
    status = known ? e.status : 500;
    data = { error: known ? e.message : 'Something went wrong. Please try again.', fields: known ? e.fields : undefined };
  }
  if (Buffer.isBuffer(data?.data)) {
    res.writeHead(status, { 'Content-Type': data.type, 'Cache-Control': 'no-store' });
    return res.end(data.data);
  }
  res.writeHead(status, { 'Content-Type': 'application/json' });
  res.end(data && JSON.stringify(data));
}

const server = TLS_KEY ? https.createServer({ key: readFileSync(TLS_KEY), cert: readFileSync(TLS_CERT) }, handle) : http.createServer(handle);
server.listen(Number(PORT), HOST, () => console.log(`NutriLens API on ${TLS_KEY ? 'https' : 'http'}://${HOST}:${PORT}`));
// Only when the API is open to the network (HOST=0.0.0.0).
if (HOST === '0.0.0.0') startDiscovery(Number(PORT));
for (const sig of ['SIGINT', 'SIGTERM']) process.on(sig, () => server.close(() => db.terminate().then(() => process.exit(0))));
