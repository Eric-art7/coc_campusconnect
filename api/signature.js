const jwt = require('jsonwebtoken');

const firebaseProjectId = 'compusconnect-6a4b8';
// This is the Firebase web API key already shipped in the Flutter client.
const firebaseWebApiKey =
  process.env.FIREBASE_WEB_API_KEY || 'AIzaSyBKiQ1VLd4UjVpbVBmAhpvOWa8y0pStgbM';
const appOrigin = 'https://compusconnect-6a4b8.web.app';

function isAllowedOrigin(origin) {
  return (
    origin === appOrigin ||
    /^http:\/\/(localhost|127\.0\.0\.1):\d+$/.test(origin)
  );
}

function firestoreField(document, name) {
  return document.fields?.[name];
}

function sendError(res, status, message) {
  return res.status(status).json({ error: message });
}

module.exports = async (req, res) => {
  const origin = req.headers.origin;
  const allowedOrigin = !origin || isAllowedOrigin(origin);

  if (origin && allowedOrigin) {
    res.setHeader('Access-Control-Allow-Origin', origin);
    res.setHeader('Vary', 'Origin');
  }
  res.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type');

  if (req.method === 'OPTIONS') {
    return res.status(allowedOrigin ? 204 : 403).end();
  }

  if (origin && !allowedOrigin) {
    return sendError(res, 403, 'Origin not allowed.');
  }

  if (req.method !== 'POST') {
    return sendError(res, 405, 'Method not allowed. Use POST.');
  }

  const { meetingNumber, roomId } = req.body || {};
  if (
    typeof meetingNumber !== 'string' ||
    !/^\d{9,11}$/.test(meetingNumber) ||
    typeof roomId !== 'string' ||
    roomId.length === 0 ||
    roomId.length > 128 ||
    roomId.includes('/')
  ) {
    return sendError(res, 400, 'A valid roomId and meetingNumber are required.');
  }

  const tokenMatch = /^Bearer\s+(.+)$/i.exec(req.headers.authorization || '');
  if (!tokenMatch) {
    return sendError(res, 401, 'Sign in is required.');
  }

  const sdkKey = process.env.ZOOM_SDK_KEY;
  const sdkSecret = process.env.ZOOM_SDK_SECRET;
  if (!sdkKey || !sdkSecret) {
    console.error('Zoom API configuration is missing.');
    return sendError(res, 500, 'Zoom signature service is not configured.');
  }

  const idToken = tokenMatch[1];

  try {
    const authResponse = await fetch(
      `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${encodeURIComponent(firebaseWebApiKey)}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ idToken }),
      }
    );

    if (authResponse.status === 400 || authResponse.status === 401) {
      return sendError(res, 401, 'Sign in again to join this meeting.');
    }
    if (!authResponse.ok) {
      throw new Error(`Firebase token verification failed (${authResponse.status}).`);
    }

    const authData = await authResponse.json();
    const uid = authData.users?.[0]?.localId;
    if (typeof uid !== 'string' || uid.length === 0) {
      return sendError(res, 401, 'Sign in again to join this meeting.');
    }

    const roomUrl =
      `https://firestore.googleapis.com/v1/projects/${firebaseProjectId}` +
      `/databases/(default)/documents/studyRooms/${encodeURIComponent(roomId)}`;
    const roomResponse = await fetch(roomUrl, {
      headers: { Authorization: `Bearer ${idToken}` },
    });

    if (roomResponse.status === 404) {
      return sendError(res, 404, 'Study room not found.');
    }
    if (roomResponse.status === 401 || roomResponse.status === 403) {
      return sendError(res, 403, 'You cannot access this study room.');
    }
    if (!roomResponse.ok) {
      throw new Error(`Study room lookup failed (${roomResponse.status}).`);
    }

    const room = await roomResponse.json();
    const ownerId = firestoreField(room, 'ownerId')?.stringValue;
    const meetingProvider = firestoreField(room, 'meetingProvider')?.stringValue;
    const roomMeetingNumber = firestoreField(room, 'zoomMeetingId')?.stringValue;
    const memberIds =
      firestoreField(room, 'memberIds')?.arrayValue?.values?.map(
        (member) => member.stringValue
      ) || [];

    if (
      meetingProvider !== 'zoom' ||
      roomMeetingNumber !== meetingNumber ||
      (ownerId !== uid && !memberIds.includes(uid))
    ) {
      return sendError(res, 403, 'You cannot access this Zoom meeting.');
    }

    const role = ownerId === uid ? 1 : 0;
    const iat = Math.round(Date.now() / 1000) - 30;
    const exp = iat + 60 * 60 * 2;
    const payload = {
      sdkKey,
      mn: meetingNumber,
      role,
      iat,
      exp,
      appKey: sdkKey,
      tokenExp: exp,
    };
    const signature = jwt.sign(payload, sdkSecret, { algorithm: 'HS256' });

    return res.status(200).json({ signature });
  } catch (error) {
    console.error('Zoom signature request failed', error);
    return sendError(res, 500, 'Failed to generate Zoom signature.');
  }
};
