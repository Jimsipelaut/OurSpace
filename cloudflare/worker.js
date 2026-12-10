/**
 * OurSpace push sender — Cloudflare Worker (paket gratis, D-29).
 *
 * Pengganti Cloud Function `notifyPartnerOnMoment` yang terkunci plan
 * Blaze. Alur:
 *   1. Aplikasi POST /notify dengan Firebase ID token pengirim.
 *   2. Worker memverifikasi ID token (tanda tangan Google, aud/iss
 *      project puvluf) -> uid pengirim terpercaya.
 *   3. Worker membaca couples/{coupleId} via Firestore REST memakai
 *      service account (secret FIREBASE_SERVICE_ACCOUNT_JSON),
 *      memastikan pengirim member, mengambil fcmToken pasangan.
 *   4. Worker mengirim FCM HTTP v1 ke pasangan:
 *      - moment_updated: data-only prioritas tinggi, supaya
 *        firebaseMessagingBackgroundHandler menyegarkan widget
 *        walau aplikasi tertutup.
 *      - reaction: notifikasi tray "reaksi baru dari pasanganmu".
 *
 * Secret tidak pernah masuk repo/APK. Deploy: lihat README.md.
 */

const PROJECT_ID = "puvluf";
const JWKS_URL =
  "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";

let jwksCache = null;
let accessTokenCache = null; // { token, expiresAt }

function b64urlToBytes(s) {
  s = s.replace(/-/g, "+").replace(/_/g, "/");
  while (s.length % 4) s += "=";
  const bin = atob(s);
  return Uint8Array.from(bin, (c) => c.charCodeAt(0));
}

function bytesToB64url(bytes) {
  let bin = "";
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToPkcs8(pem) {
  const body = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  return b64urlToBytes(body.replace(/\+/g, "-").replace(/\//g, "_"));
}

async function verifyIdToken(idToken) {
  const parts = idToken.split(".");
  if (parts.length !== 3) throw new Error("token format");
  const header = JSON.parse(new TextDecoder().decode(b64urlToBytes(parts[0])));
  const payload = JSON.parse(new TextDecoder().decode(b64urlToBytes(parts[1])));

  const now = Math.floor(Date.now() / 1000);
  if (payload.aud !== PROJECT_ID) throw new Error("aud");
  if (payload.iss !== `https://securetoken.google.com/${PROJECT_ID}`)
    throw new Error("iss");
  if (!payload.sub || payload.exp <= now || payload.iat > now + 300)
    throw new Error("exp/sub");

  if (!jwksCache || jwksCache.expiresAt < Date.now()) {
    const res = await fetch(JWKS_URL);
    if (!res.ok) throw new Error("jwks fetch");
    const maxAge = /max-age=(\d+)/.exec(res.headers.get("cache-control") || "");
    jwksCache = {
      keys: (await res.json()).keys,
      expiresAt: Date.now() + (maxAge ? +maxAge[1] * 1000 : 3600_000),
    };
  }
  const jwk = jwksCache.keys.find((k) => k.kid === header.kid);
  if (!jwk) throw new Error("kid");

  const key = await crypto.subtle.importKey(
    "jwk",
    jwk,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["verify"]
  );
  const ok = await crypto.subtle.verify(
    "RSASSA-PKCS1-v1_5",
    key,
    b64urlToBytes(parts[2]),
    new TextEncoder().encode(`${parts[0]}.${parts[1]}`)
  );
  if (!ok) throw new Error("signature");
  return payload.sub;
}

async function serviceAccountToken(env) {
  if (accessTokenCache && accessTokenCache.expiresAt > Date.now() + 60_000) {
    return accessTokenCache.token;
  }
  const sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON);
  const now = Math.floor(Date.now() / 1000);
  const header = bytesToB64url(
    new TextEncoder().encode(JSON.stringify({ alg: "RS256", typ: "JWT" }))
  );
  const claims = bytesToB64url(
    new TextEncoder().encode(
      JSON.stringify({
        iss: sa.client_email,
        scope:
          "https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging",
        aud: "https://oauth2.googleapis.com/token",
        iat: now,
        exp: now + 3600,
      })
    )
  );
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToPkcs8(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"]
  );
  const sig = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(`${header}.${claims}`)
  );
  const jwt = `${header}.${claims}.${bytesToB64url(new Uint8Array(sig))}`;

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });
  if (!res.ok) throw new Error(`oauth ${res.status}`);
  const data = await res.json();
  accessTokenCache = {
    token: data.access_token,
    expiresAt: Date.now() + data.expires_in * 1000,
  };
  return data.access_token;
}

