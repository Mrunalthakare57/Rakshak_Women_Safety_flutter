const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const { onObjectFinalized } = require("firebase-functions/v2/storage");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { defineSecret } = require("firebase-functions/params");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();
const messaging = admin.messaging();

// ─── Secrets ───────────────────────────────────────────────
const twilioSid = defineSecret("TWILIO_ACCOUNT_SID");
const twilioToken = defineSecret("TWILIO_AUTH_TOKEN");
const twilioFrom = defineSecret("TWILIO_PHONE_NUMBER");

// ═══════════════════════════════════════════════════════════
// 1. ALERT PROCESSING & BROADCAST
// ═══════════════════════════════════════════════════════════

/**
 * When a new SOS alert is created:
 * 1. Send push notifications to nearby helpers
 * 2. Send SMS to emergency contacts via Twilio
 * 3. Log the alert for analytics
 */
exports.onAlertCreated = onDocumentCreated(
  { document: "alerts/{alertId}", secrets: [twilioSid, twilioToken, twilioFrom] },
  async (event) => {
    const alert = event.data?.data();
    if (!alert) return;

    const alertId = event.params.alertId;
    console.log(`New SOS Alert: ${alertId}`, alert);

    // 1. Get the user who triggered the alert
    const userDoc = await db.collection("users").doc(alert.userId).get();
    const user = userDoc.data();
    if (!user) return;

    // 2. Send push to nearby helpers
    await notifyNearbyHelpers(alert, alertId);

    // 3. Send SMS to emergency contacts via Twilio
    await sendTwilioSms(alert, user);

    // 4. Create notification records
    await createNotificationRecord(alert.userId, {
      type: "sos",
      title: "SOS Alert Sent",
      body: `Your emergency alert has been sent. Help is on the way.`,
      alertId,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      read: false,
    });
  }
);

/**
 * When an alert is updated (e.g., responded to):
 * Notify the original user that help is coming.
 */
exports.onAlertUpdated = onDocumentUpdated(
  "alerts/{alertId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;

    // Alert was just responded to
    if (before.status === "active" && after.status === "responded" && after.responderId) {
      const helperDoc = await db.collection("users").doc(after.responderId).get();
      const helper = helperDoc.data();
      const helperName = helper?.name ?? "A helper";

      // Notify the person in distress
      await createNotificationRecord(after.userId, {
        type: "response",
        title: "Help is on the way!",
        body: `${helperName} is coming to assist you.`,
        alertId: event.params.alertId,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
      });

      // Send push to the user
      const userDoc = await db.collection("users").doc(after.userId).get();
      const user = userDoc.data();
      if (user?.fcmToken) {
        await sendPush(user.fcmToken, "Help is coming!", `${helperName} is on the way to help you.`);
      }

      // Notify helper with confirmation
      await createNotificationRecord(after.responderId, {
        type: "response",
        title: "Alert Accepted",
        body: "You have accepted the SOS alert. Navigate to the person safely.",
        alertId: event.params.alertId,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
      });
    }
  }
);

// ═══════════════════════════════════════════════════════════
// 2. ID VERIFICATION
// ═══════════════════════════════════════════════════════════

/**
 * When a user's gov ID is uploaded, flag for verification.
 * In production, integrate with an ID verification API.
 */
