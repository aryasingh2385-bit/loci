// Loci Desktop UI. Talks to the Rust side through Tauri commands.
const T = window.__TAURI__;
const invoke = (cmd, args) => T.core.invoke(cmd, args);
const $ = (id) => document.getElementById(id);

const state = {
  udid: null,
  pick: null,        // { lat, lon, name }
  live: null,        // { lat, lon, name, since }
  saved: JSON.parse(localStorage.getItem("loci.saved") || "[]"),
};

// ---------- Map ----------
const map = L.map("map", { zoomControl: true, attributionControl: true }).setView([30, 0], 2);
map.attributionControl.setPrefix(false);
// Esri's dark grey canvas: free, no key, and already monochrome.
const ESRI = "https://server.arcgisonline.com/ArcGIS/rest/services/Canvas";
const esriBase = L.tileLayer(`${ESRI}/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}`, {
  maxZoom: 16,
  attribution: "Tiles &copy; Esri, HERE, Garmin, &copy; OpenStreetMap contributors",
}).addTo(map);
const esriLabels = L.tileLayer(`${ESRI}/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}`, { maxZoom: 16 }).addTo(map);

// If Esri can't be reached, fall back to OpenStreetMap shown dark and grey.
let tileErrors = 0;
esriBase.on("tileerror", () => {
  if (++tileErrors !== 6) return;
  map.removeLayer(esriBase);
  map.removeLayer(esriLabels);
  L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
    maxZoom: 19,
    className: "osm-dark",
    attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
  }).addTo(map);
});

const pinIcon = (live) => L.divIcon({ className: "", html: `<div class="pin${live ? " live" : ""}"></div>`, iconSize: [24, 24], iconAnchor: [12, 12] });
let pickMarker = null;
let liveMarker = null;

map.on("click", (e) => choose(e.latlng.lat, e.latlng.lng, null));

function fmt(lat, lon) { return `${lat.toFixed(5)}, ${lon.toFixed(5)}`; }

async function choose(lat, lon, name, fly) {
  state.pick = { lat, lon, name: name || "Dropped pin" };
  if (pickMarker) pickMarker.setLatLng([lat, lon]); else pickMarker = L.marker([lat, lon], { icon: pinIcon(false) }).addTo(map);
  if (fly) map.flyTo([lat, lon], Math.max(map.getZoom(), 15), { duration: 0.8 });
  $("pickCard").hidden = false;
  $("pickName").textContent = state.pick.name;
  $("pickCoords").textContent = fmt(lat, lon);
  $("saveBtn").textContent = isSaved(lat, lon) ? "★" : "☆";
  if (!name) {
    const n = await reverse(lat, lon);
    if (n && state.pick && state.pick.lat === lat) { state.pick.name = n; $("pickName").textContent = n; }
  }
}

// ---------- Search (OpenStreetMap) ----------
let searchTimer = null;
$("search").addEventListener("input", () => {
  clearTimeout(searchTimer);
  const q = $("search").value.trim();
  const coords = q.match(/^\s*(-?\d+(?:\.\d+)?)\s*[, ]\s*(-?\d+(?:\.\d+)?)\s*$/);
  if (coords) {
    const lat = parseFloat(coords[1]), lon = parseFloat(coords[2]);
    if (Math.abs(lat) <= 90 && Math.abs(lon) <= 180) {
      renderResults([{ name: "Coordinates", addr: fmt(lat, lon), lat, lon }]);
      return;
    }
  }
  if (q.length < 3) { renderResults([]); return; }
  searchTimer = setTimeout(() => search(q), 450);
});

async function search(q) {
  try {
    const r = await fetch(`https://nominatim.openstreetmap.org/search?format=jsonv2&limit=6&q=${encodeURIComponent(q)}`, { headers: { "Accept-Language": navigator.language } });
    const list = await r.json();
    renderResults(list.map((x) => ({
      name: x.name || x.display_name.split(",")[0],
      addr: x.display_name,
      lat: parseFloat(x.lat),
      lon: parseFloat(x.lon),
    })));
  } catch { renderResults([]); }
}

async function reverse(lat, lon) {
  try {
    const r = await fetch(`https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=16&lat=${lat}&lon=${lon}`);
    const x = await r.json();
    if (!x || !x.display_name) return null;
    const a = x.address || {};
    return x.name || a.road || a.suburb || a.city || a.town || x.display_name.split(",")[0];
  } catch { return null; }
}

function renderResults(items) {
  const ul = $("results");
  ul.innerHTML = "";
  for (const it of items) {
    const li = document.createElement("li");
    li.innerHTML = `<div class="name"><div></div><div class="addr"></div></div>`;
    li.querySelector(".name div").textContent = it.name;
    li.querySelector(".addr").textContent = it.addr;
    li.onclick = () => { renderResults([]); $("search").value = ""; choose(it.lat, it.lon, it.name, true); };
    ul.appendChild(li);
  }
}

