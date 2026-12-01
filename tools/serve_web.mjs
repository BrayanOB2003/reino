// Servidor estático sin caché para probar la build web del juego.
//   node tools/serve_web.mjs <carpeta> [puerto]
// Con el servidor de Python el navegador guardaba en caché los assets (p. ej. animations.json)
// y tras recompilar seguía usando la versión vieja.
import http from "node:http";
import fs from "node:fs";
import path from "node:path";

const root = path.resolve(process.argv[2] ?? "apps/game/build/web");
const port = Number(process.argv[3] ?? 4400);
const MIME = {
  ".html": "text/html; charset=utf-8", ".js": "text/javascript", ".mjs": "text/javascript",
  ".json": "application/json", ".wasm": "application/wasm", ".png": "image/png",
  ".css": "text/css", ".tmx": "application/xml", ".otf": "font/otf", ".ttf": "font/ttf",
};

http.createServer((req, res) => {
  let p = decodeURIComponent(new URL(req.url, "http://x").pathname);
  if (p.endsWith("/")) p += "index.html";
  const file = path.join(root, p);
  if (!file.startsWith(root)) return res.writeHead(403).end();
  fs.readFile(file, (err, data) => {
    if (err) return res.writeHead(404).end("No encontrado");
    res.writeHead(200, {
      "Content-Type": MIME[path.extname(file)] ?? "application/octet-stream",
      "Cache-Control": "no-store",
    });
    res.end(data);
  });
}).listen(port, () => console.log(`Sirviendo ${root} en http://localhost:${port}`));
