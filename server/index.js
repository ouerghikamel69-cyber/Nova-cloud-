import http from "node:http";
import { randomUUID } from "node:crypto";

const PORT = Number(process.env.PORT || 8080);
const BRAND = "WERGHI DEVELOLOPPER";
const SERVICE = "NOVA CLOUD";
const CONFIG = Object.freeze({
  brand: BRAND,
  service: SERVICE,
  region: process.env.NOVA_REGION || "global",
  sessionTimeLimit: null,
  maxResolution: "1920x1080",
  maxFps: 45,
  catalogMode: "limited-exclusive",
  status: "prototype",
  streamingReady: false
});

// Prototype-only in-memory queue. Replace with Redis/PostgreSQL and a GPU
// session orchestrator before public production use.
const waiting = [];
const sessions = new Map();

function send(res, status, data) {
  res.writeHead(status, {
    "content-type": "application/json; charset=utf-8",
    "cache-control": "no-store",
    "access-control-allow-origin": process.env.CORS_ORIGIN || "null",
    "access-control-allow-methods": "GET,POST,OPTIONS",
    "access-control-allow-headers": "content-type,authorization"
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

const server = http.createServer(async (req, res) => {
  if (req.method === "OPTIONS") return send(res, 204, {});
  const url = new URL(req.url || "/", "http://localhost");
  try {
    if (req.method === "GET" && url.pathname === "/health") {
      return send(res, 200, { ok: true, service: SERVICE, operator: BRAND, status: CONFIG.status });
    }
    if (req.method === "GET" && url.pathname === "/api/v1/config") {
      return send(res, 200, CONFIG);
    }
    if (req.method === "GET" && url.pathname === "/api/v1/catalog") {
      // Only publish titles after NOVA has secured distribution/streaming rights.
      return send(res, 200, { mode: CONFIG.catalogMode, games: [], note: "Add only licensed titles to the NOVA exclusive catalog." });
    }
    if (req.method === "POST" && url.pathname === "/api/v1/queue") {
      const body = await readBody(req);
      if (typeof body.gameId !== "string" || !/^[a-zA-Z0-9_-]{1,80}$/.test(body.gameId)) {
        return send(res, 400, { error: "A valid gameId is required." });
      }
      const id = randomUUID();
      const entry = { id, gameId: body.gameId, createdAt: new Date().toISOString(), state: "waiting" };
      waiting.push(entry);
      return send(res, 202, { ...entry, position: waiting.length, message: "Queue prototype only; no GPU host is attached." });
    }
    if (req.method === "GET" && url.pathname.startsWith("/api/v1/queue/")) {
      const id = url.pathname.split("/").pop();
      const entry = waiting.find(item => item.id === id);
      return entry ? send(res, 200, entry) : send(res, 404, { error: "Queue entry not found." });
    }
    if (req.method === "GET" && url.pathname === "/api/v1/admin/overview") {
      const token = process.env.NOVA_ADMIN_TOKEN;
      if (!token || req.headers.authorization !== `Bearer ${token}`) {
        return send(res, 401, { error: "Unauthorized" });
      }
      return send(res, 200, { waiting: waiting.length, activeSessions: sessions.size, gpuWorkers: 0, streamingReady: false });
    }
    return send(res, 404, { error: "Not found" });
  } catch (error) {
    return send(res, 400, { error: error.message || "Bad request" });
  }
});

server.listen(PORT, "0.0.0.0", () => {
  console.log(`${BRAND} | ${SERVICE} API listening on ${PORT}`);
});
