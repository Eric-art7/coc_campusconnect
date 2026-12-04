import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import * as jwt from "jsonwebtoken";
import cors from "cors";

admin.initializeApp();

const corsHandler = cors({ origin: true });

/**
 * Generates a Zoom Meeting SDK signature (JWT) for a given meeting.
 *
 * The Flutter app calls this HTTPS function before joining a Zoom meeting so
 * the native Zoom SDK can authenticate. Zoom requires an SDK Key + SDK Secret
 * from the Zoom App Marketplace (Develop -> Build App -> General App ->
 * Meeting SDK -> Credentials).
 *
 * Set these as function env vars:
 *   firebase functions:config:set zoom.sdk_key="YOUR_SDK_KEY"
 *   firebase functions:config:set zoom.sdk_secret="YOUR_SDK_SECRET"
 *
 * Request body: { meetingNumber: string, role?: number }
 *   role: 0 = participant, 1 = host/co-host (default 0)
 * Response: { signature: string }
 */
export const generateZoomSignature = functions.https.onRequest((req, res) => {
  return corsHandler(req, res, async () => {
    if (req.method !== "POST") {
      res.status(405).send({ error: "Method not allowed. Use POST." });
      return;
    }

    const { meetingNumber, role = 0 } = req.body as {
      meetingNumber?: string;
      role?: number;
    };

    if (!meetingNumber) {
      res.status(400).send({ error: "meetingNumber is required." });
      return;
    }

    const sdkKey = functions.config().zoom?.sdk_key ?? process.env.ZOOM_SDK_KEY;
    const sdkSecret =
      functions.config().zoom?.sdk_secret ?? process.env.ZOOM_SDK_SECRET;

    if (!sdkKey || !sdkSecret) {
      res.status(500).send({
        error:
          "Zoom SDK credentials not configured. Set zoom.sdk_key and zoom.sdk_secret.",
      });
      return;
    }

    try {
      const now = Math.floor(Date.now() / 1000) - 30;
      const exp = now + 60 * 60 * 2; // 2 hours

      const payload = {
        sdkKey,
        mn: meetingNumber,
        role,
        iat: now,
        exp,
        tokenExp: exp,
      };

      const signOptions: jwt.SignOptions = {
        algorithm: "HS256",
      };

      const signature = jwt.sign(payload, sdkSecret, signOptions);

      res.status(200).send({ signature });
    } catch (err: unknown) {
      functions.logger.error("Zoom signature error", err);
      res.status(500).send({ error: "Failed to generate Zoom signature." });
    }
  });
});