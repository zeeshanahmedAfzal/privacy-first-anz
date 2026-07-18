/**
 * ╔══════════════════════════════════════════════════════════╗
 * ║        Privacy First — Notification Engine v2           ║
 * ║        Runs FREE on GitHub Actions (Ubuntu runner)      ║
 * ╚══════════════════════════════════════════════════════════╝
 *
 * Flow:
 *   1. Read alertId, qrToken, alertType from environment
 *   2. Fetch alert document from Firestore /alerts/{alertId}
 *   3. Fetch owner private data from /vehicles_private/{qrToken}
 *   4. Fan-out FCM push to ALL registered device tokens
 *   5. Send HTML email via Gmail SMTP
 *   6. Write one notification_log per channel to Firestore
 *   7. Update alert status → 'notified' or 'failed'
 *
 * GitHub Secrets required:
 *   FIREBASE_SERVICE_ACCOUNT_JSON   — full JSON from Firebase Console
 *   GMAIL_USER                      — sender Gmail address
 *   GMAIL_APP_PASSWORD              — Gmail App Password (not account password)
 *   FAST2SMS_API_KEY                — (optional) for SMS channel
 */

'use strict';

const admin      = require('firebase-admin');
const nodemailer = require('nodemailer');
const https      = require('https');
const crypto     = require('crypto');

// ─── 1. Read inputs from GitHub Actions environment ───────────────────────────
const ALERT_ID   = (process.env.ALERT_ID   || '').trim();
const QR_TOKEN   = (process.env.QR_TOKEN   || '').trim();
const ALERT_TYPE = (process.env.ALERT_TYPE || '').trim();

const GMAIL_USER   = (process.env.GMAIL_USER          || '').trim();
const GMAIL_PASS   = (process.env.GMAIL_APP_PASSWORD  || '').trim();
const FAST2SMS_KEY = (process.env.FAST2SMS_API_KEY    || '').trim();

if (!QR_TOKEN || !ALERT_TYPE) {
  console.error('[FATAL] Missing QR_TOKEN or ALERT_TYPE — aborting');
  process.exit(1);
}

// ─── 2. Firebase Admin init ───────────────────────────────────────────────────
const SVC_JSON = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
if (!SVC_JSON) {
  console.error('[FATAL] FIREBASE_SERVICE_ACCOUNT_JSON secret not set');
  process.exit(1);
}

admin.initializeApp({
  credential: admin.credential.cert(JSON.parse(SVC_JSON)),
  projectId: 'privacy--first',
});

const db        = admin.firestore();
const messaging = admin.messaging();

// ─── 3. Alert metadata ────────────────────────────────────────────────────────
const ALERT_DEFS = {
  'Wrong Parking': {
    icon: '🚗', emoji: '🚗', color: '#f59e0b', emergency: false,
    title:   '🚗 Wrong Parking Alert',
    body:    'Your vehicle is reported as wrongly parked or blocking a pathway.',
    sms:     '[Privacy First] 🚗 Your vehicle is WRONGLY PARKED. Please move it now.',
    subject: '🚗 Wrong Parking Alert — Privacy First',
    detail:  'A passerby reported your vehicle is <strong>parked incorrectly</strong> or <strong>blocking a pathway</strong>. Please move your vehicle immediately.',
  },
  'Window Open': {
    icon: '🪟', emoji: '🪟', color: '#06b6d4', emergency: false,
    title:   '🪟 Window Open Alert',
    body:    'A passerby noticed your vehicle window is left open.',
    sms:     '[Privacy First] 🪟 Your vehicle WINDOW IS OPEN — check it now to prevent theft.',
    subject: '🪟 Vehicle Window Open — Privacy First',
    detail:  'Someone noticed your vehicle <strong>window is left open</strong>. This is a potential theft risk.',
  },
  'Lights On': {
    icon: '💡', emoji: '💡', color: '#eab308', emergency: false,
    title:   '💡 Vehicle Lights Left On',
    body:    'Your vehicle lights are on — your battery may drain!',
    sms:     '[Privacy First] 💡 Your vehicle LIGHTS ARE ON. Turn them off to save your battery!',
    subject: '💡 Vehicle Lights Left On — Privacy First',
    detail:  'Your vehicle <strong>lights or cabin lights are left on</strong>. Your battery may drain.',
  },
  'Emergency Assist': {
    icon: '🚨', emoji: '🚨', color: '#ef4444', emergency: true,
    title:   '🚨 EMERGENCY ASSIST ALERT',
    body:    'Immediate assistance requested for your vehicle! Emergency contacts are being notified.',
    sms:     '[Privacy First] 🚨 EMERGENCY: Your vehicle needs URGENT help! Respond immediately.',
    emergencySms: '[Privacy First] 🚨 EMERGENCY: Your contact\'s vehicle needs URGENT help! Please reach them NOW.',
    subject: '🚨 EMERGENCY ALERT — Privacy First — Respond Immediately',
    detail:  'A passerby triggered an <strong>EMERGENCY ASSIST</strong> alert for your vehicle. Please respond immediately and contact emergency services if needed.',
  },
};

