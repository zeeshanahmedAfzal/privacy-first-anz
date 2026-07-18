"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.sendVehicleNotification = void 0;
const https_1 = require("firebase-functions/v2/https");
const params_1 = require("firebase-functions/params");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");
const https = require("https");
// Initialize Firebase Admin SDK
admin.initializeApp();
// Environment params — set these via: firebase functions:config:set twilio.sid=ACxxx twilio.token=xxx twilio.from=+1xxx
const TWILIO_ACCOUNT_SID = (0, params_1.defineString)("TWILIO_ACCOUNT_SID", { default: "" });
const TWILIO_AUTH_TOKEN = (0, params_1.defineString)("TWILIO_AUTH_TOKEN", { default: "" });
const TWILIO_FROM_NUMBER = (0, params_1.defineString)("TWILIO_FROM_NUMBER", { default: "" });
/** Send SMS via Twilio REST API (no SDK needed — pure HTTPS) */
function sendSms(to, body, accountSid, authToken, from) {
    return new Promise((resolve, reject) => {
        // Normalize Indian phone numbers to E.164 format (+91XXXXXXXXXX)
        const normalized = to.replace(/[^\d+]/g, "");
        const e164 = normalized.startsWith("+") ? normalized : `+91${normalized.replace(/^0+/, "")}`;
        const postData = new URLSearchParams({
            To: e164,
            From: from,
            Body: body,
        }).toString();
        const options = {
            hostname: "api.twilio.com",
            path: `/2010-04-01/Accounts/${accountSid}/Messages.json`,
            method: "POST",
            headers: {
                "Content-Type": "application/x-www-form-urlencoded",
                "Content-Length": Buffer.byteLength(postData),
                "Authorization": "Basic " + Buffer.from(`${accountSid}:${authToken}`).toString("base64"),
            },
        };
        const req = https.request(options, (res) => {
            let data = "";
            res.on("data", (chunk) => { data += chunk; });
            res.on("end", () => {
                const parsed = JSON.parse(data);
                if (parsed.sid) {
                    logger.info(`[SMS SENT] to ${e164}, SID: ${parsed.sid}`);
                    resolve();
                }
                else {
                    logger.error(`[SMS FAILED] to ${e164}`, parsed);
                    reject(new Error(parsed.message || "SMS send failed"));
                }
            });
        });
        req.on("error", (e) => reject(e));
        req.write(postData);
        req.end();
    });
}
/**
 * HTTPS Callable Cloud Function to notify a vehicle owner using an anonymized QR Token.
 *
 * Flow:
 * 1. Validate parameters.
 * 2. Look up private owner details securely from /vehicles_private/{qrToken}.
 * 3. Build alert message based on alertType.
 * 4. PRIMARY: Send SMS to owner's phone via Twilio (works without app install).
 * 5. SECONDARY: Send FCM push notification if owner has an active device token.
 * 6. EMERGENCY: Also notify all emergency contacts via SMS.
 * 7. Log transaction and return success.
 */