// ---------- Saved places ----------
function isSaved(lat, lon) { return state.saved.some((s) => Math.abs(s.lat - lat) < 1e-5 && Math.abs(s.lon - lon) < 1e-5); }
function persist() { localStorage.setItem("loci.saved", JSON.stringify(state.saved)); renderSaved(); }
function renderSaved() {
  const ul = $("saved");
  ul.innerHTML = "";
  if (!state.saved.length) { ul.innerHTML = `<li class="empty">Star a place to keep it here.</li>`; return; }
  state.saved.forEach((s, i) => {
    const li = document.createElement("li");
    li.innerHTML = `<div class="name"><div></div><div class="addr"></div></div><button class="del" title="Remove">×</button>`;
    li.querySelector(".name div").textContent = s.name;
    li.querySelector(".addr").textContent = fmt(s.lat, s.lon);
    li.onclick = () => choose(s.lat, s.lon, s.name, true);
    li.querySelector(".del").onclick = (e) => { e.stopPropagation(); state.saved.splice(i, 1); persist(); };
    ul.appendChild(li);
  });
}
$("saveBtn").onclick = () => {
  const p = state.pick; if (!p) return;
  if (isSaved(p.lat, p.lon)) state.saved = state.saved.filter((s) => !(Math.abs(s.lat - p.lat) < 1e-5 && Math.abs(s.lon - p.lon) < 1e-5));
  else state.saved.unshift({ name: p.name, lat: p.lat, lon: p.lon });
  $("saveBtn").textContent = isSaved(p.lat, p.lon) ? "★" : "☆";
  persist();
};

// ---------- Go / Stop ----------
$("goBtn").onclick = async () => {
  const p = state.pick; if (!p) return;
  if (!state.udid) { toast("Plug in your iPhone first. The Setup tab walks you through it.", true); return; }
  $("goBtn").disabled = true;
  $("goBtn").textContent = "Connecting…";
  try {
    await invoke("set_location", { udid: state.udid, lat: p.lat, lon: p.lon });
    state.live = { ...p, since: state.live ? state.live.since : Date.now() };
    if (liveMarker) liveMarker.setLatLng([p.lat, p.lon]); else liveMarker = L.marker([p.lat, p.lon], { icon: pinIcon(true) }).addTo(map);
    if (pickMarker) { map.removeLayer(pickMarker); pickMarker = null; }
    $("pickCard").hidden = true;
    showStatus();
  } catch (e) {
    toast(String(e), true);
  } finally {
    $("goBtn").disabled = false;
    $("goBtn").textContent = state.live ? "Move here" : "Go here";
  }
};

$("stopBtn").onclick = async () => {
  if (state.udid) { try { await invoke("stop", { udid: state.udid }); } catch {} }
  state.live = null;
  if (liveMarker) { map.removeLayer(liveMarker); liveMarker = null; }
  $("statusCard").hidden = true;
  $("goBtn").textContent = "Go here";
  toast("Stopped. Your iPhone has its real location back.");
};

function showStatus() {
  $("statusCard").hidden = !state.live;
  if (!state.live) return;
  $("statusPlace").textContent = state.live.name;
  $("statusText").textContent = "Active";
}
setInterval(async () => {
  if (!state.live) return;
  const s = Math.floor((Date.now() - state.live.since) / 1000);
  const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sec = s % 60;
  $("timer").textContent = h ? `${h}:${String(m).padStart(2, "0")}:${String(sec).padStart(2, "0")}` : `${m}:${String(sec).padStart(2, "0")}`;
}, 1000);

// ---------- Devices ----------
let lastDeviceError = null;
let deviceList = [];
async function refreshDevices() {
  try {
    deviceList = await invoke("devices");
    lastDeviceError = null;
    if (!deviceList.some((d) => d.udid === state.udid)) state.udid = deviceList.length ? deviceList[0].udid : null;
  } catch (e) {
    lastDeviceError = String(e);
    deviceList = [];
    state.udid = null;
  }
  renderDevice();
  if (state.live && !state.udid) {
    state.live = null; showStatus();
    if (liveMarker) { map.removeLayer(liveMarker); liveMarker = null; }
    toast("The iPhone disconnected, so it's back on its real location.", true);
  }
}

