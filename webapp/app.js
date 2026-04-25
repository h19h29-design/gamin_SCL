const params = new URLSearchParams(window.location.search);
let groupId = params.get("group") || "mockhanriver";
let accessKey = params.get("key") || "mockviewkey";
let shareKey = params.get("shareKey") || (groupId === "mockhanriver" || groupId === "mock-hanriver" ? "mocksharekey" : accessKey);
const apiBase = params.get("api") || window.location.origin;

const group = {
  name: "Saturday Han River",
  own: { lat: 37.5665, lon: 126.9780, name: "Me" },
  riders: []
};

const state = {
  viewing: false,
  sharing: false,
  batterySaver: false,
  shareSession: null,
  lastUpdatedAt: null,
  statusMessage: "원할 때만 팀 위치를 불러옵니다"
};

const canvas = document.querySelector("#teamCanvas");
const ctx = canvas.getContext("2d");
const viewButton = document.querySelector("#viewButton");
const shareButton = document.querySelector("#shareButton");
const createGroupButton = document.querySelector("#createGroupButton");
const refreshButton = document.querySelector("#refreshButton");
const batteryButton = document.querySelector("#batteryButton");
const copyInviteButton = document.querySelector("#copyInviteButton");
const copyShareButton = document.querySelector("#copyShareButton");
const copyGarminButton = document.querySelector("#copyGarminButton");
const batteryMode = document.querySelector("#batteryMode");
const riderList = document.querySelector("#riderList");
const riderCount = document.querySelector("#riderCount");
const lastUpdated = document.querySelector("#lastUpdated");
const groupName = document.querySelector("#groupName");
const inviteLink = document.querySelector("#inviteLink");
const shareLink = document.querySelector("#shareLink");
const garminSetup = document.querySelector("#garminSetup");

function currentWebUrl(key = accessKey) {
  return `${window.location.origin}/?group=${encodeURIComponent(groupId)}&key=${encodeURIComponent(key)}`;
}

function currentGarminSetup() {
  return `api=${apiBase} group=${groupId} key=${accessKey}`;
}

function toRad(value) {
  return value * Math.PI / 180;
}

function distanceMeters(a, b) {
  const earth = 6371000;
  const dLat = toRad(b.lat - a.lat);
  const dLon = toRad(b.lon - a.lon);
  const lat1 = toRad(a.lat);
  const lat2 = toRad(b.lat);
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(lat1) * Math.cos(lat2) * Math.sin(dLon / 2) ** 2;
  return earth * 2 * Math.atan2(Math.sqrt(h), Math.sqrt(1 - h));
}

function bearing(a, b) {
  const lat1 = toRad(a.lat);
  const lat2 = toRad(b.lat);
  const dLon = toRad(b.lon - a.lon);
  const y = Math.sin(dLon) * Math.cos(lat2);
  const x = Math.cos(lat1) * Math.sin(lat2) - Math.sin(lat1) * Math.cos(lat2) * Math.cos(dLon);
  return (Math.atan2(y, x) * 180 / Math.PI + 360) % 360;
}

function formatDistance(meters) {
  if (meters >= 1000) return `${(meters / 1000).toFixed(1)} km`;
  return `${Math.round(meters)} m`;
}

async function api(path, options = {}) {
  const separator = path.includes("?") ? "&" : "?";
  const authedPath = accessKey ? `${path}${separator}key=${encodeURIComponent(accessKey)}` : path;
  const response = await fetch(`${apiBase}${authedPath}`, {
    headers: { "content-type": "application/json" },
    ...options
  });
  if (!response.ok) {
    const error = await response.json().catch(() => ({ message: "요청 실패" }));
    throw new Error(error.message || "요청 실패");
  }
  return response.json();
}

async function fetchTeamLocations() {
  const data = await api(`/v1/scl/groups/${encodeURIComponent(groupId)}/viewer`);
  group.name = data.groupName || data.groupId || group.name;
  group.riders = data.riders || [];
  state.lastUpdatedAt = new Date();
  state.statusMessage = "팀 위치를 불러왔습니다";
}

