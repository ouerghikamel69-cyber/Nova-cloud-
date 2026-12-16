import http from "node:http";
import { randomBytes, randomUUID } from "node:crypto";
import { initializeApp, cert, getApps } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { FieldValue, Timestamp, getFirestore } from "firebase-admin/firestore";

const PORT = Number(process.env.PORT || 8080);
const PUBLIC_URL = (process.env.NOVA_PUBLIC_URL || "").replace(/\/$/, "");
const CORS_ORIGIN = process.env.CORS_ORIGIN || "null";
const SERVICE = "NOVA CLOUD";
const STEAM_ENDPOINT = "https://steamcommunity.com/openid/login";
const STATE_TTL_MS = 10 * 60 * 1000;
const sessions = new Map();
const requestWindows = new Map();
const RATE_WINDOW_MS = 60_000;
const RATE_LIMIT = 90;
function rateLimit(req) {
  const key = req.socket.remoteAddress || "unknown";
  const now = Date.now();
  if (requestWindows.size > 10_000) {
    for (const [ip, entry] of requestWindows) {
      if (now - entry.startedAt >= RATE_WINDOW_MS) requestWindows.delete(ip);
    }
  }
  const current = requestWindows.get(key);
  if (!current || now - current.startedAt >= RATE_WINDOW_MS) {
    requestWindows.set(key, { startedAt: now, count: 1 });
    return true;
  }
  current.count += 1;
  return current.count <= RATE_LIMIT;
}
function originAllowed(req) {
  const origin = req.headers.origin;
  if (!origin) return true;
  return CORS_ORIGIN !== "null" && origin === CORS_ORIGIN;
}

if (!process.env.FIREBASE_SERVICE_ACCOUNT_JSON) {
  console.warn("FIREBASE_SERVICE_ACCOUNT_JSON is missing; authenticated API routes will return 503.");
} else if (getApps().length === 0) {
  const serviceAccount = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_JSON);
  initializeApp({ credential: cert(serviceAccount) });
}
const db = getApps().length ? getFirestore() : null;

function send(res, status, data, extraHeaders = {}) {
  res.writeHead(status, {
    "content-type": "application/json; charset=utf-8",
    "cache-control": "no-store",
    "x-content-type-options": "nosniff",
    "referrer-policy": "no-referrer",
    "permissions-policy": "camera=(), microphone=(), geolocation=()",
    "cross-origin-resource-policy": "same-site",
    "access-control-allow-origin": CORS_ORIGIN,
    "access-control-allow-methods": "GET,POST,OPTIONS",
    "access-control-allow-headers": "content-type,authorization",
    "vary": "Origin",
    ...extraHeaders
  });
  res.end(JSON.stringify(data));
}
function readBody(req) {
  return new Promise((resolve, reject) => {
    let raw = "";
    req.on("data", chunk => {
      raw += chunk;
      if (raw.length > 16_384) {
        reject(new Error("Request body too large"));
        req.destroy();
      }
    });
    req.on("end", () => {
      try { resolve(raw ? JSON.parse(raw) : {}); }
      catch { reject(new Error("Invalid JSON")); }
    });
    req.on("error", reject);
  });
}
async function requireNovaUser(req) {
  if (!db) throw Object.assign(new Error("Server authentication is not configured."), { status: 503 });
  const header = req.headers.authorization || "";
  const match = header.match(/^Bearer (.+)$/i);
  if (!match) throw Object.assign(new Error("Sign in to NOVA first."), { status: 401 });
  const decoded = await getAuth().verifyIdToken(match[1], true);
  if (!decoded.email_verified) throw Object.assign(new Error("Verify your NOVA email first."), { status: 403 });
  return decoded;
}
function callbackUrl(state) {
  return `${PUBLIC_URL}/api/v1/auth/steam/callback?state=${encodeURIComponent(state)}`;
}
async function validateSteamResponse(params, expectedReturnTo) {
  const mode = params.get("openid.mode");
  const endpoint = params.get("openid.op_endpoint");
  const claimedId = params.get("openid.claimed_id") || "";
  const identity = params.get("openid.identity") || "";
  const returnTo = params.get("openid.return_to") || "";
  if (mode !== "id_res" || endpoint !== STEAM_ENDPOINT || returnTo !== expectedReturnTo) return null;
  const match = claimedId.match(/^https:\/\/steamcommunity\.com\/openid\/id\/(\d{17})$/);
  if (!match || identity !== claimedId) return null;

  const body = new URLSearchParams();
  for (const [key, value] of params.entries()) {
    if (key.startsWith("openid.")) body.append(key, value);
  }
  body.set("openid.mode", "check_authentication");
  const response = await fetch(STEAM_ENDPOINT, {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body
  });
  if (!response.ok) return null;
  const text = await response.text();
  return /\bis_valid:true\b/.test(text) ? match[1] : null;
}

