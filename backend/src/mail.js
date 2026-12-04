import { getAuth } from 'firebase-admin/auth';
import nodemailer from 'nodemailer';
import { fileURLToPath } from 'node:url';

// Password reset email with a button, sent through Gmail SMTP. Not in the
// document; added on the user's request (2026-12-04). Without SMTP_USER and
// SMTP_PASS in .env the caller falls back to Firebase's own plain email.
const { SMTP_USER, SMTP_PASS, MAIL_FROM_NAME = 'NutriLens' } = process.env;

const transport =
  SMTP_USER && SMTP_PASS
    ? nodemailer.createTransport({ host: 'smtp.gmail.com', port: 465, secure: true, auth: { user: SMTP_USER, pass: SMTP_PASS } })
    : null;

export const mailEnabled = () => transport !== null;

const escape = (v) => String(v).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

// The logo travels inside the email (cid), so Gmail shows it without loading outside images.
const LOGO_FILE = fileURLToPath(new URL('../data/mail-logo.png', import.meta.url));
const LOGO = 'cid:nutrilens-logo';

function resetHtml(name, link) {
  const l = escape(link);
  const n = escape(name);
  const font = "'Segoe UI',Roboto,Helvetica,Arial,sans-serif";
  return `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="color-scheme" content="light only"></head>
<body style="margin:0;padding:0;background:#EDF4EF;font-family:${font};color:#111114">
<div style="display:none;max-height:0;overflow:hidden">Reset your NutriLens password. The button in this email works for 1 hour.</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#EDF4EF"><tr><td align="center" style="padding:32px 14px">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:520px;background:#ffffff;border-radius:26px;overflow:hidden;box-shadow:0 18px 44px rgba(17,17,20,.08)">

<tr><td align="center" bgcolor="#1FA463" style="background:#1FA463;background-image:linear-gradient(135deg,#6EDB9A 0%,#1FA463 100%);padding:34px 24px 30px">
<img src="${LOGO}" width="72" height="72" alt="NutriLens" style="display:block;width:72px;height:72px;border:0;border-radius:20px;box-shadow:0 8px 20px rgba(0,0,0,.18)">
<div style="margin-top:14px;font-size:26px;font-weight:800;letter-spacing:-.02em;color:#ffffff">NutriLens</div>
<div style="margin-top:4px;font-size:14px;color:#EAFBF1">Snap your food. Know your nutrition.</div>
</td></tr>

<tr><td style="padding:34px 34px 6px">
<div style="font-size:24px;line-height:1.3;font-weight:800;letter-spacing:-.01em;color:#111114">Reset your password</div>
<p style="margin:14px 0 0;font-size:16px;line-height:1.65;color:#3E3E46">Hi <b>${n}</b>,</p>
<p style="margin:8px 0 0;font-size:16px;line-height:1.65;color:#3E3E46">We got a request to reset the password for your NutriLens account. Tap the button below and choose a new password.</p>
</td></tr>

<tr><td align="center" style="padding:28px 34px 8px">
<table role="presentation" cellpadding="0" cellspacing="0"><tr>
<td align="center" bgcolor="#1FA463" style="border-radius:16px;background:#1FA463;background-image:linear-gradient(135deg,#6EDB9A 0%,#1FA463 100%);box-shadow:0 10px 24px rgba(31,164,99,.35)">
<a href="${l}" target="_blank" style="display:block;padding:18px 56px;font-family:${font};font-size:17px;font-weight:800;color:#ffffff;text-decoration:none;border-radius:16px">Reset my password</a>
</td></tr></table>
<p style="margin:14px 0 0;font-size:13px;color:#6E6E76">This button works for <b style="color:#111114">1 hour</b> and only once.</p>
</td></tr>

<tr><td style="padding:24px 34px 0">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#F4FBF7;border:1px solid #D9F2E3;border-radius:16px"><tr><td style="padding:16px 18px;font-size:14px;line-height:1.6;color:#2F5D44">
<b>Didn't ask for this?</b><br>You can ignore this email. Your password will not change and your account stays safe.
</td></tr></table>
</td></tr>

<tr><td style="padding:22px 34px 30px;font-size:12px;line-height:1.6;color:#8A8A92">
If the button does not open, copy this link into your browser:<br>
<a href="${l}" style="color:#13804A;word-break:break-all">${l}</a>
</td></tr>

<tr><td align="center" style="background:#F8F8F6;border-top:1px solid #EFEFEC;padding:18px 24px;font-size:12px;line-height:1.6;color:#8A8A92">
Thanks,<br><b style="color:#3E3E46">The NutriLens team</b>
</td></tr>
</table>
<div style="padding:16px 10px 0;font-size:11px;color:#9AA39D">You got this email because a password reset was requested for your NutriLens account.</div>
</td></tr></table></body></html>`;
}

/** Sends the reset email. Does nothing for an email that is not registered. */
export async function sendResetEmail(email) {
  let user;
  try {
    user = await getAuth().getUserByEmail(email);
  } catch (e) {
    if (e.code === 'auth/user-not-found') return;
    throw e;
  }
  const link = await getAuth().generatePasswordResetLink(email);
  await transport.sendMail({
    from: { name: MAIL_FROM_NAME, address: SMTP_USER },
    to: email,
    subject: 'Reset your NutriLens password',
    text: `Hello ${user.displayName || 'there'},\n\nWe got a request to reset your NutriLens password. Open this link to choose a new one (it works for 1 hour):\n${link}\n\nIf you did not ask for this, ignore this email.\n\nThe NutriLens team`,
    html: resetHtml(user.displayName || 'there', link),
    attachments: [{ filename: 'nutrilens.png', path: LOGO_FILE, cid: 'nutrilens-logo' }],
  });
}