async function firestoreGet(env, path) {
  const token = await serviceAccountToken(env);
  const res = await fetch(
    `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents/${path}`,
    { headers: { authorization: `Bearer ${token}` } }
  );
  if (res.status === 404) return null;
  if (!res.ok) throw new Error(`firestore ${res.status}`);
  const doc = await res.json();
  const fields = {};
  for (const [k, v] of Object.entries(doc.fields || {})) {
    fields[k] = v.stringValue ?? v.nullValue ?? null;
  }
  return fields;
}

async function sendFcm(env, message) {
  const token = await serviceAccountToken(env);
  const res = await fetch(
    `https://fcm.googleapis.com/v1/projects/${PROJECT_ID}/messages:send`,
    {
      method: "POST",
      headers: {
        authorization: `Bearer ${token}`,
        "content-type": "application/json",
      },
      body: JSON.stringify({ message }),
    }
  );
  if (!res.ok) throw new Error(`fcm ${res.status}: ${await res.text()}`);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method !== "POST" || url.pathname !== "/notify") {
      return new Response("not found", { status: 404 });
    }
    try {
      const auth = request.headers.get("authorization") || "";
      if (!auth.startsWith("Bearer ")) {
        return Response.json({ error: "unauthorized" }, { status: 401 });
      }
      const uid = await verifyIdToken(auth.slice(7));
      const body = await request.json();
      const { coupleId, type } = body;
      if (!coupleId || !["moment_updated", "reaction"].includes(type)) {
        return Response.json({ error: "bad request" }, { status: 400 });
      }

      const couple = await firestoreGet(env, `couples/${coupleId}`);
      if (!couple) return Response.json({ error: "couple" }, { status: 404 });
      const partnerUid =
        uid === couple.memberA
          ? couple.memberB
          : uid === couple.memberB
            ? couple.memberA
            : null;
      if (partnerUid === null && uid !== couple.memberA && uid !== couple.memberB) {
        return Response.json({ error: "not member" }, { status: 403 });
      }
      if (!partnerUid) return Response.json({ ok: true, skipped: "no partner" });

      const partner = await firestoreGet(env, `users/${partnerUid}`);
      const fcmToken = partner && partner.fcmToken;
      if (!fcmToken) return Response.json({ ok: true, skipped: "no token" });

      if (type === "moment_updated") {
        await sendFcm(env, {
          token: fcmToken,
          data: {
            type: "moment_updated",
            coupleId,
            fromUid: uid,
            caption: String(body.caption || "").slice(0, 120),
            mood: String(body.mood || "").slice(0, 32),
            // Thumbnail kecil (<=3000 char Base64) agar foto widget ikut
            // live; payload data FCM dibatasi ±4 KB total.
            ...(typeof body.thumb === "string" && body.thumb.length <= 3000
              ? { thumb: body.thumb }
              : {}),
          },
          android: { priority: "high" },
        });
      } else {
        const tag = String(body.tag || "").slice(0, 16);
        await sendFcm(env, {
          token: fcmToken,
          notification: {
            title: "OurSpace",
            body: tag ? `Pasanganmu mengirim reaksi: ${tag}` : "Pasanganmu mengirim reaksi",
          },
          data: { type: "reaction", coupleId, fromUid: uid, tag },
          android: { priority: "high" },
        });
      }
      return Response.json({ ok: true });
    } catch (e) {
      return Response.json({ error: String(e.message || e) }, { status: 500 });
    }
  },
};