function getAlert(alertType) {
  return ALERT_DEFS[alertType] || {
    icon: '⚠️', emoji: '⚠️', color: '#9E00FF', emergency: false,
    title:   `⚠️ Alert: ${alertType}`,
    body:    `An alert was reported for your vehicle.`,
    sms:     `[Privacy First] ⚠️ Alert '${alertType}' reported for your vehicle.`,
    subject: `⚠️ Vehicle Alert: ${alertType} — Privacy First`,
    detail:  `An alert of type <strong>${alertType}</strong> was reported for your vehicle.`,
  };
}

// ─── 4. Send FCM Push to all device tokens ────────────────────────────────────
async function sendFcmPush({ tokens, alert, vehiclePlate, vehicleModel, alertId }) {
  if (!tokens || tokens.length === 0) {
    return { sent: 0, failed: 0, skipped: true, reason: 'No FCM tokens registered' };
  }

  const notification = {
    title: alert.title,
    body: `${vehiclePlate ? `[${vehiclePlate}] ` : ''}${alert.body}`,
  };

  const data = {
    alertId,
    qrToken: QR_TOKEN,
    alertType: ALERT_TYPE,
    click_action: 'FLUTTER_NOTIFICATION_CLICK',
  };

  let sent = 0;
  let failed = 0;
  const invalidTokens = [];

  // Send to each token individually so we can handle invalid token errors per-device
  for (const tokenObj of tokens) {
    const token = typeof tokenObj === 'string' ? tokenObj : tokenObj.token;
    if (!token) continue;

    try {
      const message = {
        token,
        notification,
        data,
        android: {
          priority: 'high',
          notification: { color: alert.color, icon: 'notification_icon' },
        },
        apns: {
          payload: { aps: { sound: 'default', badge: 1 } },
        },
        webpush: {
          notification: {
            title: notification.title,
            body: notification.body,
            icon: '/favicon.png',
            badge: '/favicon.png',
            vibrate: alert.emergency ? [300, 100, 300, 100, 300] : [200, 100, 200],
          },
          fcmOptions: { link: 'https://privacy--first.web.app/' },
        },
      };

      const msgId = await messaging.send(message);
      console.log(`  [FCM ✅] Token ${token.slice(0, 10)}... → msgId: ${msgId}`);
      sent++;
    } catch (err) {
      const code = err.code || '';
      if (
        code.includes('registration-token-not-registered') ||
        code.includes('invalid-registration-token')
      ) {
        console.warn(`  [FCM ⚠️] Invalid token removed: ${token.slice(0, 10)}...`);
        invalidTokens.push(token);
      } else {
        console.error(`  [FCM ❌] Token ${token.slice(0, 10)}... error: ${err.message}`);
      }
      failed++;
    }
  }

  // Clean up stale/invalid tokens from Firestore
  if (invalidTokens.length > 0) {
    await cleanupInvalidTokens(invalidTokens);
  }

  return { sent, failed, skipped: false };
}

