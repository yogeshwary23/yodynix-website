// Serves a Flutter web build the way a CDN would: gzip for text and wasm,
// and index.html for any path that is not a file (clean URLs).
//
//   node serve.js [dir] [port]     (default: ../../build/web on 8090)
const fs = require('fs');
const http = require('http');
const path = require('path');
const zlib = require('zlib');

const root = path.resolve(process.argv[2] || path.join(__dirname, '../../build/web'));
const port = Number(process.argv[3] || 8090);
const types = {
  '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json',
  '.wasm': 'application/wasm', '.css': 'text/css', '.png': 'image/png', '.jpg': 'image/jpeg',
  '.webp': 'image/webp', '.svg': 'image/svg+xml', '.ttf': 'font/ttf', '.otf': 'font/otf', '.bin': 'application/octet-stream',
  '.xml': 'application/xml', '.txt': 'text/plain',
};
const compressible = new Set(['.html', '.js', '.mjs', '.json', '.wasm', '.css', '.svg', '.ttf', '.otf', '.bin', '.xml', '.txt', '']);
const gz = new Map();

http.createServer((req, res) => {
  let file = path.join(root, decodeURIComponent(req.url.split('?')[0]));
  if (!file.startsWith(root) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) file = path.join(root, 'index.html');
  const ext = path.extname(file);
  const headers = { 'Content-Type': types[ext] || 'application/octet-stream', 'Cache-Control': 'no-cache' };
  let body = fs.readFileSync(file);
  if (compressible.has(ext) && /gzip/.test(req.headers['accept-encoding'] || '')) {
    // Cached per file version, so a rebuilt or edited file is served fresh.
    const key = `${file}@${fs.statSync(file).mtimeMs}`;
    if (!gz.has(key)) gz.set(key, zlib.gzipSync(body, { level: 6 }));
    body = gz.get(key);
    headers['Content-Encoding'] = 'gzip';
  }
  res.writeHead(200, headers);
  res.end(body);
}).listen(port, () => console.log(`serving ${root} on http://localhost:${port}/`));