const server = http.createServer(async (req, res) => {
  if (!originAllowed(req)) return send(res, 403, { error: "Origin not allowed." });
  if (!rateLimit(req)) return send(res, 429, { error: "Too many requests. Try again later." }, { "retry-after": "60" });
  if (req.method === "OPTIONS") return send(res, 204, {});
  const url = new URL(req.url || "/", "http://localhost");
  try {
    if (req.method === "GET" && url.pathname === "/health") {
      return send(res, 200, { ok: true, service: SERVICE, status: "ready" });
    }
    if (req.method === "GET" && url.pathname === "/api/v1/config") {
      return send(res, 200, { service: SERVICE, region: process.env.NOVA_REGION || "global",
        sessionTimeLimit: null, maxResolution: "1920x1080", maxFps: 45,
        catalogMode: "limited-exclusive", status: "prototype", streamingReady: false });
    }
    if (req.method === "GET" && url.pathname === "/api/v1/catalog") {
      return send(res, 200, { mode: "limited-exclusive", games: [],
        note: "Add only titles with confirmed distribution and streaming rights." });
    }
    if (req.method === "POST" && url.pathname === "/api/v1/queue") {
      const user = await requireNovaUser(req);
      const body = await readBody(req);
      if (typeof body.gameId !== "string" || !/^[a-zA-Z0-9_-]{1,80}$/.test(body.gameId)) {
        return send(res, 400, { error: "A valid gameId is required." });
      }
      // The prototype queue is authenticated, persistent, and scoped to the NOVA UID.
      // It is not a game session: no GPU worker or streaming host is attached.
      const userWaiting = await db.collection("queueRequests")
        .where("uid", "==", user.uid).where("state", "==", "waiting").limit(3).get();
      if (userWaiting.size >= 3) {
        return send(res, 429, { error: "You already have the maximum number of waiting requests." });
      }
      const ref = db.collection("queueRequests").doc();
      const entry = {
        id: ref.id, uid: user.uid, gameId: body.gameId,
        createdAt: FieldValue.serverTimestamp(), state: "waiting",
        expiresAt: Timestamp.fromMillis(Date.now() + 6 * 60 * 60 * 1000)
      };
      await ref.create(entry);
      return send(res, 202, {
        id: ref.id, gameId: body.gameId, state: "waiting",
        message: "Request saved. Cloud streaming is not available because no GPU host is attached."
      });
    }
    if (req.method === "GET" && url.pathname.startsWith("/api/v1/queue/")) {
      const user = await requireNovaUser(req);
      const id = url.pathname.split("/").pop();
      if (!/^[A-Za-z0-9]{20}$/.test(id)) return send(res, 404, { error: "Queue entry not found." });
      const snap = await db.collection("queueRequests").doc(id).get();
      if (!snap.exists || snap.get("uid") !== user.uid) {
        return send(res, 404, { error: "Queue entry not found." });
      }
      const data = snap.data();
      return send(res, 200, {
        id: snap.id, gameId: data.gameId, state: data.state,
        createdAt: data.createdAt?.toDate?.()?.toISOString() ?? null,
        message: "Queue tracking only; no GPU host is attached."
      });
    }
    if (req.method === "GET" && url.pathname === "/api/v1/admin/overview") {
      const token = process.env.NOVA_ADMIN_TOKEN;
      if (!token || req.headers.authorization !== `Bearer ${token}`) {
        return send(res, 401, { error: "Unauthorized" });
      }
      const waitingCount = await db.collection("queueRequests").where("state", "==", "waiting").count().get();
      return send(res, 200, { waiting: waitingCount.data().count, activeSessions: sessions.size, gpuWorkers: 0, streamingReady: false });
    }
    if (req.method === "POST" && url.pathname === "/api/v1/auth/steam/start") {
      const user = await requireNovaUser(req);
      if (!PUBLIC_URL.startsWith("https://")) {
        return send(res, 503, { error: "Set NOVA_PUBLIC_URL to the deployed HTTPS API URL." });
      }
      const state = randomBytes(32).toString("hex");
      await db.collection("oauthStates").doc(state).create({
        uid: user.uid, provider: "steam",
        createdAt: FieldValue.serverTimestamp(),
        expiresAt: Date.now() + STATE_TTL_MS
      });
      const returnTo = callbackUrl(state);
      const authUrl = new URL(STEAM_ENDPOINT);
      authUrl.searchParams.set("openid.ns", "http://specs.openid.net/auth/2.0");
      authUrl.searchParams.set("openid.mode", "checkid_setup");
      authUrl.searchParams.set("openid.return_to", returnTo);
      authUrl.searchParams.set("openid.realm", PUBLIC_URL);
      authUrl.searchParams.set("openid.identity", "http://specs.openid.net/auth/2.0/identifier_select");
      authUrl.searchParams.set("openid.claimed_id", "http://specs.openid.net/auth/2.0/identifier_select");
      return send(res, 200, { authorizationUrl: authUrl.toString() });
    }
    if (req.method === "GET" && url.pathname === "/api/v1/auth/steam/callback") {
      const state = url.searchParams.get("state") || "";
      if (!/^[a-f0-9]{64}$/.test(state) || !db) {
        return send(res, 400, { error: "Invalid or expired link request." });
      }
      const stateRef = db.collection("oauthStates").doc(state);
      const stateSnap = await stateRef.get();
      if (!stateSnap.exists) return send(res, 400, { error: "Link request was already used or expired." });
      const pending = stateSnap.data();
      const expectedReturnTo = callbackUrl(state);
      if (pending.provider !== "steam" || pending.expiresAt < Date.now()) {
        await stateRef.delete();
        return send(res, 400, { error: "Link request expired. Return to NOVA and try again." });
      }
      const steamId = await validateSteamResponse(url.searchParams, expectedReturnTo);
      if (!steamId) {
        await stateRef.delete();
        return send(res, 400, { error: "Steam identity could not be verified." });
      }
      const userRef = db.collection("users").doc(pending.uid);
      const identityRef = db.collection("platformIdentities").doc(`steam_${steamId}`);
      await db.runTransaction(async tx => {
        // Re-read and consume one-time state atomically with the identity claim.
        const [freshState, identitySnap, userSnap] = await Promise.all([
          tx.get(stateRef), tx.get(identityRef), tx.get(userRef)
        ]);
        if (!freshState.exists || freshState.data().uid !== pending.uid ||
            freshState.data().expiresAt < Date.now()) {
          throw Object.assign(new Error("Link request was already used or expired."), { status: 400 });
        }
        if (identitySnap.exists && identitySnap.data().uid !== pending.uid) {
          throw Object.assign(new Error("This Steam account is already linked to another NOVA account."), { status: 409 });
        }
        if (!userSnap.exists) throw Object.assign(new Error("NOVA profile not found."), { status: 404 });
        tx.set(identityRef, { uid: pending.uid, provider: "steam", steamId, linkedAt: FieldValue.serverTimestamp() });
        tx.set(userRef, { platformConnections: { steam: {
          connected: true, steamId, profileUrl: "https://steamcommunity.com/profiles/" + steamId,
          linkedAt: FieldValue.serverTimestamp()
        } } }, { merge: true });
        tx.delete(stateRef);
      });
      res.writeHead(200, {
        "content-type": "text/html; charset=utf-8",
        "cache-control": "no-store",
        "content-security-policy": "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; frame-ancestors 'none'",
        "referrer-policy": "no-referrer"
      });
      return res.end("<!doctype html><meta charset=utf-8><title>NOVA Steam link</title><main style='font:16px system-ui;max-width:520px;margin:12vh auto;padding:24px;background:#111827;color:#e5e7eb;border-radius:16px'><h1>Steam linked to NOVA</h1><p>Identity verified. Return to NOVA and refresh the Accounts screen.</p></main>");
    }
    if (req.method === "GET" && url.pathname === "/api/v1/auth/steam/status") {
      const user = await requireNovaUser(req);
      const snap = await db.collection("users").doc(user.uid).get();
      const steam = snap.get("platformConnections.steam");
      return send(res, 200, steam?.connected
        ? { connected: true, steamId: steam.steamId, profileUrl: steam.profileUrl }
        : { connected: false });
    }
    if (req.method === "POST" && url.pathname === "/api/v1/auth/steam/unlink") {
      const user = await requireNovaUser(req);
      const userRef = db.collection("users").doc(user.uid);
      await db.runTransaction(async tx => {
        const snap = await tx.get(userRef);
        const steam = snap.get("platformConnections.steam");
        if (steam?.steamId) {
          const identityRef = db.collection("platformIdentities").doc(`steam_${steam.steamId}`);
          const identitySnap = await tx.get(identityRef);
          if (identitySnap.exists && identitySnap.data().uid === user.uid) tx.delete(identityRef);
        }
        tx.set(userRef, { platformConnections: { steam: FieldValue.delete() } }, { merge: true });
      });
      return send(res, 200, { connected: false });
    }
    return send(res, 404, { error: "Not found" });
  } catch (error) {
    console.error("API request failed:", error.message);
    return send(res, error.status || 400, { error: error.status ? error.message : "Request could not be completed." });
  }
});

server.listen(PORT, "0.0.0.0", () => console.log(`NOVA API listening on ${PORT}`));
