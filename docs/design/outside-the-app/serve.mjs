// Serves the "outside the app" design prototype on localhost. It reads the mockup's character art and the app's
// fonts from their own folders, so the server's root is the repository and only those folders are served.
// Usage: node docs/design/outside-the-app/serve.mjs [port]   (default 8141), then open http://127.0.0.1:<port>/
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { dirname, extname, join, normalize, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..', '..');
const port = Number(process.argv[2] ?? 8141);
const HOME = '/docs/design/outside-the-app/';
const SERVED = ['docs/design/outside-the-app', 'docs/design/mockup', 'SillyTavern/Fonts'].map((folder) => join(root, folder) + sep);

const TYPES = {
    '.html': 'text/html; charset=utf-8',
    '.css': 'text/css; charset=utf-8',
    '.js': 'text/javascript; charset=utf-8',
    '.mjs': 'text/javascript; charset=utf-8',
    '.ttf': 'font/ttf',
};

createServer(async (request, response) => {
    const path = decodeURIComponent(new URL(request.url, 'http://local').pathname);
    if (path === '/') {
        response.writeHead(302, { Location: HOME }).end();
        return;
    }
    const file = join(root, normalize(path.endsWith('/') ? `${path}index.html` : path));
    if (!SERVED.some((folder) => file.startsWith(folder))) {
        response.writeHead(403).end('Forbidden');
        return;
    }
    try {
        const body = await readFile(file);
        response.writeHead(200, { 'Content-Type': TYPES[extname(file).toLowerCase()] ?? 'application/octet-stream', 'Cache-Control': 'no-store' });
        response.end(body);
    } catch {
        response.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' }).end('Not found');
    }
}).listen(port, '127.0.0.1', () => {
    console.log(`SillyTavern-iOS outside-the-app prototype on http://127.0.0.1:${port}/`);
});
