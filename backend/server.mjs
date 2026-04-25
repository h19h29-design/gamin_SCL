import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { existsSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const projectRoot = path.resolve(__dirname, "..");
const webRoot = path.join(projectRoot, "webapp");
const port = Number(process.env.PORT || 8787);

const groups = new Map();

function nowIso() {
  return new Date().toISOString();
}

function seedGroup(groupId = "mock-hanriver") {
  if (groups.has(groupId)) return groups.get(groupId);

  const group = {
    id: groupId,
    name: "Saturday Han River",
    createdAt: nowIso(),
    expiresAt: new Date(Date.now() + 3 * 60 * 60 * 1000).toISOString(),
    riders: new Map([
      ["rider-lee", {
        id: "rider-lee",
        name: "Lee",
        lat: 37.56672,
        lon: 126.97892,
        speedMps: 7.1,
        headingDeg: 84,
        source: "mobile-web",
        updatedAt: Date.now() - 14000
      }],
      ["rider-kim", {
        id: "rider-kim",
        name: "Kim",
        lat: 37.56580,
        lon: 126.97770,
        speedMps: 6.4,
        headingDeg: 260,
        source: "garmin-phone-bridge",
        updatedAt: Date.now() - 42000
      }],
      ["rider-park", {
        id: "rider-park",
        name: "Park",
        lat: 37.56720,
        lon: 126.98050,
        speedMps: 5.1,
        headingDeg: 35,
        source: "mobile-web",
        updatedAt: Date.now() - 180000
      }]
    ]),
    sessions: new Map()
  };
  groups.set(groupId, group);
  return group;
}

function json(res, status, body) {
  const payload = JSON.stringify(body);
  res.writeHead(status, {
    "content-type": "application/json; charset=utf-8",
    "cache-control": "no-store",
    "access-control-allow-origin": "*",
    "access-control-allow-methods": "GET,POST,OPTIONS",
    "access-control-allow-headers": "content-type"
  });
  res.end(payload);
}

function error(res, status, errorCode, message, retryable = false, retryAfterMs = null) {
  json(res, status, { errorCode, message, retryable, retryAfterMs });
}

async function readJson(req) {
  const chunks = [];
  for await (const chunk of req) chunks.push(chunk);
  if (chunks.length === 0) return {};
  return JSON.parse(Buffer.concat(chunks).toString("utf8"));
}

function riderDto(rider) {
  return {
    id: rider.id,
    name: rider.name,
    lat: rider.lat,
    lon: rider.lon,
    speedMps: rider.speedMps,
    headingDeg: rider.headingDeg,
    ageSeconds: Math.max(0, Math.round((Date.now() - rider.updatedAt) / 1000)),
    source: rider.source
  };
}

function groupLocations(group) {
  return {
    groupId: group.id,
    groupName: group.name,
    serverTime: nowIso(),
    expiresAt: group.expiresAt,
    riders: Array.from(group.riders.values()).map(riderDto)
  };
}

function uploadEverySeconds(batteryMode) {
  return batteryMode === "battery_saver" ? 60 : 15;
}

async function serveStatic(req, res, pathname) {
  const safePath = pathname === "/" ? "/index.html" : pathname;
  const filePath = path.normalize(path.join(webRoot, safePath));
  if (!filePath.startsWith(webRoot) || !existsSync(filePath)) {
    error(res, 404, "NOT_FOUND", "Not found");
    return;
  }

  const ext = path.extname(filePath);
  const contentTypes = {
    ".html": "text/html; charset=utf-8",
    ".css": "text/css; charset=utf-8",
    ".js": "application/javascript; charset=utf-8"
  };
  const content = await readFile(filePath);
  res.writeHead(200, { "content-type": contentTypes[ext] || "application/octet-stream" });
  res.end(content);
}

function routeMatch(pathname, pattern) {
  const pathParts = pathname.split("/").filter(Boolean);
  const patternParts = pattern.split("/").filter(Boolean);
  if (pathParts.length !== patternParts.length) return null;
  const params = {};
  for (let i = 0; i < patternParts.length; i += 1) {
    const patternPart = patternParts[i];
    if (patternPart.startsWith(":")) {
      params[patternPart.slice(1)] = decodeURIComponent(pathParts[i]);
    } else if (patternPart !== pathParts[i]) {
      return null;
    }
  }
  return params;
}

async function handleApi(req, res, url) {
  if (req.method === "OPTIONS") {
    json(res, 204, {});
    return;
  }

  if (req.method === "GET" && url.pathname === "/health") {
    json(res, 200, { ok: true, time: nowIso() });
    return;
  }

  let params = routeMatch(url.pathname, "/v1/scl/groups/:groupId/locations");
  if (req.method === "GET" && params) {
    json(res, 200, groupLocations(seedGroup(params.groupId)));
    return;
  }

  params = routeMatch(url.pathname, "/v1/scl/groups/:groupId/viewer");
  if (req.method === "GET" && params) {
    const group = seedGroup(params.groupId);
    json(res, 200, {
      ...groupLocations(group),
      viewerMode: "view_only",
      refreshAfterSeconds: 30
    });
    return;
  }

  params = routeMatch(url.pathname, "/v1/scl/groups/:groupId/share-session");
  if (req.method === "POST" && params) {
    const body = await readJson(req);
    const group = seedGroup(params.groupId);
    const displayName = String(body.displayName || "Rider").slice(0, 24);
    const batteryMode = body.batteryMode === "battery_saver" ? "battery_saver" : "normal";
    const durationMinutes = Math.min(Math.max(Number(body.durationMinutes || 180), 30), 360);
    const shareSessionId = `share-${Math.random().toString(36).slice(2, 10)}`;
    const riderId = `mobile-${shareSessionId}`;
    const expiresAt = new Date(Date.now() + durationMinutes * 60 * 1000).toISOString();
    group.sessions.set(shareSessionId, { riderId, displayName, batteryMode, expiresAt });
    json(res, 201, {
      shareSessionId,
      riderId,
      expiresAt,
      uploadEverySeconds: uploadEverySeconds(batteryMode)
    });
    return;
  }

  if (req.method === "POST" && url.pathname === "/v1/scl/location-sync") {
    const body = await readJson(req);
    const groupId = String(body.groupId || "mock-hanriver");
    const riderId = String(body.riderId || "");
    const location = body.location || {};
    if (!riderId) {
      error(res, 400, "RIDER_ID_REQUIRED", "riderId is required");
      return;
    }
    if (typeof location.lat !== "number" || typeof location.lng !== "number") {
      error(res, 400, "LOCATION_REQUIRED", "location.lat and location.lng are required");
      return;
    }

    const group = seedGroup(groupId);
    group.riders.set(riderId, {
      id: riderId,
      name: String(body.displayName || riderId).slice(0, 24),
      lat: location.lat,
      lon: location.lng,
      speedMps: Number(location.speedMps || 0),
      headingDeg: Number(location.headingDegrees || 0),
      source: String(body.source || "mobile-web"),
      updatedAt: Date.now()
    });

    json(res, 202, {
      status: "accepted",
      groupId,
      riderId,
      receivedAt: nowIso(),
      nextRetryAfterMs: null
    });
    return;
  }

  error(res, 404, "NOT_FOUND", "API route not found");
}

seedGroup();

const server = createServer(async (req, res) => {
  try {
    const url = new URL(req.url || "/", `http://${req.headers.host || "localhost"}`);
    if (url.pathname.startsWith("/v1/") || url.pathname === "/health") {
      await handleApi(req, res, url);
      return;
    }
    await serveStatic(req, res, url.pathname);
  } catch (err) {
    error(res, 500, "SERVER_ERROR", err instanceof Error ? err.message : "Unknown error", true, 3000);
  }
});

server.listen(port, "127.0.0.1", () => {
  console.log(`Garmin SCL API listening on http://127.0.0.1:${port}`);
});
