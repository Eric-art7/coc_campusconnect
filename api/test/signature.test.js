const assert = require('node:assert/strict');
const test = require('node:test');
const handler = require('../signature');

const originalFetch = global.fetch;
const originalEnv = {
  ZOOM_SDK_KEY: process.env.ZOOM_SDK_KEY,
  ZOOM_SDK_SECRET: process.env.ZOOM_SDK_SECRET,
};
process.env.ZOOM_SDK_KEY = 'test-zoom-key';
process.env.ZOOM_SDK_SECRET = 'test-zoom-secret';

function response(status, data) {
  return {
    ok: status >= 200 && status < 300,
    status,
    json: async () => data,
  };
}

function roomDocument(ownerId, memberIds, zoomMeetingId = '123456789') {
  return {
    fields: {
      ownerId: { stringValue: ownerId },
      meetingProvider: { stringValue: 'zoom' },
      zoomMeetingId: { stringValue: zoomMeetingId },
      memberIds: {
        arrayValue: {
          values: memberIds.map((uid) => ({ stringValue: uid })),
        },
      },
    },
  };
}

function mockFetch({ uid = 'member-1', room, authStatus = 200 }) {
  return async (url, options) => {
    if (url.startsWith('https://identitytoolkit.googleapis.com/')) {
      return response(
        authStatus,
        authStatus === 200 ? { users: [{ localId: uid }] } : {}
      );
    }
    if (url.includes('/documents/studyRooms/')) {
      return response(200, room);
    }
    throw new Error(`Unexpected request: ${url}`);
  };
}

function makeRequest({ uid, room, body, authStatus, origin } = {}) {
  global.fetch = mockFetch({
    uid,
    room: room || roomDocument('owner-1', ['owner-1', 'member-1']),
    authStatus,
  });
  return {
    req: {
      method: 'POST',
      headers: {
        authorization: 'Bearer test-id-token',
        origin: origin || 'https://compusconnect-6a4b8.web.app',
      },
      body: body || { roomId: 'room-1', meetingNumber: '123456789' },
    },
    res: {
      headers: {},
      setHeader(name, value) {
        this.headers[name] = value;
      },
      status(statusCode) {
        this.statusCode = statusCode;
        return this;
      },
      json(data) {
        this.data = data;
        return this;
      },
      end() {
        return this;
      },
    },
  };
}

function signedPayload(signature) {
  return JSON.parse(
    Buffer.from(signature.split('.')[1], 'base64url').toString('utf8')
  );
}

test.after(() => {
  global.fetch = originalFetch;
  for (const [name, value] of Object.entries(originalEnv)) {
    if (value === undefined) {
      delete process.env[name];
    } else {
      process.env[name] = value;
    }
  }
});

test('requires a Firebase bearer token', async () => {
  const { req, res } = makeRequest();
  delete req.headers.authorization;

  await handler(req, res);

  assert.equal(res.statusCode, 401);
});

test('rejects invalid Firebase tokens', async () => {
  const { req, res } = makeRequest({ authStatus: 400 });

  await handler(req, res);

  assert.equal(res.statusCode, 401);
});

test('derives participant role even if the client requests host role', async () => {
  const { req, res } = makeRequest({
    body: { roomId: 'room-1', meetingNumber: '123456789', role: 1 },
  });

  await handler(req, res);

  assert.equal(res.statusCode, 200);
  assert.equal(signedPayload(res.data.signature).role, 0);
});

test('grants host role only to the study-room owner', async () => {
  const { req, res } = makeRequest({
    uid: 'owner-1',
    body: { roomId: 'room-1', meetingNumber: '123456789', role: 0 },
  });

  await handler(req, res);

  assert.equal(res.statusCode, 200);
  assert.equal(signedPayload(res.data.signature).role, 1);
});

test('rejects nonmembers and mismatched meeting numbers', async () => {
  const nonmember = makeRequest({
    uid: 'stranger',
    room: roomDocument('owner-1', ['owner-1', 'member-1']),
  });
  await handler(nonmember.req, nonmember.res);
  assert.equal(nonmember.res.statusCode, 403);

  const mismatch = makeRequest({
    body: { roomId: 'room-1', meetingNumber: '987654321' },
  });
  await handler(mismatch.req, mismatch.res);
  assert.equal(mismatch.res.statusCode, 403);
});

test('does not allow cross-origin browser requests', async () => {
  const { req, res } = makeRequest({ origin: 'https://attacker.example' });

  await handler(req, res);

  assert.equal(res.statusCode, 403);
  assert.equal(res.headers['Access-Control-Allow-Origin'], undefined);
});
