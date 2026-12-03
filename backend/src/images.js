import { randomUUID } from 'node:crypto';
import { mkdir, unlink, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { check } from './db.js';
import { ApiError } from './errors.js';

export const MAX_IMAGE_BYTES = 8 * 1024 * 1024;

export function imageType(data) {
  if (data.length > 3 && data[0] === 0xff && data[1] === 0xd8 && data[2] === 0xff) return 'jpg';
  if (data.length > 8 && data.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return 'png';
  return null;
}

export function imageService(db, dir) {
  const images = db.collection('food_images');
  return {
    // UC-04, step 5. Recognition (UC-05) is not part of this stage, so the
    // record has no label or confidence yet.
    async upload(userId, data) {
      const ext = imageType(data);
      if (!ext) throw new ApiError(400, 'Upload a JPEG or PNG photo.');
      const image_id = randomUUID();
      const file_path = `${image_id}.${ext}`;
      const target = path.join(dir, file_path);
      await mkdir(dir, { recursive: true });
      await writeFile(target, data, { flag: 'wx' });
      try {
        await images.doc(image_id).create(check('food_images', { image_id, user_id: userId, file_path, captured_at: new Date() }));
      } catch (e) {
        await unlink(target).catch(() => {});
        throw e;
      }
      return { image_id };
    },
  };
}
