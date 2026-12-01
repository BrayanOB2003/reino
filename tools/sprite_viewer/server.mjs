// Visor de sprites con recarga en vivo. Sin dependencias: solo Node.
//   npm run viewer        (o: node tools/sprite_viewer/server.mjs)
// Abre http://localhost:4321
//
// - Sirve assets/ y la página del visor.
// - /api/list: todos los PNG de assets/images con su original (si existe) y si difiere de él.
// - /events: Server-Sent Events; avisa al navegador cuando cambia cualquier archivo de assets/.

import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "../..");
const ASSETS = path.join(ROOT, "assets");
const IMAGES = path.join(ASSETS, "images");
const PORT = Number(process.env.PORT || 4321);

const MIME = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".png": "image/png",
};

function walk(dir) {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) out.push(...walk(full));
    else if (entry.name.toLowerCase().endsWith(".png")) out.push(full);
  }
  return out;
}

const hashCache = new Map(); // ruta -> {key, hash}
function hashOf(file) {
  const st = fs.statSync(file);
  const key = `${st.size}:${st.mtimeMs}`;
  const hit = hashCache.get(file);
  if (hit && hit.key === key) return hit.hash;
  const hash = crypto.createHash("md5").update(fs.readFileSync(file)).digest("hex");
  hashCache.set(file, { key, hash });
  return hash;
}

function readJson(file, fallback) {
  try {
    return JSON.parse(fs.readFileSync(file, "utf8"));
  } catch (err) {
    if (err.code !== "ENOENT") console.warn(`No pude leer ${file}: ${err.message}`);
    return fallback;
  }
}

function list() {
  const sourceMap = readJson(path.join(ASSETS, "source_map.json"), {});
  // arte nuevo generado a partir de otro sprite (lo escriben los scripts de tools/edits)
  const derivedMap = readJson(path.join(ASSETS, "derived_map.json"), {});
  const files = walk(IMAGES)
    .map((full) => {
      const rel = path.relative(ASSETS, full).split(path.sep).join("/");
      const source = sourceMap[rel] ?? null;
      const sourceFull = source && path.join(ASSETS, source);
      let status = "new"; // sin original: arte nuevo nuestro
      if (sourceFull && fs.existsSync(sourceFull)) {
        status = hashOf(full) === hashOf(sourceFull) ? "original" : "edited";
      }
      const base = derivedMap[rel] && fs.existsSync(path.join(ASSETS, derivedMap[rel])) ? derivedMap[rel] : null;
      return { path: rel, source, base, status, mtime: fs.statSync(full).mtimeMs };
    })
    .sort((a, b) => a.path.localeCompare(b.path));
  const animations = readJson(path.join(ASSETS, "animations.json"), { rules: [] });
  return { files, animations };
}

// --- Recarga en vivo ---
const clients = new Set();
let pending = new Set();
let timer = null;
fs.watch(ASSETS, { recursive: true }, (_event, filename) => {
  if (!filename || filename.includes(".DS_Store") || filename.startsWith("_source")) return;
  pending.add(filename.split(path.sep).join("/"));
  clearTimeout(timer);
  // Aseprite y los editores escriben en varios pasos: esperamos a que terminen.
  timer = setTimeout(() => {
    const paths = [...pending];
    pending = new Set();
    console.log(`cambio: ${paths.join(", ")}`);
    for (const res of clients) res.write(`data: ${JSON.stringify({ paths })}\n\n`);
  }, 150);
});
// El propio visor también se recarga si lo editamos.
fs.watch(HERE, () => {
  for (const res of clients) res.write(`data: ${JSON.stringify({ reload: true })}\n\n`);
});

function sendFile(res, file) {
  fs.readFile(file, (err, data) => {
    if (err) {
      res.writeHead(404).end("No encontrado");
      return;
    }
    res.writeHead(200, {
      "Content-Type": MIME[path.extname(file).toLowerCase()] ?? "application/octet-stream",
      "Cache-Control": "no-store",
    });
    res.end(data);
  });
}

http
  .createServer((req, res) => {
    const url = new URL(req.url, "http://localhost");
    const p = decodeURIComponent(url.pathname);

    if (p === "/api/list") {
      res.writeHead(200, { "Content-Type": MIME[".json"], "Cache-Control": "no-store" });
      res.end(JSON.stringify(list()));
      return;
    }
    if (p === "/events") {
      res.writeHead(200, {
        "Content-Type": "text/event-stream",
        "Cache-Control": "no-store",
        Connection: "keep-alive",
      });
      res.write(": conectado\n\n");
      clients.add(res);
      req.on("close", () => clients.delete(res));
      return;
    }
    if (p.startsWith("/assets/")) {
      const file = path.join(ASSETS, p.slice("/assets/".length));
      if (!file.startsWith(ASSETS + path.sep)) return res.writeHead(403).end();
      return sendFile(res, file);
    }
    const file = path.join(HERE, p === "/" ? "index.html" : p);
    if (!file.startsWith(HERE + path.sep)) return res.writeHead(403).end();
    sendFile(res, file);
  })
  .listen(PORT, () => console.log(`Visor de sprites en http://localhost:${PORT}`));
