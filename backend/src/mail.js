import { getAuth } from 'firebase-admin/auth';
import nodemailer from 'nodemailer';

// Account emails (password reset, welcome, email change, password changed),
// sent through Gmail SMTP in the app's colours. Not in the document; added on
// the user's request (2026-12-04 and 2026-12-05). Without SMTP_USER and
// SMTP_PASS in .env the app falls back to Firebase's own plain emails.
const { SMTP_USER, SMTP_PASS, MAIL_FROM_NAME = 'NutriLens' } = process.env;

const transport =
  SMTP_USER && SMTP_PASS
    ? nodemailer.createTransport({ host: 'smtp.gmail.com', port: 465, secure: true, auth: { user: SMTP_USER, pass: SMTP_PASS } })
    : null;

export const mailEnabled = () => transport !== null;

const escape = (v) => String(v).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

// The logo is loaded from the project's public GitHub repository through the jsDelivr CDN. It is a short animation (steam and a scan line). Gmail's phone
// app showed the inline (cid) picture as a broken image plus an attachment.
const LOGO_URL = process.env.MAIL_LOGO_URL || 'https://cdn.jsdelivr.net/gh/hammadansar49-prog/NutriLens-AI-Food-Scanner-Pakistani-Diet-Coach-@main/backend/data/mail-logo.gif';
const FONT = "'Plus Jakarta Sans','Segoe UI',Roboto,Helvetica,Arial,sans-serif";

// The app's colours (mobile/lib/ui.dart): light page, white cards, green accents.
const C = { page: '#F6F5F3', ink: '#111114', text: '#3E3E46', muted: '#6E6E76', soft: '#F1EFEC', mint: '#E6F7EC', mintLine: '#C9F2D8', green: '#1FA463', greenLight: '#6EDB9A', greenText: '#13804A' };

const button = (link, label) => `<table role="presentation" cellpadding="0" cellspacing="0" style="margin:0 auto"><tr>
<td align="center" bgcolor="${C.green}" style="border-radius:99px;background:${C.green};background-image:linear-gradient(135deg,${C.greenLight} 0%,${C.green} 100%);box-shadow:0 10px 24px rgba(31,164,99,.30)">
<a href="${link}" target="_blank" style="display:block;padding:17px 52px;font-family:${FONT};font-size:17px;font-weight:800;color:#ffffff;text-decoration:none;border-radius:99px">${label}</a></td></tr></table>`;

const note = (title, text) => `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:${C.mint};border:1px solid ${C.mintLine};border-radius:16px"><tr>
<td style="padding:15px 18px;font-size:14px;line-height:1.6;color:#2F5D44"><b>${title}</b><br>${text}</td></tr></table>`;

const copyLink = (link) => `<p style="margin:0;font-size:12px;line-height:1.6;color:#8A8A92">If the button does not open, copy this link into your browser:<br><a href="${link}" style="color:${C.greenText};word-break:break-all">${link}</a></p>`;

/** One look for every email: logo on a light header, white card, short footer. */
function layout({ preview, icon, title, name, paragraphs, action, extra = '', footer }) {
  const n = escape(name);
  return `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="color-scheme" content="light only"></head>
<body style="margin:0;padding:0;background:${C.page};font-family:${FONT};color:${C.ink}">
<div style="display:none;max-height:0;overflow:hidden">${preview}</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:${C.page};background-image:radial-gradient(ellipse at top,#DDF5E6 0%,${C.page} 55%)"><tr><td align="center" style="padding:34px 14px">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:520px">
<tr><td style="background:#ffffff;border-radius:28px;overflow:hidden;box-shadow:0 14px 36px rgba(17,17,20,.07)">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0">
<tr><td align="center" bgcolor="${C.mint}" style="background:${C.mint};background-image:linear-gradient(160deg,#C9F2D8 0%,${C.mint} 55%,#ffffff 100%);border-radius:28px 28px 0 0;padding:30px 24px 26px">
<img src="${LOGO_URL}" width="60" height="60" alt="NutriLens" style="display:block;width:60px;height:60px;border:0;border-radius:18px;box-shadow:0 10px 24px rgba(19,128,74,.25)">
<div style="margin-top:12px;font-size:26px;font-weight:800;letter-spacing:-.02em;color:${C.ink}">Nutri<span style="color:${C.green}">Lens</span></div>
<div style="margin-top:2px;font-size:13px;font-weight:600;color:${C.greenText}">Snap your food. Know your nutrition.</div>
</td></tr>
<tr><td style="padding:28px 34px 4px">
<table role="presentation" cellpadding="0" cellspacing="0"><tr><td align="center" width="52" height="52" style="width:52px;height:52px;border-radius:16px;background:${C.page};border:1px solid ${C.mintLine};font-size:26px;line-height:52px">${icon}</td></tr></table>
<div style="margin-top:18px;font-size:24px;line-height:1.3;font-weight:800;letter-spacing:-.01em;color:${C.ink}">${title}</div>
<p style="margin:14px 0 0;font-size:16px;line-height:1.65;color:${C.text}">Hi <b>${n}</b>,</p>
${paragraphs.map((p) => `<p style="margin:8px 0 0;font-size:16px;line-height:1.65;color:${C.text}">${p}</p>`).join('')}
</td></tr>
${action ? `<tr><td align="center" style="padding:28px 34px 4px">${action}</td></tr>` : ''}
${extra}
<tr><td style="padding:26px 34px 30px;font-size:14px;line-height:1.6;color:${C.muted}">Thanks,<br><b style="color:${C.ink}">The NutriLens team</b></td></tr>
</table></td></tr>
<tr><td align="center" style="padding:18px 10px 0;font-size:11px;line-height:1.6;color:#9A9AA1">${footer}</td></tr>
</table></td></tr></table></body></html>`;
}