exports.sendVehicleNotification = (0, https_1.onCall)(async (request) => {
    const { qrToken, alertType } = request.data;
    // 1. Validate parameters
    if (!qrToken || typeof qrToken !== "string" || qrToken.trim() === "") {
        throw new https_1.HttpsError("invalid-argument", "The function must be called with a valid 'qrToken' string.");
    }
    if (!alertType || typeof alertType !== "string" || alertType.trim() === "") {
        throw new https_1.HttpsError("invalid-argument", "The function must be called with a valid 'alertType' string.");
    }
    const twilioSid = TWILIO_ACCOUNT_SID.value();
    const twilioToken = TWILIO_AUTH_TOKEN.value();
    const twilioFrom = TWILIO_FROM_NUMBER.value();
    const twilioEnabled = twilioSid && twilioToken && twilioFrom;
    try {
        const db = admin.firestore();
        // 2. Fetch private owner data
        const privateRef = db.collection("vehicles_private").doc(qrToken);
        const privateDoc = await privateRef.get();
        if (!privateDoc.exists) {
            logger.warn(`Security Warning: Lookup failed for non-existent token: ${qrToken}`);
            throw new https_1.HttpsError("not-found", "Vehicle information not found.");
        }
        const privateData = privateDoc.data();
        const fcmToken = privateData.fcmToken;
        const ownerPhone = privateData.ownerPhone;
        const ownerEmail = privateData.ownerEmail;
        const emergencyContacts = privateData.emergencyContacts;
        // 3. Build alert message
        let title = "Privacy First Alert";
        let body = "A scanner has sent a notification regarding your vehicle.";
        let smsBody = "";
        let emergencyMode = false;
        switch (alertType) {
            case "Wrong Parking":
                title = "🚗 Wrong Parking Alert";
                body = "Your vehicle is reported as parked incorrectly or blocking a pathway.";
                smsBody = `[Privacy First] 🚗 ALERT: Your vehicle is reported as WRONGLY PARKED or blocking a pathway. Please check it now. Reply STOP to opt out.`;
                break;
            case "Window Open":
                title = "🪟 Open Window Alert";
                body = "A passerby noticed your vehicle window is left open.";
                smsBody = `[Privacy First] 🪟 ALERT: Someone noticed your vehicle WINDOW IS OPEN. Please check your vehicle to prevent theft.`;
                break;
            case "Lights On":
                title = "💡 Vehicle Lights Left On";
                body = "Your vehicle lights are left on. Save your battery!";
                smsBody = `[Privacy First] 💡 ALERT: Your vehicle LIGHTS ARE ON. Please turn them off to save your battery!`;
                break;
            case "Emergency Assist":
                title = "🚨 EMERGENCY ASSIST ALERT 🚨";
                body = "Immediate critical assistance requested for your vehicle!";
                smsBody = `[Privacy First] 🚨 EMERGENCY: Your vehicle needs URGENT ASSISTANCE. A passerby has triggered an emergency alert. Emergency contacts are being notified.`;
                emergencyMode = true;
                break;
            default:
                title = `⚠️ Alert: ${alertType}`;
                body = `An alert of type '${alertType}' was reported for your vehicle.`;
                smsBody = `[Privacy First] ⚠️ Alert: '${alertType}' was reported for your vehicle. Please check it.`;
        }
        const results = [];
        // 4. PRIMARY: Send SMS to owner's phone via Twilio
        if (ownerPhone && twilioEnabled) {
            try {
                await sendSms(ownerPhone, smsBody, twilioSid, twilioToken, twilioFrom);
                results.push(`SMS sent to owner: ${ownerPhone.substring(0, 5)}***`);
            }
            catch (smsErr) {
                logger.error("[SMS ERROR] Failed to send owner SMS", { error: smsErr });
                results.push(`SMS failed: ${smsErr}`);
            }
        }
        else if (ownerPhone && !twilioEnabled) {
            // Twilio not configured — log the intent
            logger.warn(`[SMS SKIPPED] Twilio not configured. Would SMS to: ${ownerPhone.substring(0, 5)}*** — Message: "${smsBody}"`);
            results.push("SMS skipped: Twilio credentials not set");
        }
        else {
            logger.warn("[SMS SKIPPED] No owner phone number stored for this vehicle.");
            results.push("SMS skipped: no phone number");
        }
        // 5. SECONDARY: FCM Push Notification (works when owner has app open/installed)
        if (fcmToken && typeof fcmToken === "string" && fcmToken.trim() !== "") {
            try {
                const message = {
                    token: fcmToken,
                    notification: { title, body },
                    data: {
                        click_action: "FLUTTER_NOTIFICATION_CLICK",
                        qrToken: qrToken,
                        alertType: alertType,
                    },
                    android: {
                        priority: "high",
                        notification: { icon: "notification_icon", color: "#9E00FF" },
                    },
                    apns: {
                        payload: { aps: { sound: "default", badge: 1 } },
                    },
                    webpush: {
                        notification: {
                            title,
                            body,
                            icon: "/favicon.png",
                            badge: "/favicon.png",
                            vibrate: [200, 100, 200],
                        },
                        fcmOptions: {
                            link: `https://privacy--first.web.app/`,
                        },
                    },
                };
                const messageId = await admin.messaging().send(message);
                results.push(`FCM push sent: ${messageId}`);
                logger.info(`[FCM SENT] to device token. MsgId: ${messageId}`);
            }
            catch (fcmErr) {
                logger.error("[FCM ERROR] Failed to send push notification", { error: fcmErr });
                results.push(`FCM failed: ${fcmErr}`);
            }
        }
        else {
            logger.info(`[FCM SKIPPED] Owner has no active FCM token. Email fallback: "${ownerEmail}"`);
            results.push("FCM skipped: no device token");
        }
        // 6. EMERGENCY: Notify all emergency contacts via SMS
        if (emergencyMode && emergencyContacts && emergencyContacts.length > 0 && twilioEnabled) {
            for (const contact of emergencyContacts) {
                // Extract phone number (contacts may be in "Name: +91XXXXXX" format)
                const phoneMatch = contact.match(/(\+?[0-9][\d\s\-().]{6,17})/);
                const contactPhone = phoneMatch ? phoneMatch[1].trim() : null;
                if (contactPhone) {
                    try {
                        const emergencySms = `[Privacy First] 🚨 EMERGENCY: A vehicle (QR token: ${qrToken.substring(0, 8)}...) registered to your contact needs URGENT help. Please respond immediately!`;
                        await sendSms(contactPhone, emergencySms, twilioSid, twilioToken, twilioFrom);
                        results.push(`Emergency SMS sent to: ${contactPhone.substring(0, 5)}***`);
                    }
                    catch (e) {
                        logger.error(`[EMERGENCY SMS FAILED] contact: ${contact}`, { error: e });
                    }
                }
                else {
                    logger.warn(`[EMERGENCY SMS SKIPPED] Cannot parse phone from contact: "${contact}"`);
                }
            }
        }
        else if (emergencyMode && emergencyContacts && emergencyContacts.length > 0 && !twilioEnabled) {
            for (const contact of emergencyContacts) {
                logger.info(`[EMERGENCY SMS SKIPPED — no Twilio] Would notify: "${contact}"`);
            }
        }
        // 7. Log and return
        logger.info("Notification dispatch completed", {
            qrTokenHash: qrToken.substring(0, 5) + "...",
            alertType,
            results,
        });
        return {
            success: true,
            message: "Notification completed successfully.",
            dispatched: results,
        };
    }
    catch (error) {
        if (error instanceof https_1.HttpsError)
            throw error;
        logger.error("Failed to process vehicle notification", {
            errorMessage: error instanceof Error ? error.message : "Unknown error",
            qrToken: qrToken.substring(0, 5) + "...",
        });
        throw new https_1.HttpsError("internal", "An unexpected error occurred while routing the notification.");
    }
});
//# sourceMappingURL=index.js.map