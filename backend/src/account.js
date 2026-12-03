import { mkdir, readFile, unlink, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { getAuth } from 'firebase-admin/auth';
import { check } from './db.js';
import { ApiError } from './errors.js';
import { imageType } from './images.js';

// Account details: name, email, password and a profile photo. Not in the
// document; added on the user's request (2026-12-04).
const text = (v) => (typeof v === 'string' ? v.trim() : '');

export function accountService(db, dir, verifyPassword) {
  const users = db.collection('users');

  async function load(userId) {
    const user = (await users.doc(userId).get()).data();
    if (!user) throw new ApiError(401, 'Please log in.');
    return user;
  }

  const view = (u) => ({ user_id: u.user_id, name: u.name, email: u.email, has_photo: Boolean(u.photo_path) });

  return {
    async get(userId) {
      return view(await load(userId));
    },

    async update(userId, input) {
      const user = await load(userId);
      const name = text(input.name);
      const email = text(input.email).toLowerCase();
      const current = typeof input.current_password === 'string' ? input.current_password : '';
      const next = typeof input.new_password === 'string' ? input.new_password : '';
      const fields = {};
      if (!name || name.length > 100) fields.name = 'Enter your name.';
      if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) fields.email = 'Enter a valid email address.';
      if (next && (next.length < 8 || next.length > 128)) fields.new_password = 'Password must be 8 to 128 characters.';
      const sensitive = email !== user.email || next;
      if (sensitive && !current) fields.current_password = 'Enter your current password to change email or password.';
      if (Object.keys(fields).length) throw new ApiError(400, 'Please correct the highlighted fields.', fields);

      if (sensitive && !(await verifyPassword(user.email, current))) {
        const message = 'Current password is incorrect.';
        throw new ApiError(400, message, { current_password: message });
      }
      try {
        await getAuth().updateUser(userId, { displayName: name, email, ...(next && { password: next }) });
      } catch (e) {
        if (e.code !== 'auth/email-already-exists') throw e;
        const message = 'This email address is already registered.';
        throw new ApiError(409, message, { email: message });
      }
      const saved = check('users', { ...user, name, email });
      await users.doc(userId).set(saved);
      return view(saved);
    },

    async setPhoto(userId, data) {
      const user = await load(userId);
      const ext = imageType(data);
      if (!ext) throw new ApiError(400, 'Upload a JPEG or PNG photo.');
      const folder = path.join(dir, 'avatars');
      await mkdir(folder, { recursive: true });
      const photo_path = `avatars/${userId}.${ext}`;
      await writeFile(path.join(dir, photo_path), data);
      if (user.photo_path && user.photo_path !== photo_path) await unlink(path.join(dir, user.photo_path)).catch(() => {});
      const saved = check('users', { ...user, photo_path });
      await users.doc(userId).set(saved);
      return view(saved);
    },

    async photo(userId) {
      const user = await load(userId);
      if (!user.photo_path) throw new ApiError(404, 'No photo.');
      const type = user.photo_path.endsWith('.png') ? 'image/png' : 'image/jpeg';
      return { type, data: await readFile(path.join(dir, user.photo_path)) };
    },
  };
}