const row = (html) => `<tr><td style="padding:22px 34px 0">${html}</td></tr>`;

async function send(to, subject, text, html) {
  await transport.sendMail({
    from: { name: MAIL_FROM_NAME, address: SMTP_USER },
    to,
    subject,
    text: `${text}\n\nThe NutriLens team`,
    html,
  });
  console.log(`${new Date().toLocaleTimeString()} email sent: ${subject}`);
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
  const name = user.displayName || 'there';
  const link = await getAuth().generatePasswordResetLink(email);
  const l = escape(link);
  await send(email, 'Reset your NutriLens password',
    `Hi ${name},\n\nWe got a request to reset your NutriLens password. Open this link to choose a new one (it works for 1 hour):\n${link}\n\nIf you did not ask for this, ignore this email. Your password will not change.`,
    layout({
      preview: 'Reset your NutriLens password. The button works for 1 hour.',
      icon: '&#128273;',
      title: 'Reset your password',
      name,
      paragraphs: ['We got a request to reset the password for your NutriLens account. Tap the button below and choose a new password.'],
      action: button(l, 'Reset my password') + `<p style="margin:14px 0 0;font-size:13px;color:${C.muted}">This button works for <b style="color:${C.ink}">1 hour</b> and only once.</p>`,
      extra: row(note("Didn't ask for this?", 'You can ignore this email. Your password will not change and your account stays safe.')) + row(copyLink(l)),
      footer: 'You got this email because a password reset was requested for your NutriLens account.',
    }));
}

/** Welcome email after sign-up. */
export async function sendWelcomeEmail(user) {
  const name = user.displayName || 'there';
  const steps = [
    ['1', 'Complete your health profile', 'Age, height, weight and goal set your daily calorie target.'],
    ['2', 'Scan your meal', 'Tap the green Scan button and point the camera at your food.'],
    ['3', 'Check your day', 'Home shows your meals and how much is left for today.'],
  ].map(([n, t, d]) => `<tr><td valign="top" width="40" style="padding:0 12px 14px 0"><div style="width:30px;height:30px;border-radius:15px;background:${C.mint};color:${C.greenText};font-size:14px;font-weight:800;line-height:30px;text-align:center">${n}</div></td>
<td valign="top" style="padding-bottom:14px;font-size:15px;line-height:1.5;color:${C.text}"><b style="color:${C.ink}">${t}</b><br><span style="font-size:14px;color:${C.muted}">${d}</span></td></tr>`).join('');
  await send(user.email, 'Welcome to NutriLens',
    `Hi ${name},\n\nWelcome to NutriLens! Your account is ready. Open the app, complete your health profile and scan your first meal.`,
    layout({
      preview: 'Your NutriLens account is ready.',
      icon: '&#127881;',
      title: 'Welcome to NutriLens!',
      name,
      paragraphs: ['Your account is ready. NutriLens helps you know what is on your plate, from biryani to daal, and how it fits your day.'],
      extra: row(`<div style="font-size:13px;font-weight:800;letter-spacing:.06em;text-transform:uppercase;color:${C.muted};padding-bottom:14px">Get started</div><table role="presentation" width="100%" cellpadding="0" cellspacing="0">${steps}</table>`),
      footer: `You got this email because a NutriLens account was created with ${escape(user.email)}.`,
    }));
}

/** Confirmation link for a new email address. Firebase changes it only after the tap. */
export async function sendChangeEmail(user, newEmail) {
  const name = user.displayName || 'there';
  const link = await getAuth().generateVerifyAndChangeEmailLink(user.email, newEmail);
  const l = escape(link);
  await send(newEmail, 'Confirm your new NutriLens email',
    `Hi ${name},\n\nOpen this link to use ${newEmail} for your NutriLens account:\n${link}\n\nIf you did not ask for this, ignore this email.`,
    layout({
      preview: 'Confirm your new email address for NutriLens.',
      icon: '&#9993;&#65039;',
      title: 'Confirm your new email',
      name,
      paragraphs: [`You asked to change the email of your NutriLens account to <b style="color:${C.ink}">${escape(newEmail)}</b>. Tap the button below to confirm. Your email changes only after you tap it.`],
      action: button(l, 'Confirm new email'),
      extra: row(note("Didn't ask for this?", 'Ignore this email. Your account email will stay the same.')) + row(copyLink(l)),
      footer: 'You got this email because someone asked to use this address for a NutriLens account.',
    }));
}

/** Notice after the password was changed in the app. */
export async function sendPasswordChangedEmail(user) {
  const name = user.displayName || 'there';
  const when = new Date().toLocaleString('en-GB', { timeZone: 'Asia/Karachi', dateStyle: 'medium', timeStyle: 'short' });
  await send(user.email, 'Your NutriLens password was changed',
    `Hi ${name},\n\nThe password of your NutriLens account was changed on ${when} (Pakistan time). If this was not you, reset your password from the app right away.`,
    layout({
      preview: 'The password of your NutriLens account was changed.',
      icon: '&#128274;',
      title: 'Your password was changed',
      name,
      paragraphs: [`The password of your NutriLens account was changed on <b style="color:${C.ink}">${when}</b> (Pakistan time).`, 'If you did this, you are all set. You do not need to do anything.'],
      extra: row(note('Was this not you?', 'Open NutriLens, tap <b>Forgot password?</b> on the login screen and set a new password right away.')),
      footer: 'You got this email because the password of your NutriLens account was changed.',
    }));
}