exports.onUserCreated = onDocumentCreated(
  "users/{userId}",
  async (event) => {
    const user = event.data?.data();
    if (!user) return;

    const userId = event.params.userId;
    console.log(`New user registered: ${userId}`);

    // Auto-approve for demo (in production, use ID verification API)
    // For now, just create a welcome notification
    await createNotificationRecord(userId, {
      type: "system",
      title: "Welcome to SafeHer!",
      body: "Your account is being verified. You can start using the app immediately.",
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      read: false,
    });

    // Mark as pending verification
    await db.collection("users").doc(userId).update({
      verificationStatus: "pending",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
);

// ═══════════════════════════════════════════════════════════
// 3. RECORDING UPLOAD PROCESSOR
// ═══════════════════════════════════════════════════════════

/**
 * When a recording is uploaded to Storage, link it to the alert.
 */
exports.onRecordingUploaded = onObjectFinalized(
  { bucket: undefined }, // default bucket
  async (event) => {
    const filePath = event.data.name; // e.g., "recordings/{alertId}/{filename}"
    if (!filePath.startsWith("recordings/")) return;

    const parts = filePath.split("/");
    if (parts.length < 3) return;

    const alertId = parts[1];
    const downloadUrl = `https://storage.googleapis.com/${event.data.bucket}/${filePath}`;

    console.log(`Recording uploaded for alert ${alertId}: ${filePath}`);

    // Add recording URL to the alert document
    await db.collection("alerts").doc(alertId).update({
      recordingUrls: admin.firestore.FieldValue.arrayUnion([downloadUrl]),
    });
  }
);

// ═══════════════════════════════════════════════════════════
// 4. MOVEMENT MONITORING (SCHEDULED)
// ═══════════════════════════════════════════════════════════

/**
 * Run every 5 minutes to check for active alerts that have been
 * open too long without response. Auto-escalate or expire them.
 */
exports.monitorAlerts = onSchedule(
  { schedule: "every 5 minutes", timeZone: "UTC" },
  async () => {
    const fiveMinutesAgo = new Date(Date.now() - 5 * 60 * 1000);
    const thirtyMinutesAgo = new Date(Date.now() - 30 * 60 * 1000);

    const activeAlerts = await db
      .collection("alerts")
      .where("status", "==", "active")
      .get();

    for (const doc of activeAlerts.docs) {
      const alert = doc.data();
      const alertTime = alert.timestamp?.toDate();
      if (!alertTime) continue;

      // Escalate: if active for >5 min without response, re-broadcast
      if (alertTime < fiveMinutesAgo && !alert.escalated) {
        console.log(`Escalating alert ${doc.id}`);
        await notifyNearbyHelpers(alert, doc.id, 20); // wider radius
        await db.collection("alerts").doc(doc.id).update({
          escalated: true,
        });
      }

      // Expire: if active for >30 min, mark as expired
      if (alertTime < thirtyMinutesAgo) {
        console.log(`Expiring alert ${doc.id}`);
        await db.collection("alerts").doc(doc.id).update({
          status: "expired",
        });

        await createNotificationRecord(alert.userId, {
          type: "system",
          title: "Alert Expired",
          body: "Your SOS alert has expired after 30 minutes. If you still need help, trigger a new SOS.",
          alertId: doc.id,
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
          read: false,
        });
      }
    }
  }
);

// ═══════════════════════════════════════════════════════════
// 5. TWILIO SMS INTEGRATION
// ═══════════════════════════════════════════════════════════

async function sendTwilioSms(alert, user) {
  try {
    const twilio = require("twilio")(twilioSid.value(), twilioToken.value());
    const location = alert.location;
    const mapsLink = `https://maps.google.com/?q=${location._latitude},${location._longitude}`;

    const message = `🆘 EMERGENCY: ${user.name} has triggered an SOS alert!\n` +
      `📍 Location: ${mapsLink}\n` +
      `⏰ Time: ${new Date().toISOString()}\n` +
      `Please respond immediately or call emergency services.`;

    // Send to each emergency contact
    const contacts = user.emergencyContacts || [];
    const promises = contacts.map((contact) =>
      twilio.messages.create({
        body: message,
        from: twilioFrom.value(),
        to: contact.phone,
      }).catch((err) => console.error(`SMS failed to ${contact.phone}:`, err))
    );

    await Promise.all(promises);
    console.log(`SMS sent to ${contacts.length} contacts for alert ${alert.id}`);
  } catch (err) {
    console.error("Twilio SMS error:", err);
  }
}

// ═══════════════════════════════════════════════════════════
// HELPER FUNCTIONS
// ═══════════════════════════════════════════════════════════

async function notifyNearbyHelpers(alert, alertId, radiusKm = 10) {
  const location = alert.location;
  if (!location) return;

  const lat = location._latitude || location.latitude;
  const lng = location._longitude || location.longitude;

  // Rough bounding box (1 degree ≈ 111 km)
  const latDelta = radiusKm / 111.0;
  const lngDelta = radiusKm / (111.0 * Math.cos((lat * Math.PI) / 180));

  // Query available helpers
  const helpersSnapshot = await db
    .collection("users")
    .where("mode", "==", "helper")
    .where("helperAvailable", "==", true)
    .get();

  const tokens = [];

  for (const doc of helpersSnapshot.docs) {
    const helper = doc.data();
    if (!helper.lastLocation || !helper.fcmToken) continue;

    const hLat = helper.lastLocation._latitude || helper.lastLocation.latitude;
    const hLng = helper.lastLocation._longitude || helper.lastLocation.longitude;

    if (
      hLat >= lat - latDelta &&
      hLat <= lat + latDelta &&
      hLng >= lng - lngDelta &&
      hLng <= lng + lngDelta
    ) {
      tokens.push(helper.fcmToken);

      // Create notification for helper
      await createNotificationRecord(doc.id, {
        type: "sos",
        title: "🆘 SOS Alert Nearby!",
        body: "Someone near you needs help. Tap to respond.",
        alertId,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
      });
    }
  }

  // Send push notifications
  if (tokens.length > 0) {
    const message = {
      notification: {
        title: "🆘 SOS Alert Nearby!",
        body: "Someone near you needs immediate help. Tap to respond.",
      },
      data: {
        type: "sos_alert",
        alertId,
      },
    };

    // Send to each token individually (multicast has limits)
    const pushPromises = tokens.map((token) =>
      messaging.send({ ...message, token }).catch((err) =>
        console.error(`Push failed for token:`, err.message)
      )
    );

    await Promise.all(pushPromises);
    console.log(`Push sent to ${tokens.length} helpers for alert ${alertId}`);
  }
}

async function sendPush(token, title, body) {
  try {
    await messaging.send({
      notification: { title, body },
      token,
    });
  } catch (err) {
    console.error("Push notification error:", err);
  }
}

async function createNotificationRecord(userId, data) {
  await db.collection("users").doc(userId).collection("notifications").add(data);
}