async function createGroup() {
  const data = await api("/v1/scl/groups", {
    method: "POST",
    body: JSON.stringify({
      groupName: "Ride Group",
      durationMinutes: state.batterySaver ? 360 : 240
    })
  });
  groupId = data.groupId;
  accessKey = data.garmin.accessKey;
  shareKey = new URL(data.shareUrl).searchParams.get("key") || accessKey;
  inviteLink.value = data.inviteUrl;
  shareLink.value = data.shareUrl;
  group.name = data.groupName || "Ride Group";
  state.viewing = true;
  state.sharing = false;
  state.shareSession = null;
  state.statusMessage = "새 그룹을 만들었습니다";
  window.history.replaceState(null, "", `/?group=${encodeURIComponent(groupId)}&key=${encodeURIComponent(accessKey)}`);
  await fetchTeamLocations();
}

function currentPosition() {
  return new Promise((resolve) => {
    if (!navigator.geolocation) {
      resolve(group.own);
      return;
    }
    navigator.geolocation.getCurrentPosition(
      (pos) => resolve({
        lat: pos.coords.latitude,
        lon: pos.coords.longitude,
        accuracyMeters: pos.coords.accuracy || null
      }),
      () => resolve(group.own),
      {
        enableHighAccuracy: !state.batterySaver,
        timeout: 5000,
        maximumAge: state.batterySaver ? 60000 : 15000
      }
    );
  });
}

async function startShareSession() {
  const previousKey = accessKey;
  accessKey = shareKey;
  let session;
  try {
    session = await api(`/v1/scl/groups/${encodeURIComponent(groupId)}/share-session`, {
      method: "POST",
      body: JSON.stringify({
        displayName: "Mobile Rider",
        durationMinutes: 180,
        batteryMode: state.batterySaver ? "battery_saver" : "normal"
      })
    });
  } finally {
    accessKey = previousKey;
  }
  state.shareSession = session;
  state.sharing = true;
  await uploadOwnLocation();
  state.statusMessage = "내 위치 공유 중";
}

async function uploadOwnLocation() {
  if (!state.shareSession) return;
  const position = await currentPosition();
  group.own = { lat: position.lat, lon: position.lon, name: "Me" };
  await api("/v1/scl/location-sync", {
    method: "POST",
    body: JSON.stringify({
      groupId,
      riderId: state.shareSession.riderId,
      shareSessionId: state.shareSession.shareSessionId,
      displayName: "Mobile Rider",
      source: "mobile-web",
      timestamp: new Date().toISOString(),
      location: {
        lat: position.lat,
        lng: position.lon,
        accuracyMeters: position.accuracyMeters || null,
        speedMps: 0,
        headingDegrees: 0
      },
      clientSyncId: crypto.randomUUID ? crypto.randomUUID() : `sync-${Date.now()}`
    })
  });
}

function drawMap() {
  const size = canvas.width;
  ctx.clearRect(0, 0, size, size);
  ctx.fillStyle = "#101816";
  ctx.fillRect(0, 0, size, size);

  const center = size / 2;
  const radius = size * 0.38;

  ctx.strokeStyle = "rgba(242,247,243,.18)";
  ctx.lineWidth = 2;
  [0.33, 0.66, 1].forEach((scale) => {
    ctx.beginPath();
    ctx.arc(center, center, radius * scale, 0, Math.PI * 2);
    ctx.stroke();
  });

  ctx.strokeStyle = "rgba(242,247,243,.12)";
  ctx.beginPath();
  ctx.moveTo(center - radius, center);
  ctx.lineTo(center + radius, center);
  ctx.moveTo(center, center - radius);
  ctx.lineTo(center, center + radius);
  ctx.stroke();

  ctx.fillStyle = "#62d98e";
  ctx.beginPath();
  ctx.arc(center, center, 9, 0, Math.PI * 2);
  ctx.fill();

  if (!state.viewing) {
    ctx.fillStyle = "#9fafaa";
    ctx.font = "700 28px Segoe UI";
    ctx.textAlign = "center";
    ctx.fillText("보기 버튼을 누르세요", center, center + 58);
    return;
  }

  group.riders.forEach((rider) => {
    const point = { lat: rider.lat, lon: rider.lon };
    const distance = Math.min(distanceMeters(group.own, point), 1000);
    const angle = toRad(bearing(group.own, point));
    const x = center + Math.sin(angle) * (distance / 1000) * radius;
    const y = center - Math.cos(angle) * (distance / 1000) * radius;
    const stale = rider.ageSeconds > 120;

    ctx.fillStyle = stale ? "#7e8b87" : "#f3c969";
    ctx.beginPath();
    ctx.arc(x, y, 8, 0, Math.PI * 2);
    ctx.fill();

    ctx.fillStyle = "#f2f7f3";
    ctx.font = "700 22px Segoe UI";
    ctx.textAlign = "left";
    ctx.fillText(rider.name, x + 14, y + 7);
  });
}