async function cleanupInvalidTokens(invalidTokens) {
  try {
    const snapshot = await db
      .collection('vehicles_private')
      .doc(QR_TOKEN)
      .collection('fcm_tokens')
      .get();

    const batch = db.batch();
    for (const doc of snapshot.docs) {
      const token = doc.data().token;
      if (invalidTokens.includes(token)) {
        batch.delete(doc.ref);
        console.log(`  [FCM CLEANUP] Removed stale token doc: ${doc.id}`);
      }
    }
    await batch.commit();
  } catch (e) {
    console.warn('[FCM CLEANUP] Failed:', e.message);
  }
}

// ─── 5. Build HTML email ──────────────────────────────────────────────────────
function buildEmailHtml({ alert, vehiclePlate, vehicleModel, alertId, optionalMessage, timestamp }) {
  const timeStr = timestamp
    ? new Date(timestamp).toLocaleString('en-IN', { timeZone: 'Asia/Kolkata' })
    : new Date().toLocaleString('en-IN', { timeZone: 'Asia/Kolkata' });

  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${alert.subject}</title>
</head>
<body style="margin:0;padding:20px 0;background:#0a0a0f;font-family:'Segoe UI',Arial,sans-serif;">
  <div style="max-width:540px;margin:0 auto;background:#111118;border-radius:16px;overflow:hidden;border:1px solid #1e1e2e;">

    <!-- Header -->
    <div style="background:linear-gradient(135deg,${alert.color}30,${alert.color}50);padding:32px 28px;text-align:center;border-bottom:1px solid ${alert.color}40;">
      <div style="font-size:52px;margin-bottom:10px;">${alert.icon}</div>
      <div style="color:${alert.color};font-size:10px;font-weight:700;letter-spacing:3px;text-transform:uppercase;margin-bottom:8px;">PRIVACY FIRST · VEHICLE ALERT</div>
      <h1 style="color:#ffffff;font-size:22px;margin:0;font-weight:700;line-height:1.3;">${alert.title}</h1>
    </div>

    <!-- Vehicle Info -->
    <div style="padding:20px 28px;background:#0d0d15;border-bottom:1px solid #1e1e2e;display:flex;gap:12px;">
      <div style="flex:1;background:${alert.color}15;border:1px solid ${alert.color}40;border-radius:10px;padding:14px;text-align:center;">
        <div style="color:#666;font-size:10px;text-transform:uppercase;letter-spacing:2px;margin-bottom:4px;">Vehicle</div>
        <div style="color:#fff;font-size:22px;font-weight:800;letter-spacing:3px;">${vehiclePlate || '—'}</div>
        ${vehicleModel ? `<div style="color:#888;font-size:12px;margin-top:2px;">${vehicleModel}</div>` : ''}
      </div>
      <div style="flex:1;background:#ffffff08;border:1px solid #1e1e2e;border-radius:10px;padding:14px;text-align:center;">
        <div style="color:#666;font-size:10px;text-transform:uppercase;letter-spacing:2px;margin-bottom:4px;">Time (IST)</div>
        <div style="color:#c0c0d0;font-size:12px;font-weight:600;">${timeStr}</div>
      </div>
    </div>

    <!-- Alert Body -->
    <div style="padding:24px 28px;">
      <p style="color:#c0c0d0;font-size:15px;line-height:1.7;margin:0 0 20px;">${alert.detail}</p>

      ${optionalMessage ? `
      <div style="background:#ffffff08;border-left:3px solid ${alert.color};padding:12px 16px;border-radius:0 8px 8px 0;margin-bottom:20px;">
        <div style="color:#888;font-size:11px;text-transform:uppercase;letter-spacing:1px;margin-bottom:4px;">Scanner's Note</div>
        <p style="color:#d0d0e0;font-size:14px;margin:0;font-style:italic;">"${optionalMessage}"</p>
      </div>` : ''}

      <div style="background:${alert.color}12;border:1px solid ${alert.color}30;border-radius:10px;padding:14px 16px;margin-bottom:20px;">
        <p style="color:${alert.color};font-size:13px;font-weight:600;margin:0;">
          🔒 Privacy Protected — Your phone number was never shared with the scanner.
          This alert was routed anonymously through your QR code.
        </p>
      </div>

      <a href="https://privacy--first.web.app" style="display:block;background:linear-gradient(135deg,${alert.color},${alert.color}cc);color:#fff;text-align:center;padding:14px;border-radius:10px;text-decoration:none;font-weight:700;font-size:15px;letter-spacing:0.5px;">
        Open Privacy First Dashboard →
      </a>
    </div>

    <!-- Footer -->
    <div style="padding:16px 28px;background:#0a0a0f;text-align:center;border-top:1px solid #1e1e2e;">
      <p style="color:#444;font-size:11px;margin:0;line-height:1.6;">
        Privacy First · Vehicle Safety Platform<br>
        Alert ID: <code style="color:#555;">${alertId || 'N/A'}</code><br>
        <a href="https://privacy--first.web.app" style="color:#9E00FF;text-decoration:none;">privacy--first.web.app</a>
      </p>
    </div>
  </div>
</body>
</html>`;
}

// ─── 6. Send Gmail email ──────────────────────────────────────────────────────
async function sendEmail({ to, subject, html, label }) {
  if (!GMAIL_USER || !GMAIL_PASS) {
    console.warn(`  [EMAIL ⚠️] Gmail credentials not configured — skipping`);
    return { sent: false, skipped: true, reason: 'Gmail credentials not set' };
  }

  const transporter = nodemailer.createTransport({
    service: 'gmail',
    auth: { user: GMAIL_USER, pass: GMAIL_PASS },
  });

  const info = await transporter.sendMail({
    from: `"Privacy First Alerts 🛡️" <${GMAIL_USER}>`,
    to,
    subject,
    html,
  });

  console.log(`  [EMAIL ✅] ${label} → ${to.slice(0, 5)}*** · messageId: ${info.messageId}`);
  return { sent: true, messageId: info.messageId };
}

// ─── 7. Send SMS via Fast2SMS ─────────────────────────────────────────────────
function sendSms(phone, message) {
  return new Promise((resolve) => {
    if (!FAST2SMS_KEY) {
      console.warn('  [SMS ⚠️] FAST2SMS_API_KEY not set — skipping SMS');
      return resolve({ skipped: true });
    }

    const digits = phone.replace(/\D/g, '');
    const mobile = digits.length === 12 && digits.startsWith('91') ? digits.slice(2)
                 : digits.length === 11 && digits.startsWith('0')  ? digits.slice(1)
                 : digits;

    if (mobile.length !== 10) {
      console.warn(`  [SMS ⚠️] Cannot normalize phone: "${phone}" — skipping`);
      return resolve({ skipped: true, reason: 'invalid number' });
    }

    const query = new URLSearchParams({ route: 'q', message, numbers: mobile, flash: '0' }).toString();
    const req = https.request(
      { hostname: 'www.fast2sms.com', path: '/dev/bulkV2?' + query, method: 'GET',
        headers: { authorization: FAST2SMS_KEY, 'cache-control': 'no-cache' } },
      (res) => {
        let data = '';
        res.on('data', c => data += c);
        res.on('end', () => {
          try {
            const p = JSON.parse(data);
            if (p.return) { console.log(`  [SMS ✅] to ${mobile.slice(0,4)}XXXXXX`); resolve({ sent: true }); }
            else { console.error('  [SMS ❌]', p.message); resolve({ failed: true, error: p.message }); }
          } catch (e) { resolve({ failed: true, error: e.message }); }
        });
      }
    );
    req.on('error', (e) => resolve({ failed: true, error: e.message }));
    req.end();
  });
}

// ─── 8. Write notification_log to Firestore ───────────────────────────────────
async function writeLog({ alertId, vehicleId, ownerUid, channel, status, error }) {
  try {
    const logId = crypto.randomUUID();
    await db.collection('notification_logs').doc(logId).set({
      notificationId: logId,
      alertId: alertId || QR_TOKEN,
      vehicleId,
      ownerUid: ownerUid || '',
      channel,
      status,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      ...(error ? { error: String(error).slice(0, 500) } : {}),
    });
    console.log(`  [LOG ✅] ${channel}/${status} → /notification_logs/${logId}`);
  } catch (e) {
    console.warn(`  [LOG ❌] Failed to write log: ${e.message}`);
  }
}

// ─── 9. Update alert status in Firestore ─────────────────────────────────────
async function updateAlertStatus(alertId, status) {
  if (!alertId || alertId.startsWith('local_')) return;
  try {
    await db.collection('alerts').doc(alertId).update({
      status,
      processedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (e) {
    console.warn(`  [ALERT UPDATE] Failed: ${e.message}`);
  }
}

// ─── 10. MAIN ─────────────────────────────────────────────────────────────────
async function main() {
  console.log('\n╔═══════════════════════════════════════════╗');
  console.log('║   Privacy First — Notification Engine    ║');
  console.log('╚═══════════════════════════════════════════╝');
  console.log(`  alertType : ${ALERT_TYPE}`);
  console.log(`  qrToken   : ${QR_TOKEN.slice(0, 8)}...`);
  console.log(`  alertId   : ${ALERT_ID || '(not provided)'}\n`);

  const alert = getAlert(ALERT_TYPE);
  const alertId = ALERT_ID || null;

  // ── Fetch private owner data ──
  const privateSnap = await db.collection('vehicles_private').doc(QR_TOKEN).get();
  if (!privateSnap.exists) {
    console.error(`[SECURITY] No vehicle found for token: ${QR_TOKEN.slice(0, 8)}...`);
    process.exit(1);
  }
  const priv = privateSnap.data();
  const ownerUid    = priv.ownerUid    || priv.uid   || '';
  const ownerEmail  = priv.ownerEmail  || priv.email || '';
  const ownerPhone  = priv.ownerPhone  || priv.phone || '';
  const emergencyContacts = priv.emergencyContacts || [];

  // ── Fetch ALL FCM tokens from subcollection ──
  const tokenSnap = await db
    .collection('vehicles_private').doc(QR_TOKEN)
    .collection('fcm_tokens').get();
  const fcmTokens = tokenSnap.docs.map(d => d.data());
  // Also include legacy top-level fcmToken field for backwards compat
  if (priv.fcmToken && !fcmTokens.find(t => t.token === priv.fcmToken)) {
    fcmTokens.push({ token: priv.fcmToken, platform: 'legacy' });
  }
  console.log(`  Found ${fcmTokens.length} FCM token(s)`);

  // ── Fetch public vehicle info for display ──
  const pubSnap = await db.collection('vehicles').doc(QR_TOKEN).get();
  const pub = pubSnap.exists ? pubSnap.data() : {};
  const vehiclePlate = pub.vehiclePlate || pub.licensePlate || pub.plate || '';
  const vehicleModel = pub.vehicleModel || pub.vehicleType  || pub.model || '';

  // ── Fetch alert optional message if alertId provided ──
  let optionalMessage = null;
  let alertTimestamp  = null;
  if (alertId && !alertId.startsWith('local_')) {
    const alertSnap = await db.collection('alerts').doc(alertId).get();
    if (alertSnap.exists) {
      const ad = alertSnap.data();
      optionalMessage = ad.optionalMessage || null;
      alertTimestamp  = ad.createdAt?.toDate?.() || null;
    }
  }

  const results = [];

  // ════════════════════════════════════════════════════
  // CHANNEL 1: FCM Push Notifications
  // ════════════════════════════════════════════════════
  console.log('\n📱 Sending FCM Push Notifications...');
  const fcmResult = await sendFcmPush({
    tokens: fcmTokens,
    alert,
    vehiclePlate,
    vehicleModel,
    alertId,
  });

  if (fcmResult.skipped) {
    console.log(`  [FCM] Skipped: ${fcmResult.reason}`);
    await writeLog({ alertId, vehicleId: QR_TOKEN, ownerUid, channel: 'push', status: 'skipped', error: fcmResult.reason });
    results.push(`📵 FCM skipped (${fcmResult.reason})`);
  } else {
    const status = fcmResult.sent > 0 ? 'sent' : 'failed';
    await writeLog({ alertId, vehicleId: QR_TOKEN, ownerUid, channel: 'push', status,
      error: fcmResult.failed > 0 ? `${fcmResult.failed} token(s) failed` : undefined });
    results.push(`📱 FCM: ${fcmResult.sent} sent, ${fcmResult.failed} failed`);
  }

  // ════════════════════════════════════════════════════
  // CHANNEL 2: Email Notifications
  // ════════════════════════════════════════════════════
  console.log('\n📧 Sending Email Notification...');
  const emailHtml = buildEmailHtml({ alert, vehiclePlate, vehicleModel, alertId, optionalMessage, timestamp: alertTimestamp });

  if (ownerEmail) {
    try {
      await sendEmail({ to: ownerEmail, subject: alert.subject, html: emailHtml, label: 'Owner' });
      await writeLog({ alertId, vehicleId: QR_TOKEN, ownerUid, channel: 'email', status: 'sent' });
      results.push('📧 Email sent to owner');
    } catch (e) {
      console.error(`  [EMAIL ❌] ${e.message}`);
      await writeLog({ alertId, vehicleId: QR_TOKEN, ownerUid, channel: 'email', status: 'failed', error: e.message });
      results.push(`📧 Email failed: ${e.message}`);
    }
  } else {
    await writeLog({ alertId, vehicleId: QR_TOKEN, ownerUid, channel: 'email', status: 'skipped', error: 'No email stored' });
    results.push('📧 Email skipped: no owner email');
  }

  // ════════════════════════════════════════════════════
  // CHANNEL 3: SMS (Fast2SMS — optional)
  // ════════════════════════════════════════════════════
  if (FAST2SMS_KEY && ownerPhone) {
    console.log('\n📲 Sending SMS...');
    const smsResult = await sendSms(ownerPhone, alert.sms);
    const status = smsResult.sent ? 'sent' : smsResult.skipped ? 'skipped' : 'failed';
    await writeLog({ alertId, vehicleId: QR_TOKEN, ownerUid, channel: 'sms', status, error: smsResult.error });
    results.push(`📲 SMS: ${status}`);
  }

  // ════════════════════════════════════════════════════
  // EMERGENCY: Notify all emergency contacts
  // ════════════════════════════════════════════════════
  if (alert.emergency && emergencyContacts.length > 0) {
    console.log(`\n🚨 Notifying ${emergencyContacts.length} emergency contact(s)...`);

    const emergencyHtml = buildEmailHtml({
      alert: {
        ...alert,
        title: '🚨 Your Contact Needs Emergency Help!',
        detail: 'A vehicle registered to one of your contacts triggered an <strong>EMERGENCY ASSIST</strong> alert. Please check on them immediately.',
      },
      vehiclePlate, vehicleModel, alertId, optionalMessage, timestamp: alertTimestamp,
    });

    for (const contact of emergencyContacts) {
      const emailMatch = contact.match(/[\w.+-]+@[\w-]+\.[\w.]+/);
      const phoneMatch = contact.match(/(\+?(?:91)?[6-9]\d{9})/);

      if (emailMatch && GMAIL_USER) {
        try {
          await sendEmail({
            to: emailMatch[0],
            subject: '🚨 EMERGENCY — Your Contact Needs Help — Privacy First',
            html: emergencyHtml,
            label: 'Emergency Contact',
          });
          await writeLog({ alertId, vehicleId: QR_TOKEN, ownerUid, channel: 'email', status: 'sent' });
        } catch (e) {
          await writeLog({ alertId, vehicleId: QR_TOKEN, ownerUid, channel: 'email', status: 'failed', error: e.message });
        }
      }

      if (phoneMatch && FAST2SMS_KEY) {
        const smsResult = await sendSms(phoneMatch[1], alert.emergencySms || alert.sms);
        const status = smsResult.sent ? 'sent' : smsResult.skipped ? 'skipped' : 'failed';
        await writeLog({ alertId, vehicleId: QR_TOKEN, ownerUid, channel: 'sms', status, error: smsResult.error });
      }
    }
  }

  // ── Update alert status ──
  const anySuccess = results.some(r => r.includes('sent') || r.includes('✅'));
  await updateAlertStatus(alertId, anySuccess ? 'notified' : 'failed');

  // ── Summary ──
  console.log('\n╔═══════════════════════════════════╗');
  console.log('║         Dispatch Summary           ║');
  console.log('╚═══════════════════════════════════╝');
  results.forEach(r => console.log('  ' + r));
  console.log('\n✅ Notification engine complete.\n');
}

main().catch(err => {
  console.error('\n[FATAL]', err.message, '\n', err.stack);
  process.exit(1);
});
