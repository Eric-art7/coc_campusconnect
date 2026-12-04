"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.generateZoomSignature = void 0;
const functions = __importStar(require("firebase-functions"));
const admin = __importStar(require("firebase-admin"));
const jwt = __importStar(require("jsonwebtoken"));
const cors_1 = __importDefault(require("cors"));
admin.initializeApp();
const corsHandler = (0, cors_1.default)({ origin: true });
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
exports.generateZoomSignature = functions.https.onRequest((req, res) => {
    return corsHandler(req, res, async () => {
        var _a, _b, _c, _d;
        if (req.method !== "POST") {
            res.status(405).send({ error: "Method not allowed. Use POST." });
            return;
        }
        const { meetingNumber, role = 0 } = req.body;
        if (!meetingNumber) {
            res.status(400).send({ error: "meetingNumber is required." });
            return;
        }
        const sdkKey = (_b = (_a = functions.config().zoom) === null || _a === void 0 ? void 0 : _a.sdk_key) !== null && _b !== void 0 ? _b : process.env.ZOOM_SDK_KEY;
        const sdkSecret = (_d = (_c = functions.config().zoom) === null || _c === void 0 ? void 0 : _c.sdk_secret) !== null && _d !== void 0 ? _d : process.env.ZOOM_SDK_SECRET;
        if (!sdkKey || !sdkSecret) {
            res.status(500).send({
                error: "Zoom SDK credentials not configured. Set zoom.sdk_key and zoom.sdk_secret.",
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
            const signOptions = {
                algorithm: "HS256",
            };
            const signature = jwt.sign(payload, sdkSecret, signOptions);
            res.status(200).send({ signature });
        }
        catch (err) {
            functions.logger.error("Zoom signature error", err);
            res.status(500).send({ error: "Failed to generate Zoom signature." });
        }
    });
});
//# sourceMappingURL=index.js.map