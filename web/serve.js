// EduCraft — servidor local de desarrollo
// Sirve la web (Creator Hub) en la raíz y el export de Godot bajo /game/.
// El iframe del juego recibe las cabeceras de aislamiento que pide Godot;
// la web no las lleva para poder cargar las CDN (Tailwind, fuentes) sin fricción.
const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = process.env.PORT ? Number(process.env.PORT) : 8080;
const ROOT = __dirname;                         // carpeta web/
const GAME_DIR = path.join(__dirname, '..', 'exports');

const MIME = {
	'.html': 'text/html; charset=utf-8',
	'.js': 'text/javascript; charset=utf-8',
	'.mjs': 'text/javascript; charset=utf-8',
	'.css': 'text/css; charset=utf-8',
	'.json': 'application/json; charset=utf-8',
	'.wasm': 'application/wasm',
	'.pck': 'application/octet-stream',
	'.png': 'image/png',
	'.jpg': 'image/jpeg',
	'.jpeg': 'image/jpeg',
	'.svg': 'image/svg+xml',
	'.webp': 'image/webp',
	'.ico': 'image/x-icon',
	'.ttf': 'font/ttf',
	'.woff': 'font/woff',
	'.woff2': 'font/woff2',
	'.ogg': 'audio/ogg',
	'.wav': 'audio/wav',
	'.mp3': 'audio/mpeg',
};

function send(res, code, body, headers) {
	res.writeHead(code, headers || {});
	res.end(body);
}

const server = http.createServer((req, res) => {
	let urlPath;
	try { urlPath = decodeURIComponent(req.url.split('?')[0]); }
	catch (e) { urlPath = req.url.split('?')[0]; }

	// El juego se sirve en /exports/ (misma estructura que GitHub Pages) y, por compatibilidad, en /game/
	const isGame = /^\/(game|exports)(\/|$)/.test(urlPath);
	let baseDir, rel;
	if (isGame) {
		baseDir = GAME_DIR;
		rel = urlPath.replace(/^\/(game|exports)\/?/, '') || 'index.html';
	} else {
		baseDir = ROOT;
		rel = urlPath === '/' ? 'index.html' : urlPath.replace(/^\//, '');
	}

	// Evita salir del directorio servido
	const filePath = path.join(baseDir, rel);
	if (!filePath.startsWith(baseDir)) return send(res, 403, 'Forbidden');

	fs.readFile(filePath, (err, content) => {
		if (err) {
			// Fallback SPA: rutas desconocidas de la web devuelven index.html
			if (!isGame && err.code === 'ENOENT' && !path.extname(filePath)) {
				return fs.readFile(path.join(ROOT, 'index.html'), (e2, html) =>
					e2 ? send(res, 404, 'Not found')
					   : send(res, 200, html, { 'Content-Type': MIME['.html'] }));
			}
			return send(res, err.code === 'ENOENT' ? 404 : 500, 'Error: ' + err.code);
		}
		const headers = { 'Content-Type': MIME[path.extname(filePath).toLowerCase()] || 'application/octet-stream' };
		if (isGame) {
			// Aislamiento de origen requerido por los exports web de Godot
			headers['Cross-Origin-Opener-Policy'] = 'same-origin';
			headers['Cross-Origin-Embedder-Policy'] = 'require-corp';
			headers['Cross-Origin-Resource-Policy'] = 'cross-origin';
		}
		send(res, 200, content, headers);
	});
});

server.listen(PORT, '127.0.0.1', () => {
	console.log('===============================================');
	console.log('  EduCraft — Creator Hub (desarrollo local)');
	console.log('===============================================');
	console.log(`  Web:   http://localhost:${PORT}/`);
	console.log(`  Juego: http://localhost:${PORT}/exports/`);
	console.log('  Ctrl+C para parar.');
});
