import { createServer } from "node:http";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { existsSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const projectRoot = path.resolve(__dirname, "..");
const webRoot = path.join(projectRoot, "webapp");
const port = Number(process.env.PORT || 8787);
const host = process.env.HOST || "127.0.0.1";
const storePath = process.env.SCL_DATA_PATH || path.join(projectRoot, "data", "scl-store.db");
const storeDriver = process.env.SCL_STORE_DRIVER || (storePath.endsWith(".json") ? "json" : "sqlite");

const groups = new Map();
const defaultGroupId = "mockhanriver";
const legacyDefaultGroupId = "mock-hanriver";

function nowIso() {
  return new Date().toISOString();
}

function nowMs() {
  return Number(process.env.SCL_NOW_MS || Date.now());
}

function mapValues(map) {
  return Array.from(map.values());
}

function normalizeGroupId(groupId) {
  return groupId === legacyDefaultGroupId ? defaultGroupId : groupId;
}

function seedGroup(groupId = defaultGroupId) {
  groupId = normalizeGroupId(groupId);
  if (groups.has(groupId)) return groups.get(groupId);

  const group = {
    id: groupId,
    name: "Saturday Han River",
    createdAt: nowIso(),
    expiresAt: new Date(nowMs() + 3 * 60 * 60 * 1000).toISOString(),
    riders: new Map([
      ["rider-lee", {
        id: "rider-lee",
        name: "Lee",
        lat: 37.56672,
        lon: 126.97892,
        speedMps: 7.1,
        headingDeg: 84,
        source: "mobile-web",
        updatedAt: nowMs() - 14000
      }],
      ["rider-kim", {
        id: "rider-kim",
        name: "Kim",
        lat: 37.56580,
        lon: 126.97770,
        speedMps: 6.4,
        headingDeg: 260,
        source: "garmin-phone-bridge",
        updatedAt: nowMs() - 42000
      }],
      ["rider-park", {
        id: "rider-park",
        name: "Park",
        lat: 37.56720,
        lon: 126.98050,
        speedMps: 5.1,
        headingDeg: 35,
        source: "mobile-web",
        updatedAt: nowMs() - 180000
      }]
    ]),
    viewKey: groupId === defaultGroupId ? "mockviewkey" : randomId("view"),
    shareKey: groupId === defaultGroupId ? "mocksharekey" : randomId("share"),
    adminKey: groupId === defaultGroupId ? "mockadminkey" : randomId("admin"),
    sessions: new Map()
  };
  groups.set(groupId, group);
  return group;
}

function serializeGroup(group) {
  return {
    id: group.id,
    name: group.name,
    createdAt: group.createdAt,
    expiresAt: group.expiresAt,
    viewKey: group.viewKey,
    shareKey: group.shareKey,
    adminKey: group.adminKey,
    riders: mapValues(group.riders),
    sessions: mapValues(group.sessions)
  };
}

function hydrateGroup(record) {
  return {
    id: record.id,
    name: record.name,
    createdAt: record.createdAt,
    expiresAt: record.expiresAt,
    viewKey: record.viewKey,
    shareKey: record.shareKey,
    adminKey: record.adminKey,
    riders: new Map((record.riders || []).map((rider) => [rider.id, rider])),
    sessions: new Map((record.sessions || []).map((session) => [session.shareSessionId, session]))
  };
}

async function loadStore() {
  if (storeDriver === "sqlite") {
    await loadSqliteStore();
    return;
  }

  if (!existsSync(storePath)) return;
  const payload = JSON.parse(await readFile(storePath, "utf8"));
  for (const record of payload.groups || []) {
    if (record.id) {
      groups.set(record.id, hydrateGroup(record));
    }
  }
}

async function saveStore() {
  if (storeDriver === "sqlite") {
    await saveSqliteStore();
    return;
  }

  await mkdir(path.dirname(storePath), { recursive: true });
  const payload = {
    schemaVersion: 1,
    savedAt: nowIso(),
    groups: Array.from(groups.values()).map(serializeGroup)
  };
  await writeFile(storePath, `${JSON.stringify(payload, null, 2)}\n`, "utf8");
}

async function openSqlite() {
  await mkdir(path.dirname(storePath), { recursive: true });
  const db = new DatabaseSync(storePath);
  db.exec(`
    PRAGMA journal_mode = WAL;
    CREATE TABLE IF NOT EXISTS groups (
      id TEXT PRIMARY KEY,
      payload TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
    CREATE TABLE IF NOT EXISTS metadata (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    );
  `);
  return db;
}

async function loadSqliteStore() {
  if (!existsSync(storePath)) return;
  const db = await openSqlite();
  try {
    const rows = db.prepare("SELECT payload FROM groups").all();
    for (const row of rows) {
      const record = JSON.parse(row.payload);
      if (record.id) {
        groups.set(record.id, hydrateGroup(record));
      }
    }
  } finally {
    db.close();
  }
}

async function saveSqliteStore() {
  const db = await openSqlite();
  try {
    const upsert = db.prepare(`
      INSERT INTO groups (id, payload, updated_at)
      VALUES (?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        payload = excluded.payload,
        updated_at = excluded.updated_at
    `);
    const remove = db.prepare("DELETE FROM groups WHERE id = ?");
    const existing = new Set(db.prepare("SELECT id FROM groups").all().map((row) => row.id));
    const savedAt = nowIso();
    db.exec("BEGIN");
    try {
      for (const group of groups.values()) {
        existing.delete(group.id);
        upsert.run(group.id, JSON.stringify(serializeGroup(group)), savedAt);
      }
      for (const id of existing) {
        remove.run(id);
      }
      db.prepare(`
        INSERT INTO metadata (key, value)
        VALUES ('savedAt', ?)
        ON CONFLICT(key) DO UPDATE SET value = excluded.value
      `).run(savedAt);
      db.exec("COMMIT");
    } catch (err) {
      db.exec("ROLLBACK");
      throw err;
    }
  } finally {
    db.close();
  }
}

function randomId(prefix) {
  return `${prefix}${Math.random().toString(36).slice(2, 10)}${Date.now().toString(36).slice(-4)}`;
}

function isExpired(value) {
  return value && Date.parse(value) <= nowMs();
}

function isDefaultGroupId(groupId) {
  return normalizeGroupId(groupId) === defaultGroupId;
}

function getGroup(groupId, options = {}) {
  const normalized = normalizeGroupId(groupId || defaultGroupId);
  if (groups.has(normalized)) return groups.get(normalized);
  if (options.allowSeed || isDefaultGroupId(normalized)) return seedGroup(normalized);
  return null;
}

async function cleanupExpired() {
  var removedGroups = 0;
  var removedSessions = 0;
  for (const [id, group] of groups.entries()) {
    if (id !== defaultGroupId && isExpired(group.expiresAt)) {
      groups.delete(id);
      removedGroups += 1;
      continue;
    }

    for (const [sessionId, session] of group.sessions.entries()) {
      if (isExpired(session.expiresAt)) {
        group.sessions.delete(sessionId);
        removedSessions += 1;
      }
    }
  }
  if (removedGroups > 0 || removedSessions > 0) {
    await saveStore();
  }
  return { removedGroups, removedSessions };
}

function json(res, status, body) {
  const payload = JSON.stringify(body);
  res.writeHead(status, {
    "content-type": "application/json; charset=utf-8",
    "cache-control": "no-store",
    "access-control-allow-origin": "*",
    "access-control-allow-methods": "GET,POST,OPTIONS",
    "access-control-allow-headers": "content-type,x-scl-access-key"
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
    ageSeconds: Math.max(0, Math.round((nowMs() - rider.updatedAt) / 1000)),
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

function requestAccessKey(req, url) {
  return String(req.headers["x-scl-access-key"] || url.searchParams.get("key") || "");
}

function canView(group, accessKey) {
  return accessKey === group.viewKey || accessKey === group.shareKey || accessKey === group.adminKey;
}

function canShare(group, accessKey) {
  return accessKey === group.shareKey || accessKey === group.adminKey;
}

function inviteUrl(req, group, mode = "view") {
  const host = req.headers.host || `127.0.0.1:${port}`;
  const scheme = host.startsWith("127.0.0.1") || host.startsWith("localhost") ? "http" : "https";
  const key = mode === "share" ? group.shareKey : group.viewKey;
  return `${scheme}://${host}/?group=${encodeURIComponent(group.id)}&key=${encodeURIComponent(key)}`;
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
    json(res, 200, {
      ok: true,
      time: nowIso(),
      store: {
        driver: storeDriver,
        path: storePath,
        groups: groups.size,
        writable: true,
        schemaVersion: 1
      }
    });
    return;
  }

  if (req.method === "POST" && url.pathname === "/v1/scl/admin/cleanup") {
    const result = await cleanupExpired();
    json(res, 200, { status: "ok", ...result });
    return;
  }

  if (req.method === "POST" && url.pathname === "/v1/scl/groups") {
    const body = await readJson(req);
    const groupId = randomId("group");
    const durationMinutes = Math.min(Math.max(Number(body.durationMinutes || 240), 1), 720);
    const group = {
      id: groupId,
      name: String(body.groupName || "Ride Group").slice(0, 40),
      createdAt: nowIso(),
      expiresAt: new Date(nowMs() + durationMinutes * 60 * 1000).toISOString(),
      riders: new Map(),
      viewKey: randomId("view"),
      shareKey: randomId("share"),
      adminKey: randomId("admin"),
      sessions: new Map()
    };
    groups.set(groupId, group);
    await saveStore();
    json(res, 201, {
      groupId: group.id,
      groupName: group.name,
      expiresAt: group.expiresAt,
      inviteUrl: inviteUrl(req, group, "view"),
      shareUrl: inviteUrl(req, group, "share"),
      garmin: {
        groupId: group.id,
        accessKey: group.viewKey
      }
    });
    return;
  }

  let params = routeMatch(url.pathname, "/v1/scl/groups/:groupId/invite");
  if (req.method === "GET" && params) {
    const group = getGroup(params.groupId);
    if (!group) {
      error(res, 404, "GROUP_NOT_FOUND", "Group not found");
      return;
    }
    if (!isDefaultGroupId(params.groupId) && isExpired(group.expiresAt)) {
      error(res, 410, "GROUP_EXPIRED", "Group link expired");
      return;
    }
    const accessKey = requestAccessKey(req, url);
    if (!canView(group, accessKey)) {
      error(res, 401, "GROUP_ACCESS_REQUIRED", "Valid group access key is required");
      return;
    }
    json(res, 200, {
      groupId: group.id,
      groupName: group.name,
      expiresAt: group.expiresAt,
      viewerMode: canShare(group, accessKey) ? "share_capable" : "view_only",
      refreshAfterSeconds: 30
    });
    return;
  }

  params = routeMatch(url.pathname, "/v1/scl/groups/:groupId/locations");
  if (req.method === "GET" && params) {
    const group = getGroup(params.groupId);
    if (!group) {
      error(res, 404, "GROUP_NOT_FOUND", "Group not found");
      return;
    }
    if (!isDefaultGroupId(params.groupId) && isExpired(group.expiresAt)) {
      error(res, 410, "GROUP_EXPIRED", "Group link expired");
      return;
    }
    if (!canView(group, requestAccessKey(req, url))) {
      error(res, 401, "GROUP_ACCESS_REQUIRED", "Valid group access key is required");
      return;
    }
    json(res, 200, groupLocations(group));
    return;
  }

  params = routeMatch(url.pathname, "/v1/scl/groups/:groupId/viewer");
  if (req.method === "GET" && params) {
    const group = getGroup(params.groupId);
    if (!group) {
      error(res, 404, "GROUP_NOT_FOUND", "Group not found");
      return;
    }
    if (!isDefaultGroupId(params.groupId) && isExpired(group.expiresAt)) {
      error(res, 410, "GROUP_EXPIRED", "Group link expired");
      return;
    }
    if (!canView(group, requestAccessKey(req, url))) {
      error(res, 401, "GROUP_ACCESS_REQUIRED", "Valid group access key is required");
      return;
    }
    json(res, 200, {
      ...groupLocations(group),
      viewerMode: canShare(group, requestAccessKey(req, url)) ? "share_capable" : "view_only",
      refreshAfterSeconds: 30
    });
    return;
  }

  params = routeMatch(url.pathname, "/v1/scl/groups/:groupId/share-session");
  if (req.method === "POST" && params) {
    const body = await readJson(req);
    const group = getGroup(params.groupId);
    if (!group) {
      error(res, 404, "GROUP_NOT_FOUND", "Group not found");
      return;
    }
    if (!isDefaultGroupId(params.groupId) && isExpired(group.expiresAt)) {
      error(res, 410, "GROUP_EXPIRED", "Group link expired");
      return;
    }
    if (!canShare(group, requestAccessKey(req, url))) {
      error(res, 401, "GROUP_SHARE_REQUIRED", "Share access key is required");
      return;
    }
    const displayName = String(body.displayName || "Rider").slice(0, 24);
    const batteryMode = body.batteryMode === "battery_saver" ? "battery_saver" : "normal";
    const durationMinutes = Math.min(Math.max(Number(body.durationMinutes || 180), 1), 360);
    const shareSessionId = randomId("session");
    const riderId = `mobile-${shareSessionId}`;
    const expiresAt = new Date(nowMs() + durationMinutes * 60 * 1000).toISOString();
    group.sessions.set(shareSessionId, { shareSessionId, riderId, displayName, batteryMode, expiresAt });
    await saveStore();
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
    const groupId = normalizeGroupId(String(body.groupId || defaultGroupId));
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

    const group = getGroup(groupId);
    if (!group) {
      error(res, 404, "GROUP_NOT_FOUND", "Group not found");
      return;
    }
    if (!isDefaultGroupId(groupId) && isExpired(group.expiresAt)) {
      error(res, 410, "GROUP_EXPIRED", "Group link expired");
      return;
    }
    if (body.shareSessionId) {
      const session = group.sessions.get(String(body.shareSessionId));
      if (!session) {
        error(res, 401, "SHARE_SESSION_INVALID", "Share session is invalid");
        return;
      }
      if (isExpired(session.expiresAt)) {
        group.sessions.delete(String(body.shareSessionId));
        await saveStore();
        error(res, 410, "SHARE_SESSION_EXPIRED", "Share session expired");
        return;
      }
    } else if (!isDefaultGroupId(groupId)) {
      error(res, 401, "SHARE_SESSION_REQUIRED", "Share session is required");
      return;
    }
    group.riders.set(riderId, {
      id: riderId,
      name: String(body.displayName || riderId).slice(0, 24),
      lat: location.lat,
      lon: location.lng,
      speedMps: Number(location.speedMps || 0),
      headingDeg: Number(location.headingDegrees || 0),
      source: String(body.source || "mobile-web"),
      updatedAt: nowMs()
    });
    await saveStore();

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

await loadStore();
seedGroup(defaultGroupId);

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

server.listen(port, host, () => {
  console.log(`Garmin SCL API listening on http://${host}:${port}`);
});