function renderDevice() {
  const d = deviceList.find((x) => x.udid === state.udid);
  $("deviceLabel").textContent = d ? `${d.name}${d.usb ? "" : " · Wi-Fi"}` : lastDeviceError ? "Phone support not installed" : "No iPhone connected";
  $("deviceDot").classList.toggle("on", !!d);
  const menu = $("deviceMenu");
  menu.innerHTML = "";
  if (!deviceList.length) {
    const li = document.createElement("li");
    li.className = "muted";
    li.textContent = lastDeviceError ? "Install iTunes from apple.com, then plug in your iPhone." : "Plug in your iPhone with a cable and unlock it.";
    menu.appendChild(li);
    return;
  }
  for (const x of deviceList) {
    const li = document.createElement("li");
    li.innerHTML = `<span class="dot on"></span><span></span><span class="check"></span>`;
    li.children[1].textContent = `${x.name}${x.usb ? "" : " · Wi-Fi"}`;
    li.children[2].textContent = x.udid === state.udid ? "✓" : "";
    li.onclick = () => { state.udid = x.udid; closeMenu(); renderDevice(); refreshSetup(); };
    menu.appendChild(li);
  }
}

function closeMenu() { $("deviceMenu").hidden = true; $("device").classList.remove("open"); }
$("deviceBtn").onclick = (e) => {
  e.stopPropagation();
  const open = $("deviceMenu").hidden;
  $("deviceMenu").hidden = !open;
  $("device").classList.toggle("open", open);
};
document.addEventListener("click", (e) => { if (!$("device").contains(e.target)) closeMenu(); });

// ---------- Setup guide ----------
function mark(step, done) {
  const li = document.querySelector(`[data-step="${step}"]`);
  if (li) li.classList.toggle("done", !!done);
}
async function refreshSetup() {
  mark("service", !lastDeviceError);
  mark("plugged", !!state.udid);
  if (!state.udid) { ["paired", "devmode", "image"].forEach((s) => mark(s, false)); return; }
  try {
    const s = await invoke("status", { udid: state.udid });
    mark("paired", s.paired);
    mark("devmode", s.developer_mode);
    mark("image", s.image_mounted);
  } catch { /* phone busy or locked */ }
}

async function act(btn, fn, ok) {
  btn.disabled = true;
  const label = btn.textContent;
  btn.textContent = "Working…";
  try { await fn(); if (ok) toast(ok); } catch (e) { toast(String(e), true); }
  finally { btn.disabled = false; btn.textContent = label; refreshSetup(); }
}

document.querySelectorAll("[data-action]").forEach((btn) => {
  btn.onclick = () => {
    const udid = state.udid;
    const need = () => { if (!udid) throw "Plug in and unlock your iPhone first."; };
    switch (btn.dataset.action) {
      case "pair": return act(btn, async () => { need(); toast("Tap Trust on your iPhone and enter your passcode."); await invoke("pair", { udid }); }, "This computer is trusted.");
      case "reveal": return act(btn, async () => { need(); await invoke("reveal_developer_mode", { udid }); }, "Now open Settings ▸ Privacy & Security ▸ Developer Mode on the iPhone.");
      case "mount": return act(btn, async () => { need(); await invoke("mount_image", { udid }); }, "Location access is set up. You can use the Map now.");
      case "copySource": navigator.clipboard.writeText($("sourceUrl").textContent); return toast("Copied.");
      case "exportPairing": return act(btn, async () => {
        need();
        const path = await T.dialog.save({ defaultPath: "rppairing.plist", filters: [{ name: "Pairing file", extensions: ["plist"] }] });
        if (!path) return;
        await invoke("export_pairing", { udid, path });
      }, "Saved. Send it to your iPhone and import it in Loci.");
    }
  };
});
document.querySelectorAll("a[data-href]").forEach((a) => {
  a.onclick = (e) => { e.preventDefault(); T.opener.openUrl(a.dataset.href); };
});

// ---------- Tabs, toast ----------
document.querySelectorAll(".tab").forEach((t) => {
  t.onclick = () => {
    document.querySelectorAll(".tab").forEach((x) => x.classList.toggle("active", x === t));
    $("mapPanel").hidden = t.dataset.view !== "map";
    $("setupPanel").hidden = t.dataset.view !== "setup";
    if (t.dataset.view === "setup") refreshSetup();
  };
});

let toastTimer = null;
function toast(msg, error) {
  const el = $("toast");
  el.textContent = msg;
  el.classList.toggle("error", !!error);
  el.hidden = false;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => (el.hidden = true), error ? 7000 : 3500);
}

// ---------- Start ----------
renderSaved();
(async () => {
  await refreshDevices();
  await refreshSetup();
  // First run: open the guide if anything isn't set up yet.
  if (!state.udid || document.querySelectorAll("#computerSteps li:not(.done)").length) {
    document.querySelector('.tab[data-view="setup"]').click();
  }
})();
setInterval(async () => {
  await refreshDevices();
  if (!$("setupPanel").hidden) refreshSetup();
}, 4000);
