import { getAuth } from 'firebase-admin/auth';
import nodemailer from 'nodemailer';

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

function resetHtml(name, link) {
  const l = escape(link);
  return `<!doctype html><html><body style="margin:0;background:#F6F5F3;font-family:'Segoe UI',Arial,sans-serif;color:#111114">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#F6F5F3;padding:32px 12px"><tr><td align="center">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:480px;background:#ffffff;border-radius:24px;overflow:hidden;box-shadow:0 10px 30px rgba(17,17,20,.06)">
<tr><td style="background:linear-gradient(135deg,#6EDB9A,#1FA463);background-color:#1FA463;padding:28px 28px 24px;color:#ffffff">
<div style="font-size:24px;font-weight:800;letter-spacing:-.02em">NutriLens</div>
<div style="font-size:14px;opacity:.9;margin-top:4px">Eat well, track smart</div></td></tr>
<tr><td style="padding:28px">
<h1 style="margin:0 0 12px;font-size:22px;font-weight:800">Reset your password</h1>
<p style="margin:0 0 22px;font-size:15px;line-height:1.55;color:#4A4A52">Hello ${escape(name)},<br>We received a request to reset the password of your NutriLens account. Tap the button below to choose a new password.</p>
<table role="presentation" cellpadding="0" cellspacing="0"><tr><td style="border-radius:28px;background:#1FA463">
<a href="${l}" style="display:inline-block;padding:15px 34px;font-size:16px;font-weight:800;color:#ffffff;text-decoration:none;border-radius:28px">Reset Password</a></td></tr></table>
<p style="margin:22px 0 0;font-size:13px;line-height:1.55;color:#6E6E76">This link expires in 1 hour. If you did not ask to reset your password, you can ignore this email and your password will stay the same.</p>
<p style="margin:16px 0 0;font-size:12px;line-height:1.5;color:#9A9AA2;word-break:break-all">Button not working? Copy this link into your browser:<br><a href="${l}" style="color:#13804A">${l}</a></p>
</td></tr>
<tr><td style="padding:18px 28px;border-top:1px solid #F1EFEC;font-size:12px;color:#9A9AA2">Thanks,<br>The NutriLens team</td></tr>
</table></td></tr></table></body></html>`;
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
    text: `Hello ${user.displayName || 'there'},\n\nOpen this link to reset your NutriLens password:\n${link}\n\nIf you did not ask for this, ignore this email.\n\nThe NutriLens team`,
    html: resetHtml(user.displayName || 'there', link),
  });
}