function renderList() {
  const riders = state.viewing ? group.riders : [];
  riderCount.textContent = `${riders.length} riders`;
  groupName.textContent = group.name;
  riderList.innerHTML = "";

  riders
    .map((rider) => ({ ...rider, distance: distanceMeters(group.own, { lat: rider.lat, lon: rider.lon }) }))
    .sort((a, b) => a.distance - b.distance)
    .forEach((rider) => {
      const stale = rider.ageSeconds > 120;
      const item = document.createElement("li");
      item.innerHTML = `
        <span class="dot ${stale ? "stale" : ""}"></span>
        <div>
          <div class="rider-name">${rider.name}</div>
          <div class="rider-meta">${stale ? "위치 오래됨" : `${rider.ageSeconds}초 전`} · ${((rider.speedMps || 0) * 3.6).toFixed(1)} km/h</div>
        </div>
        <div class="distance">${formatDistance(rider.distance)}</div>
      `;
      riderList.appendChild(item);
    });

  if (riders.length === 0) {
    const item = document.createElement("li");
    item.innerHTML = `
      <span class="dot stale"></span>
      <div>
        <div class="rider-name">${state.viewing ? "팀원 없음" : "보기 대기"}</div>
        <div class="rider-meta">${state.statusMessage}</div>
      </div>
      <div class="distance">--</div>
    `;
    riderList.appendChild(item);
  }
}

function render() {
  viewButton.textContent = state.viewing ? "팀 위치 숨기기" : "팀 위치 보기";
  shareButton.textContent = state.sharing ? "내 위치 공유 중지" : "내 위치 공유 시작";
  shareButton.classList.toggle("active", state.sharing);
  batteryMode.textContent = state.batterySaver ? "절약" : "일반";
  batteryButton.textContent = state.batterySaver ? "일반 전환" : "절약 전환";
  lastUpdated.textContent = state.lastUpdatedAt ? `${state.lastUpdatedAt.toLocaleTimeString("ko-KR")} 갱신` : "업데이트 대기";
  if (inviteLink.value === "--") inviteLink.value = currentWebUrl(accessKey);
  if (shareLink.value === "--") shareLink.value = currentWebUrl(shareKey);
  garminSetup.value = currentGarminSetup();
  drawMap();
  renderList();
}

async function copyText(value, label) {
  if (navigator.clipboard) {
    await navigator.clipboard.writeText(value);
    state.statusMessage = `${label} 복사됨`;
  } else {
    state.statusMessage = `${label}: ${value}`;
  }
}

async function withUiError(work) {
  try {
    await work();
  } catch (error) {
    state.statusMessage = error.message || "요청 실패";
  } finally {
    render();
  }
}

viewButton.addEventListener("click", () => withUiError(async () => {
  state.viewing = !state.viewing;
  if (state.viewing) await fetchTeamLocations();
}));

shareButton.addEventListener("click", () => withUiError(async () => {
  if (state.sharing) {
    state.sharing = false;
    state.shareSession = null;
    state.statusMessage = "내 위치 공유를 중지했습니다";
    return;
  }
  await startShareSession();
  if (state.viewing) await fetchTeamLocations();
}));

refreshButton.addEventListener("click", () => withUiError(async () => {
  if (state.sharing) await uploadOwnLocation();
  if (state.viewing) await fetchTeamLocations();
}));

createGroupButton.addEventListener("click", () => withUiError(async () => {
  await createGroup();
}));

copyInviteButton.addEventListener("click", () => withUiError(async () => {
  await copyText(inviteLink.value, "초대 링크");
}));

copyShareButton.addEventListener("click", () => withUiError(async () => {
  await copyText(shareLink.value, "공유 링크");
}));

copyGarminButton.addEventListener("click", () => withUiError(async () => {
  await copyText(garminSetup.value, "Garmin 설정");
}));

batteryButton.addEventListener("click", () => {
  state.batterySaver = !state.batterySaver;
  state.statusMessage = state.batterySaver ? "배터리 절약 모드" : "일반 배터리 모드";
  render();
});

render();
