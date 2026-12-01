// Visor de sprites: lista todo assets/images, corta cada PNG en fotogramas según
// assets/animations.json y lo anima. Se actualiza solo cuando cambia un archivo.

const $ = (sel) => document.querySelector(sel);
const COLORS = ["blue", "red", "black", "yellow", "purple"];

const state = {
  files: [],
  animations: { defaultFps: 10, rules: [] },
  versions: new Map(), // ruta -> contador para saltarse la caché del navegador
  analysis: new Map(), // "ruta@versión" -> Promise<análisis>
  prefix: "",
  zoom: 0.75,
  detail: null, // {file, row, frame, playing, fps, zoom}
};

// ---------- Reglas de animations.json ----------

function globToRegex(glob) {
  let re = "";
  for (let i = 0; i < glob.length; i++) {
    const c = glob[i];
    if (c === "*" && glob[i + 1] === "*") {
      re += ".*";
      i++;
    } else if (c === "*") re += "[^/]*";
    else re += c.replace(/[.+?^${}()|[\]\\]/g, "\\$&");
  }
  return new RegExp(`^${re}$`);
}

function specFor(imagePath, w, h) {
  const rel = imagePath.replace(/^images\//, "");
  const spec = { fps: state.animations.defaultFps ?? 10 };
  for (const rule of state.animations.rules ?? []) {
    rule._re ??= globToRegex(rule.match);
    if (rule._re.test(rel)) Object.assign(spec, rule);
  }
  delete spec.match;
  delete spec._re;
  if (!spec.type) spec.type = w > h && w % h === 0 ? "strip" : "static";
  if (spec.type === "static") spec.frame = [w, h];
  if (!spec.frame) spec.frame = [h, h];
  return spec;
}

// ---------- Análisis de una imagen: qué fotogramas tiene cada fila ----------

function loadImage(src) {
  return new Promise((resolve, reject) => {
    const img = new Image();
    img.onload = () => resolve(img);
    img.onerror = () => reject(new Error(`No carga ${src}`));
    img.src = src;
  });
}

function urlFor(assetPath) {
  return `/assets/${assetPath}?v=${state.versions.get(assetPath) ?? 0}`;
}

// specPath: ruta cuyas reglas se aplican (el original del pack usa las de su copia de trabajo).
function analyze(assetPath, specPath = assetPath) {
  const key = `${assetPath}@${state.versions.get(assetPath) ?? 0}`;
  if (!state.analysis.has(key)) state.analysis.set(key, doAnalyze(assetPath, specPath));
  return state.analysis.get(key);
}

async function doAnalyze(assetPath, specPath) {
  const img = await loadImage(urlFor(assetPath));
  const w = img.naturalWidth;
  const h = img.naturalHeight;
  const spec = specFor(specPath, w, h);
  const [fw, fh] = spec.frame;
  const cols = Math.max(1, Math.floor(w / fw));
  const rowsCount = spec.type === "grid" ? Math.max(1, Math.floor(h / fh)) : 1;

  let pixels = null;
  if (spec.type !== "static") {
    const c = document.createElement("canvas");
    c.width = w;
    c.height = h;
    const ctx = c.getContext("2d", { willReadFrequently: true });
    ctx.drawImage(img, 0, 0);
    pixels = ctx.getImageData(0, 0, w, h).data;
  }
  const isEmpty = (x0, y0) => {
    for (let y = y0; y < y0 + fh; y++)
      for (let x = x0; x < x0 + fw; x++) if (pixels[(y * w + x) * 4 + 3] !== 0) return false;
    return true;
  };

  const rows = [];
  for (let r = 0; r < rowsCount; r++) {
    let frames = [];
    for (let col = 0; col < cols; col++) frames.push({ x: col * fw, y: r * fh, empty: pixels ? isEmpty(col * fw, r * fh) : false });
    while (frames.length > 1 && frames.at(-1).empty) frames.pop(); // recorta huecos finales
    if (frames.length === 1 && frames[0].empty) continue; // fila vacía
    const name = spec.rows?.[r] ?? (rowsCount > 1 ? `fila ${r + 1}` : "");
    rows.push({ name, index: r, frames });
  }
  return { img, w, h, spec, rows };
}

// ---------- Dibujo ----------

function drawFrame(canvas, a, row, frameIndex, scale) {
  const f = row.frames[frameIndex % row.frames.length];
  const [fw, fh] = a.spec.frame;
  const cw = Math.max(1, Math.round(fw * scale));
  const ch = Math.max(1, Math.round(fh * scale));
  if (canvas.width !== cw || canvas.height !== ch) {
    canvas.width = cw;
    canvas.height = ch;
  }
  const ctx = canvas.getContext("2d");
  ctx.imageSmoothingEnabled = false;
  ctx.clearRect(0, 0, cw, ch);
  ctx.drawImage(a.img, f.x, f.y, fw, fh, 0, 0, cw, ch);
}

// Un solo bucle para todos los lienzos visibles.
const animated = new Set(); // {canvas, a, row, scaleFn, last}
const visible = new WeakSet();
const observer = new IntersectionObserver((entries) => {
  for (const e of entries) {
    if (e.isIntersecting) {
      visible.add(e.target);
      e.target.dispatchEvent(new Event("visible"));
    } else visible.delete(e.target);
  }
}, { rootMargin: "300px" });

function tick(t) {
  for (const item of animated) {
    if (!item.canvas.isConnected) {
      animated.delete(item);
      continue;
    }
    if (!visible.has(item.card)) continue;
    const n = item.row.frames.length;
    const idx = Math.floor((t / 1000) * item.a.spec.fps) % n;
    if (idx !== item.last || item.dirty) {
      drawFrame(item.canvas, item.a, item.row, idx, item.scale());
      item.last = idx;
      item.dirty = false;
    }
  }
  tickDetail(t);
  requestAnimationFrame(tick);
}
requestAnimationFrame(tick);

// ---------- Filtros ----------

function matchesFilters(file) {
  if (state.prefix && !file.path.startsWith(state.prefix)) return false;
  const color = $("#color").value;
  if (color) {
    const segs = file.path.toLowerCase().split(/[/_.]/);
    if (!segs.includes(color)) return false;
  }
  const status = $("#status").value;
  if (status && file.status !== status) return false;
  const terms = $("#search").value.toLowerCase().split(/\s+/).filter(Boolean);
  return terms.every((t) => file.path.toLowerCase().includes(t));
}

// ---------- Árbol de carpetas ----------

function renderTree() {
  const root = { children: new Map(), count: 0 };
  for (const f of state.files) {
    const parts = f.path.split("/").slice(1, -1); // sin "images/" ni el archivo
    let node = root;
    root.count++;
    for (const p of parts) {
      if (!node.children.has(p)) node.children.set(p, { children: new Map(), count: 0 });
      node = node.children.get(p);
      node.count++;
    }
  }
  const build = (node, prefix, depth) => {
    const ul = document.createElement("ul");
    for (const [name, child] of [...node.children].sort((a, b) => a[0].localeCompare(b[0]))) {
      const li = document.createElement("li");
      const full = `${prefix}${name}/`;
      const btn = document.createElement("button");
      btn.textContent = `${name} `;
      btn.dataset.prefix = full;
      btn.innerHTML += `<small>${child.count}</small>`;
      if (state.prefix === full) btn.classList.add("active");
      btn.onclick = () => {
        state.prefix = state.prefix === full ? "" : full;
        renderTree();
        renderGrid();
      };
      li.append(btn);
      if (child.children.size && (depth < 1 || state.prefix.startsWith(full))) li.append(build(child, full, depth + 1));
      ul.append(li);
    }
    return ul;
  };
  const all = document.createElement("button");
  all.textContent = "Todo ";
  all.innerHTML += `<small>${root.count}</small>`;
  all.onclick = () => {
    state.prefix = "";
    $("#status").value = "";
    renderTree();
    renderGrid();
  };
  if (!state.prefix && !$("#status").value) all.classList.add("active");
  else all.classList.remove("active");

  // Categorías de nuestro trabajo: arte nuevo (sin original) y sprites editados.
  const ours = document.createElement("div");
  ours.className = "ours";
  for (const [status, label] of [["new", "★ Nuevos"], ["edited", "✎ Editados"]]) {
    const n = state.files.filter((f) => f.status === status).length;
    const btn = document.createElement("button");
    btn.className = `cat-${status}`;
    btn.textContent = `${label} `;
    btn.innerHTML += `<small>${n}</small>`;
    if ($("#status").value === status && !state.prefix) btn.classList.add("active");
    btn.onclick = () => {
      state.prefix = "";
      $("#status").value = $("#status").value === status ? "" : status;
      renderTree();
      renderGrid();
    };
    ours.append(btn);
  }
  $("#tree").replaceChildren(ours, all, build(root, "images/", 0));
}

// ---------- Rejilla de tarjetas ----------

const STATUS_LABEL = { edited: "editado", new: "nuevo", original: "" };

function cardFor(file) {
  const card = document.createElement("article");
  card.className = `card ${file.status}`;
  card.dataset.path = file.path;
  const name = file.path.split("/").at(-1);
  const folder = file.path.split("/").slice(1, -1).join("/");
  card.innerHTML = `
    <div class="preview"><span class="loading">…</span></div>
    <div class="info">
      <strong title="${file.path}">${name}</strong>
      ${STATUS_LABEL[file.status] ? `<span class="badge ${file.status}">${STATUS_LABEL[file.status]}</span>` : ""}
      <div class="folder">${folder}</div>
      <div class="dims"></div>
    </div>`;
  card.onclick = () => openDetail(file);
  card.addEventListener("visible", () => fillCard(card, file), { once: true });
  observer.observe(card);
  return card;
}

async function fillCard(card, file) {
  let a;
  try {
    a = await analyze(file.path);
  } catch (err) {
    card.querySelector(".preview").textContent = err.message;
    return;
  }
  const animOnly = $("#animOnly").checked;
  const isAnim = a.rows.some((r) => r.frames.length > 1);
  card.hidden = animOnly && !isAnim;
  const preview = card.querySelector(".preview");
  preview.replaceChildren();
  // Las imágenes fijas grandes (tilesets, banners) se limitan para no romper la rejilla.
  const [fw, fh] = a.spec.frame;
  const scale = () => (a.spec.type === "static" ? Math.min(state.zoom, 256 / Math.max(fw, fh)) : state.zoom);
  for (const row of a.rows) {
    const wrap = document.createElement("figure");
    const canvas = document.createElement("canvas");
    wrap.append(canvas);
    if (row.name) {
      const cap = document.createElement("figcaption");
      cap.textContent = `${row.name} · ${row.frames.length}`;
      wrap.append(cap);
    }
    preview.append(wrap);
    animated.add({ canvas, card, a, row, scale, last: -1, dirty: true });
  }
  const frames = a.rows.reduce((s, r) => s + r.frames.length, 0);
  card.querySelector(".dims").textContent =
    a.spec.type === "static"
      ? `${a.w}×${a.h} · fija`
      : `${a.w}×${a.h} · fotograma ${fw}×${fh} · ${frames} fotogr.${a.rows.length > 1 ? ` en ${a.rows.length} filas` : ""}`;
}

function renderGrid() {
  const shown = state.files.filter(matchesFilters);
  $("#count").textContent = `${shown.length} / ${state.files.length}`;
  $("#grid").replaceChildren(...shown.map(cardFor));
}

function redrawAll() {
  for (const item of animated) item.dirty = true;
}

// ---------- Detalle ----------

async function openDetail(file, keepRow = false) {
  const a = await analyze(file.path);
  let original = null;
  let originalLabel = "Original del pack";
  if (file.status === "edited" && file.source) original = await analyze(file.source, file.path).catch(() => null);
  else if (file.base) {
    original = await analyze(file.base).catch(() => null);
    originalLabel = `Basado en: ${file.base.split("/").at(-1)}`;
  }
  const prev = state.detail;
  state.detail = {
    file, a, original,
    row: keepRow && prev ? Math.min(prev.row, a.rows.length - 1) : 0,
    frame: 0,
    playing: prev?.playing ?? true,
    fps: a.spec.fps,
    zoom: Number($("#dZoom").value),
    start: performance.now(),
  };
  $("#dTitle").textContent = file.path.replace(/^images\//, "");
  $("#dFps").value = a.spec.fps;
  $("#dRow").replaceChildren(...a.rows.map((r, i) => new Option(`${r.name || "única"} (${r.frames.length})`, i)));
  $("#dRow").value = state.detail.row;
  $("#dRowWrap").hidden = a.rows.length < 2;

  const panes = [{ label: file.status === "edited" ? "Editado" : STATUS_LABEL[file.status] || "Original", a }];
  if (original) panes.push({ label: originalLabel, a: original });
  $("#dCompare").replaceChildren(
    ...panes.map((p) => {
      const fig = document.createElement("figure");
      const canvas = document.createElement("canvas");
      canvas.dataset.role = "big";
      canvas._a = p.a;
      const cap = document.createElement("figcaption");
      cap.textContent = p.label;
      fig.append(canvas, cap);
      return fig;
    }),
  );
  renderStrip();
  $("#dMeta").textContent = JSON.stringify(
    {
      archivo: `assets/${file.path}`,
      original: file.source ? `assets/${file.source}` : null,
      basadoEn: file.base ? `assets/${file.base}` : null,
      estado: file.status,
      tamano: [a.w, a.h],
      regla: a.spec,
      filas: a.rows.map((r) => ({ nombre: r.name, indice: r.index, fotogramas: r.frames.length })),
    },
    null,
    2,
  );
  updatePlayButton();
  if (!$("#detail").open) $("#detail").showModal();
}

function renderStrip() {
  const d = state.detail;
  const row = d.a.rows[d.row];
  if (!row) return $("#dStrip").replaceChildren();
  $("#dStrip").replaceChildren(
    ...row.frames.map((f, i) => {
      const c = document.createElement("canvas");
      drawFrame(c, d.a, row, i, Math.min(1, 96 / Math.max(...d.a.spec.frame)));
      c.title = `Fotograma ${i + 1}${f.empty ? " (vacío)" : ""}`;
      c.onclick = () => {
        d.playing = false;
        d.frame = i;
        updatePlayButton();
      };
      return c;
    }),
  );
}

function tickDetail(t) {
  const d = state.detail;
  if (!d || !$("#detail").open) return;
  const row = d.a.rows[d.row];
  if (!row) return;
  if (d.playing) d.frame = Math.floor(((t - d.start) / 1000) * d.fps) % row.frames.length;
  for (const c of document.querySelectorAll('#dCompare canvas[data-role="big"]')) {
    const r = c._a.rows[Math.min(d.row, c._a.rows.length - 1)];
    if (r) drawFrame(c, c._a, r, d.frame, d.zoom);
  }
  $("#dFrame").textContent = `${d.frame + 1} / ${row.frames.length}`;
  [...$("#dStrip").children].forEach((c, i) => c.classList.toggle("current", i === d.frame));
}

function updatePlayButton() {
  $("#dPlay").textContent = state.detail?.playing ? "⏸ Pausa" : "▶ Reproducir";
}

$("#dClose").onclick = () => $("#detail").close();
$("#detail").addEventListener("close", () => (state.detail = null));
$("#dPlay").onclick = () => {
  const d = state.detail;
  d.playing = !d.playing;
  if (d.playing) d.start = performance.now() - (d.frame / d.fps) * 1000;
  updatePlayButton();
};
const step = (delta) => {
  const d = state.detail;
  d.playing = false;
  const n = d.a.rows[d.row].frames.length;
  d.frame = (d.frame + delta + n) % n;
  updatePlayButton();
};
$("#dPrev").onclick = () => step(-1);
$("#dNext").onclick = () => step(1);
$("#dFps").oninput = (e) => state.detail && (state.detail.fps = Math.max(1, Number(e.target.value) || 10));
$("#dZoom").oninput = (e) => state.detail && (state.detail.zoom = Number(e.target.value));
$("#dRow").onchange = (e) => {
  state.detail.row = Number(e.target.value);
  state.detail.frame = 0;
  renderStrip();
};
document.addEventListener("keydown", (e) => {
  if (!state.detail) return;
  if (e.key === "ArrowLeft") step(-1);
  if (e.key === "ArrowRight") step(1);
  if (e.key === " ") {
    e.preventDefault();
    $("#dPlay").click();
  }
});

// ---------- Controles generales ----------

for (const id of ["#search", "#color", "#animOnly"]) $(id).addEventListener("input", renderGrid);
$("#status").addEventListener("input", () => {
  renderTree();
  renderGrid();
});
$("#zoom").oninput = (e) => {
  state.zoom = Number(e.target.value);
  $("#zoomOut").textContent = `${state.zoom}×`;
  redrawAll();
};
$("#bg").onchange = (e) => (document.body.dataset.bg = e.target.value);
document.body.dataset.bg = $("#bg").value;
$("#zoomOut").textContent = `${state.zoom}×`;

// ---------- Carga y recarga en vivo ----------

async function loadList() {
  const res = await fetch("/api/list");
  const data = await res.json();
  state.files = data.files;
  state.animations = data.animations;
}

function toast(msg) {
  const el = $("#toast");
  el.textContent = msg;
  el.classList.add("show");
  clearTimeout(toast.t);
  toast.t = setTimeout(() => el.classList.remove("show"), 2500);
}

async function onChange(paths) {
  const rulesChanged = paths.includes("animations.json");
  for (const p of paths) if (p.startsWith("images/")) state.versions.set(p, (state.versions.get(p) ?? 0) + 1);
  const before = state.files.map((f) => f.path).join("\n");
  await loadList();
  if (rulesChanged) state.analysis.clear();
  const sameFiles = before === state.files.map((f) => f.path).join("\n");
  if (!sameFiles || rulesChanged) {
    renderTree();
    renderGrid();
  } else {
    // Solo se rehacen las tarjetas tocadas.
    for (const p of paths) {
      const old = document.querySelector(`.card[data-path="${CSS.escape(p)}"]`);
      const file = state.files.find((f) => f.path === p);
      if (old && file) {
        const fresh = cardFor(file);
        fresh.classList.add("flash");
        old.replaceWith(fresh);
      }
    }
  }
  if (state.detail) {
    const file = state.files.find((f) => f.path === state.detail.file.path);
    if (file && (rulesChanged || paths.includes(file.path))) openDetail(file, true);
  }
  toast(`Actualizado: ${paths.map((p) => p.split("/").at(-1)).join(", ")}`);
}

function connect() {
  const es = new EventSource("/events");
  es.onopen = () => $("#live").classList.add("on");
  es.onerror = () => $("#live").classList.remove("on");
  es.onmessage = (e) => {
    const msg = JSON.parse(e.data);
    if (msg.reload) location.reload();
    else onChange(msg.paths);
  };
}

window.viewer = { state, analyze }; // para depurar desde la consola

await loadList();
renderTree();
renderGrid();
connect();
