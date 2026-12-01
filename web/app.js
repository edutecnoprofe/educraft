// EduCraft · Creator Hub — lógica de la web (Fase 2)
// SPA sin framework. Produce/consume el config.json + ZIP compatible con Godot,
// con "passthrough" sin pérdidas de las secciones que la web aún no edita.
'use strict';

// ── Navegación ────────────────────────────────────────────────────────
const NAV = [
	{ id: 'home',      label: 'Inicio',    icon: 'home' },
	{ id: 'character', label: 'Personaje', icon: 'directions_run' },
	{ id: 'world',     label: 'Mundo',     icon: 'landscape' },
	{ id: 'audio',     label: 'Sonido',    icon: 'music_note' },
	{ id: 'events',    label: 'Eventos',   icon: 'developer_board' },
	{ id: 'play',      label: 'Jugar',     icon: 'sports_esports' },
];

// Estados de animación. `key` = clave EXACTA en config.json/PNG de Godot.
const STATES = [
	{ id: 'idle',   key: 'Idle',   label: 'Reposo',    desc: 'La pose en calma de tu héroe.',  icon: 'accessibility_new', color: 'primary'   },
	{ id: 'walk',   key: 'Walk',   label: 'Caminar',   desc: 'El ciclo de movimiento normal.', icon: 'directions_walk',   color: 'secondary' },
	{ id: 'jump',   key: 'Jump',   label: 'Saltar',    desc: 'Impulso hacia arriba y caída.',  icon: 'arrow_upward',      color: 'tertiary'  },
	{ id: 'crouch', key: 'Crouch', label: 'Agacharse', desc: 'Agacharse o esconderse.',        icon: 'south_east',        color: 'error'     },
];
const KEY_BY_ID = Object.fromEntries(STATES.map(s => [s.id, s.key]));

// Música (coincide con music_tab.gd)
const NOTE_FREQS = [1047, 988, 932, 880, 831, 784, 740, 698, 659, 622, 587, 554, 523, 494, 466, 440];
const NOTE_NAMES = ['C6', 'B5', 'A#5', 'A5', 'G#5', 'G5', 'F#5', 'F5', 'E5', 'D#5', 'D5', 'C#5', 'C5', 'B4', 'A#4', 'A4'];
const PERC_NAMES = ['Kick', 'Snare', 'Hi-hat'];
const MELODY_ROWS = 16, PERC_ROWS = 3, TOTAL_ROWS = MELODY_ROWS + PERC_ROWS;
// Efectos (coincide con sounds_tab.gd: jump/coin/damage)
const SFX = [
	{ key: 'jump',   label: 'Saltar', icon: 'arrow_upward', color: 'primary'  },
	{ key: 'coin',   label: 'Moneda', icon: 'paid',         color: 'tertiary' },
	{ key: 'damage', label: 'Daño',   icon: 'ecg_heart',    color: 'error'    },
];
function emptyGrid(rows, cols) { return Array.from({ length: rows }, () => Array(cols).fill(false)); }
function defaultMusic(cols = 16) { return { bpm: 120, cols, melody: emptyGrid(MELODY_ROWS, cols), percussion: emptyGrid(PERC_ROWS, cols) }; }

// ── Almacén ───────────────────────────────────────────────────────────
const SKEY = 'educraft.project.v2';
const store = Object.assign({
	meta: { name: 'Mi Juego' },
	character: {},   // { idle: {dataUrl,name,w,h,frames,fps,flip}, ... }
	parallax: { layers: [], colors: { top: '#8ec5ff', bot: '#e9f3ff' } },  // capas de fondo
	platform: { spawn: { x: 10, y: 10 }, grid_w: 50, grid_h: 30, textures: [], grid: {}, moving: [], movingImg: null },
	fruits: { items: [], map: {} },
	music: defaultMusic(16),
	sounds: {},      // { jump:{dataUrl,name,format}, coin:{...}, damage:{...} }
	rawConfig: {},   // config.json importado (para passthrough de secciones no editables)
}, loadStore());
// Normaliza por si viene de una versión previa del almacén
if (!store.parallax) store.parallax = { layers: [], colors: { top: '#8ec5ff', bot: '#e9f3ff' } };
if (!store.platform) store.platform = { spawn: { x: 10, y: 10 }, grid_w: 50, grid_h: 30, textures: [], grid: {}, moving: [], movingImg: null };
if (!store.platform.moving) store.platform.moving = [];
if (store.platform.movingImg === undefined) store.platform.movingImg = null;
if (!store.platform.movingScale) store.platform.movingScale = 1;
if (!store.fruits) store.fruits = { items: [], map: {} };
if (!store.music) store.music = defaultMusic(16);
if (!store.sounds) store.sounds = {};
// Ficheros binarios de un proyecto importado que la web aún no edita (parallax_*, platform_*…).
// Solo en memoria (no caben bien en localStorage).
const passFiles = new Map();

function loadStore() { try { return JSON.parse(localStorage.getItem(SKEY)) || {}; } catch (e) { return {}; } }
function saveStore() {
	try { localStorage.setItem(SKEY, JSON.stringify(store)); }
	catch (e) { /* cuota excedida: los binarios grandes no persisten, no pasa nada */ }
	renderProgress();
}

// ── Utilidades DOM ────────────────────────────────────────────────────
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
const el = (h) => { const t = document.createElement('template'); t.innerHTML = h.trim(); return t.content.firstElementChild; };

// ── Navegación ────────────────────────────────────────────────────────
let current = 'home';
function go(id) {
	if (!NAV.some(n => n.id === id)) id = 'home';
	if (id !== 'audio' && musicTimer) toggleMusicPlay();   // la música solo suena en la pestaña Sonido
	current = id;
	$$('.view').forEach(v => v.classList.toggle('active', v.id === 'view-' + id));
	renderNav();
	if (id === 'world') setWorldSub(worldSub);
	if (id === 'events' && window.Eventos) window.Eventos.render();
	window.scrollTo({ top: 0, behavior: 'smooth' });
	location.hash = id;
}
window.addEventListener('hashchange', () => {
	const h = location.hash.replace('#', '');
	if (h && h !== current) go(h);
});
function navBtn(n, variant) {
	const act = current === n.id;
	if (variant === 'top') return `<button data-nav="${n.id}" class="font-headline font-bold text-[15px] px-4 py-2 rounded-full transition active:scale-95 ${act ? 'text-primary dark:text-primary-container bg-surface-container-high/70 dark:bg-d-surface-container' : 'text-on-surface-variant dark:text-d-on-surface-variant hover:text-primary dark:hover:text-primary-container hover:bg-surface-container-high/40 dark:hover:bg-d-surface-container/60'}">${n.label}</button>`;
	if (variant === 'side') return `<button data-nav="${n.id}" class="w-full flex items-center gap-3 px-4 py-3 rounded-xl font-headline font-bold transition active:scale-95 ${act ? 'bg-primary/10 dark:bg-primary-container/15 text-primary dark:text-primary-container' : 'text-on-surface-variant dark:text-d-on-surface-variant hover:bg-surface-container dark:hover:bg-d-surface-container'}"><span class="material-symbols-rounded ${act ? 'fill' : ''}">${n.icon}</span><span>${n.label}</span></button>`;
	return `<button data-nav="${n.id}" class="flex-1 flex flex-col items-center gap-0.5 py-2 rounded-xl transition active:scale-95 ${act ? 'text-primary dark:text-primary-container' : 'text-on-surface-variant dark:text-d-on-surface-variant'}"><span class="material-symbols-rounded ${act ? 'fill' : ''} text-[24px]">${n.icon}</span><span class="text-[11px] font-bold">${n.label}</span></button>`;
}
function renderNav() {
	$('#side-nav').innerHTML = NAV.map(n => navBtn(n, 'side')).join('');
	$('#bottom-nav').innerHTML = `<div class="flex items-stretch justify-around max-w-md mx-auto px-2 py-1">${NAV.map(n => navBtn(n, 'bottom')).join('')}</div>`;
}
document.addEventListener('click', (e) => {
	const btn = e.target.closest('[data-nav]');
	if (btn) { e.preventDefault(); go(btn.dataset.nav); }
});

// ── Vista Inicio ──────────────────────────────────────────────────────
function renderHome() {
	const steps = [
		{ icon: 'directions_run', color: 'primary',   t: 'Personaje', d: 'Sube tus sprites o usa el de ejemplo.' },
		{ icon: 'landscape',      color: 'secondary', t: 'Mundo',     d: 'Elige fondo y estilo de plataformas.' },
		{ icon: 'sports_esports', color: 'tertiary',  t: 'Jugar',     d: 'Lanza el juego y pruébalo al instante.' },
	];
	$('#home-steps').innerHTML = steps.map((s, i) => `
		<button data-nav="${['character','world','play'][i]}" class="text-left bg-surface-container-lowest dark:bg-d-surface-container rounded-xl p-6 shadow-card hover:shadow-ambient hover:-translate-y-0.5 transition">
			<span class="grid place-items-center w-14 h-14 rounded-full bg-${s.color}/10 text-${s.color} mb-4"><span class="material-symbols-rounded fill text-[28px]">${s.icon}</span></span>
			<h3 class="font-headline text-xl font-bold mb-1">${s.t}</h3>
			<p class="text-on-surface-variant dark:text-d-on-surface-variant text-sm">${s.d}</p>
		</button>`).join('');
	const how = [
		'Sube una tira de sprites por cada estado (o usa el ejemplo).',
		'Elige el mundo: fondo con parallax y plataformas.',
		'Añade música y efectos de sonido.',
		'Pulsa Jugar: el motor Godot carga tu nivel.',
	];
	$('#home-howto').innerHTML = how.map((t, i) => `
		<li class="flex items-start gap-4"><span class="grid place-items-center w-8 h-8 shrink-0 rounded-full bg-primary text-on-primary font-headline font-bold text-sm">${i + 1}</span><span class="text-on-surface-variant dark:text-d-on-surface-variant pt-1">${t}</span></li>`).join('');
}

// ── Vista Personaje ───────────────────────────────────────────────────
function charCard(s) {
	const d = store.character[s.id];
	const has = !!(d && d.dataUrl);
	return `
	<div class="group relative flex flex-col bg-surface-container-low dark:bg-d-surface-container-low rounded-xl p-6 shadow-card">
		<div class="flex items-center justify-between mb-4">
			<span class="grid place-items-center w-12 h-12 rounded-full bg-${s.color}/15 text-${s.color}"><span class="material-symbols-rounded fill text-[24px]">${s.icon}</span></span>
			${has ? `<span class="material-symbols-rounded fill text-secondary" title="Listo">check_circle</span>` : ''}
		</div>
		<h3 class="font-headline text-lg font-bold">${s.label}</h3>
		<p class="text-sm text-on-surface-variant dark:text-d-on-surface-variant mt-1 mb-4">${s.desc}</p>

		<div class="rounded-lg overflow-hidden bg-surface-container dark:bg-d-surface-container mb-3 grid place-items-center h-28 ${has ? '' : 'border-2 border-dashed border-outline-variant/30'}">
			${has
				? `<canvas data-preview="${s.id}" class="max-h-full" style="image-rendering:pixelated"></canvas>`
				: `<span class="text-xs text-on-surface-variant dark:text-d-on-surface-variant">Sin imagen</span>`}
		</div>

		${has ? `
		<div class="text-xs text-on-surface-variant dark:text-d-on-surface-variant mb-3 space-y-2">
			<div class="flex items-center justify-between"><span>Imagen</span><span class="font-mono">${d.w}×${d.h}px</span></div>
			<div class="flex items-center justify-between gap-2">
				<span>Cuadros</span>
				<span class="flex items-center gap-1">
					<button data-frames="${s.id}:-1" class="w-6 h-6 grid place-items-center rounded-full bg-surface-container-high dark:bg-d-surface-container active:scale-90">−</button>
					<span class="font-mono w-6 text-center text-sm text-on-surface dark:text-d-on-surface">${d.frames}</span>
					<button data-frames="${s.id}:1" class="w-6 h-6 grid place-items-center rounded-full bg-surface-container-high dark:bg-d-surface-container active:scale-90">+</button>
				</span>
			</div>
			<div class="flex items-center gap-2"><span class="shrink-0">FPS ${d.fps}</span>
				<input data-fps="${s.id}" type="range" min="1" max="24" value="${d.fps}" class="flex-1 accent-primary h-1.5" />
			</div>
		</div>
		<div class="flex gap-2 mt-auto">
			<button data-upload="${s.id}" class="flex-1 py-2.5 rounded-full font-bold text-sm bg-surface-container-high dark:bg-d-surface-container text-primary dark:text-primary-container active:scale-95 transition flex items-center justify-center gap-1.5"><span class="material-symbols-rounded text-[18px]">cached</span>Cambiar</button>
			<button data-flip="${s.id}" title="Voltear" class="w-11 grid place-items-center rounded-full ${d.flip ? 'bg-primary text-on-primary' : 'bg-surface-container-high dark:bg-d-surface-container text-primary dark:text-primary-container'} active:scale-95 transition"><span class="material-symbols-rounded text-[18px]">flip</span></button>
		</div>`
		: `<button data-upload="${s.id}" class="w-full py-2.5 mt-auto rounded-full font-bold text-sm bg-gradient-to-br from-primary to-primary-container text-on-primary shadow-sm active:scale-95 transition flex items-center justify-center gap-2"><span class="material-symbols-rounded text-[18px]">upload</span>Subir sprite</button>`}
	</div>`;
}
function renderCharacter() {
	$('#char-grid').innerHTML = STATES.map(charCard).join('');
	startPreviews();
}

// Previsualización animada por cada estado con imagen
let previewRAF = null;
const previewImgs = {};   // id -> HTMLImageElement
function startPreviews() {
	cancelAnimationFrame(previewRAF);
	const canvases = $$('[data-preview]');
	if (!canvases.length) return;
	// precarga imágenes
	canvases.forEach(c => {
		const id = c.dataset.preview, d = store.character[id];
		if (!previewImgs[id] || previewImgs[id].src !== d.dataUrl) {
			const im = new Image(); im.src = d.dataUrl; previewImgs[id] = im;
		}
	});
	let last = performance.now();
	const frameIdx = {};
	const acc = {};
	function loop(now) {
		const dt = (now - last) / 1000; last = now;
		for (const c of $$('[data-preview]')) {
			const id = c.dataset.preview, d = store.character[id], img = previewImgs[id];
			if (!d || !img || !img.complete || img.naturalWidth === 0) continue;
			const fs = d.h || img.naturalHeight;          // frame cuadrado = alto
			const n = Math.max(1, d.frames);
			acc[id] = (acc[id] || 0) + dt;
			const spf = 1 / Math.max(1, d.fps);
			if (acc[id] >= spf) { acc[id] = 0; frameIdx[id] = ((frameIdx[id] || 0) + 1) % n; }
			const fi = frameIdx[id] || 0;
			c.width = fs; c.height = fs;                   // tamaño frame; el CSS lo escala al contenedor
			const ctx = c.getContext('2d');
			ctx.imageSmoothingEnabled = false;
			ctx.clearRect(0, 0, fs, fs);
			ctx.save();
			if (d.flip) { ctx.translate(fs, 0); ctx.scale(-1, 1); }
			ctx.drawImage(img, fi * fs, 0, fs, fs, 0, 0, fs, fs);
			ctx.restore();
		}
		previewRAF = requestAnimationFrame(loop);
	}
	previewRAF = requestAnimationFrame(loop);
}

// ── Vista Mundo (Fondo parallax) ──────────────────────────────────────
function renderParallaxPreview() {
	const P = store.parallax; const prev = $('#parallax-preview'); if (!prev) return;
	prev.style.background = `linear-gradient(${P.colors.top}, ${P.colors.bot})`;
	prev.innerHTML = P.layers.map((l, i) => l.dataUrl
		? `<img src="${l.dataUrl}" class="absolute inset-0 w-full h-full ${l.size_scale >= 1 ? 'object-cover' : 'object-contain'}" style="opacity:${0.65 + 0.35 * (i / Math.max(1, P.layers.length - 1))}; object-position:center ${50 + (l.y_offset || 0) / 4}%" />`
		: '').join('');
}
function renderWorld() {
	const P = store.parallax;
	$('#sky-top').value = P.colors.top; $('#sky-bot').value = P.colors.bot;
	renderParallaxPreview();
	const wrap = $('#parallax-layers'); const empty = $('#parallax-empty');
	empty.classList.toggle('hidden', P.layers.length > 0);
	wrap.innerHTML = P.layers.map((l, i) => `
		<div class="bg-surface-container-lowest dark:bg-d-surface-container rounded-xl p-4 shadow-card flex flex-col sm:flex-row gap-4">
			<div class="w-full sm:w-40 h-24 shrink-0 rounded-lg overflow-hidden bg-surface-container dark:bg-d-surface-container-low grid place-items-center">
				${l.dataUrl ? `<img src="${l.dataUrl}" class="w-full h-full object-cover" />` : `<span class="text-xs text-on-surface-variant">Sin imagen</span>`}
			</div>
			<div class="flex-1 grid grid-cols-1 sm:grid-cols-2 gap-x-6 gap-y-3">
				<div class="sm:col-span-2 flex items-center justify-between">
					<h4 class="font-headline font-bold">Capa ${i + 1} ${i === 0 ? '<span class="text-xs font-normal text-on-surface-variant">(más lejana)</span>' : ''}</h4>
					<div class="flex items-center gap-1">
						<button data-layer-img="${i}" class="text-xs font-bold text-primary dark:text-primary-container px-2 py-1 rounded-full hover:bg-surface-container-high dark:hover:bg-d-surface-container-low">Imagen</button>
						<button data-layer-del="${i}" class="grid place-items-center w-7 h-7 rounded-full text-error hover:bg-error/10"><span class="material-symbols-rounded text-[18px]">delete</span></button>
					</div>
				</div>
				<label class="text-xs text-on-surface-variant dark:text-d-on-surface-variant">Lejanía <b>${Math.round(l.distance * 100)}%</b>
					<input data-layer="${i}:distance" type="range" min="0" max="0.95" step="0.05" value="${l.distance}" class="w-full accent-secondary h-1.5" /></label>
				<label class="text-xs text-on-surface-variant dark:text-d-on-surface-variant">Desplazar Y <b>${l.y_offset}</b>
					<input data-layer="${i}:y_offset" type="range" min="-200" max="200" step="5" value="${l.y_offset}" class="w-full accent-secondary h-1.5" /></label>
				<label class="text-xs text-on-surface-variant dark:text-d-on-surface-variant">Escala <b>${l.size_scale.toFixed(2)}×</b>
					<input data-layer="${i}:size_scale" type="range" min="0.5" max="3" step="0.1" value="${l.size_scale}" class="w-full accent-secondary h-1.5" /></label>
				<div class="flex items-end gap-4 text-xs">
					<label class="flex items-center gap-1.5 cursor-pointer"><input data-layer-chk="${i}:repeat_h" type="checkbox" ${l.repeat_h ? 'checked' : ''} class="accent-secondary w-4 h-4" /> Repetir ↔</label>
					<label class="flex items-center gap-1.5 cursor-pointer"><input data-layer-chk="${i}:repeat_v" type="checkbox" ${l.repeat_v ? 'checked' : ''} class="accent-secondary w-4 h-4" /> Repetir ↕</label>
				</div>
			</div>
		</div>`).join('');
}

// ── Vista Sonido (Música + Efectos) ───────────────────────────────────
function renderAudio() { renderMusicGrid(); renderSfx(); }

function renderSfx() {
	$('#sfx-grid').innerHTML = SFX.map(s => {
		const d = store.sounds[s.key]; const has = !!(d && d.dataUrl);
		return `
		<div class="bg-surface-container-lowest dark:bg-d-surface-container rounded-xl p-5 shadow-card flex flex-col items-center text-center">
			<span class="grid place-items-center w-14 h-14 rounded-full bg-${s.color}/15 text-${s.color} mb-3"><span class="material-symbols-rounded fill text-[26px]">${s.icon}</span></span>
			<h4 class="font-headline font-bold">${s.label}</h4>
			<p class="text-xs text-on-surface-variant dark:text-d-on-surface-variant mt-1 mb-4 truncate max-w-full">${has ? d.name : 'Sin sonido'}</p>
			<div class="flex items-center gap-2 mt-auto">
				${has ? `<button data-sfx-play="${s.key}" class="grid place-items-center w-10 h-10 rounded-full bg-${s.color}/15 text-${s.color} active:scale-90 transition"><span class="material-symbols-rounded fill text-[20px]">play_arrow</span></button>` : ''}
				<button data-sfx-up="${s.key}" class="px-4 h-10 rounded-full font-bold text-sm flex items-center gap-1.5 active:scale-95 transition ${has ? 'bg-surface-container-high dark:bg-d-surface-container-low text-primary dark:text-primary-container' : 'bg-gradient-to-br from-primary to-primary-container text-on-primary'}"><span class="material-symbols-rounded text-[18px]">${has ? 'cached' : 'upload'}</span>${has ? 'Cambiar' : 'Subir'}</button>
				${has ? `<button data-sfx-del="${s.key}" class="grid place-items-center w-10 h-10 rounded-full text-error hover:bg-error/10 active:scale-90 transition"><span class="material-symbols-rounded text-[20px]">delete</span></button>` : ''}
			</div>
		</div>`;
	}).join('');
}

// Rejilla del secuenciador (DOM, 19 filas × N columnas)
let musicPlayCol = -1;
function renderMusicGrid() {
	const M = store.music;
	$('#bpm-slider').value = M.bpm; $('#bpm-val').textContent = M.bpm;
	$('#music-cols').textContent = M.cols;
	// celdas más anchas; marca cada 4 pasos para legibilidad
	const cell = (row, col, on, cls) => `<button data-cell="${row}:${col}" class="w-9 h-7 m-[2px] rounded-md ${on ? cls.on : cls.off} ${col % 4 === 0 ? 'ml-[6px]' : ''} ${musicPlayCol === col ? 'ring-2 ring-tertiary' : ''} transition-colors"></button>`;
	let html = '';
	for (let r = 0; r < MELODY_ROWS; r++) {
		const on = { on: 'bg-tertiary', off: r % 2 ? 'bg-surface-container dark:bg-d-surface-container-low' : 'bg-surface-container-high dark:bg-d-surface-container' };
		html += `<div class="flex items-center"><span class="w-12 text-[11px] font-mono text-right pr-2 text-on-surface-variant dark:text-d-on-surface-variant shrink-0">${NOTE_NAMES[r]}</span>`;
		for (let c = 0; c < M.cols; c++) html += cell(r, c, M.melody[r][c], on);
		html += `</div>`;
	}
	html += `<div class="h-3"></div>`;
	for (let p = 0; p < PERC_ROWS; p++) {
		const on = { on: 'bg-primary', off: 'bg-surface-container-high dark:bg-d-surface-container' };
		html += `<div class="flex items-center"><span class="w-12 text-[11px] font-bold text-right pr-2 text-on-surface-variant dark:text-d-on-surface-variant shrink-0">${PERC_NAMES[p]}</span>`;
		for (let c = 0; c < M.cols; c++) html += cell(MELODY_ROWS + p, c, M.percussion[p][c], on);
		html += `</div>`;
	}
	$('#music-grid').innerHTML = html;
}

// ── Editor de nivel (rejilla) para Plataformas y Objetos ──────────────
const DISP = 18;   // px por celda en pantalla (las coords guardadas son de rejilla, no px)
const editors = {
	platform: { tool: null, imgs: {} },   // tool: id de bloque | 'erase' | 'spawn'
	objetos:  { tool: null, imgs: {} },    // tool: id de objeto | 'erase'
};
function levelData(kind) { return kind === 'platform'
	? { map: store.platform.grid, items: store.platform.textures, w: store.platform.grid_w, h: store.platform.grid_h }
	: { map: store.fruits.map, items: store.fruits.items, w: store.platform.grid_w, h: store.platform.grid_h }; }
function itemImg(kind, id) {
	const e = editors[kind]; if (e.imgs[id]) return e.imgs[id];
	const it = levelData(kind).items.find(x => x.id === id); if (!it || !it.dataUrl) return null;
	const im = new Image(); im.onload = () => { drawLevel(kind); if (kind === 'platform') drawLevel('objetos'); }; im.src = it.dataUrl; e.imgs[id] = im; return im;
}
// Autotile nine-patch (idéntico a _get_autotile de Godot). Devuelve [col,row] en 0..2.
const NP = { TL: [0, 0], T: [1, 0], TR: [2, 0], L: [0, 1], C: [1, 1], R: [2, 1], BL: [0, 2], B: [1, 2], BR: [2, 2] };
function autotile(map, gx, gy) {
	const has = (x, y) => (x + ',' + y) in map;
	const l = has(gx - 1, gy), r = has(gx + 1, gy), t = has(gx, gy - 1), b = has(gx, gy + 1);
	if (t && b && l && r) return NP.C;
	if (!t && b && l && r) return NP.T;
	if (t && !b && l && r) return NP.B;
	if (t && b && !l && r) return NP.L;
	if (t && b && l && !r) return NP.R;
	if (!t && b && !l && r) return NP.TL;
	if (!t && b && l && !r) return NP.TR;
	if (t && !b && !l && r) return NP.BL;
	if (t && !b && l && !r) return NP.BR;
	if (!l && !r) {
		let side = 0, cy = gy;
		while (has(gx, cy)) { if (has(gx - 1, cy)) { side = 1; break; } if (has(gx + 1, cy)) { side = -1; break; } cy--; }
		if (side === 0) { cy = gy; while (has(gx, cy)) { if (has(gx - 1, cy)) { side = 1; break; } if (has(gx + 1, cy)) { side = -1; break; } cy++; } }
		if (t && b) return side === 1 ? NP.R : side === -1 ? NP.L : NP.C;
		if (t && !b) return side === 1 ? NP.BR : side === -1 ? NP.BL : NP.B;
		if (!t && b) return side === 1 ? NP.TR : side === -1 ? NP.TL : NP.T;
		return NP.T;
	}
	if (!t && !b) { if (!l && r) return NP.TL; if (l && !r) return NP.TR; if (l && r) return NP.T; }
	return NP.T;
}
let _movingImgEl = null, _movingImgSrc = null;
function movingImgEl() {
	const mi = store.platform.movingImg;
	if (!mi || !mi.dataUrl) { _movingImgEl = null; _movingImgSrc = null; return null; }
	if (_movingImgSrc !== mi.dataUrl) { _movingImgEl = new Image(); _movingImgEl.onload = () => { drawLevel('platform'); drawLevel('objetos'); }; _movingImgEl.src = mi.dataUrl; _movingImgSrc = mi.dataUrl; }
	return _movingImgEl;
}
function drawLevel(kind) {
	const canvas = $('#' + kind + '-canvas'); if (!canvas) return;
	const { map, w, h } = levelData(kind);
	canvas.width = w * DISP; canvas.height = h * DISP;
	const ctx = canvas.getContext('2d'); ctx.imageSmoothingEnabled = false;
	const dark = document.documentElement.classList.contains('dark');
	for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
		ctx.fillStyle = (x + y) % 2 ? (dark ? '#0f1a38' : '#eef2ff') : (dark ? '#122047' : '#e4ebff');
		ctx.fillRect(x * DISP, y * DISP, DISP, DISP);
	}
	// En Objetos: el mapa de plataformas de fondo, translúcido y solo de referencia
	if (kind === 'objetos') {
		ctx.save(); ctx.globalAlpha = 0.35;
		drawPlatformLayer(ctx, false);
		ctx.restore();
	}
	// celdas pintadas
	for (const k in map) {
		if (kind === 'platform') break;      // las plataformas las dibuja drawPlatformLayer
		const [x, y] = k.split(',').map(Number); const im = itemImg(kind, map[k]);
		if (im && im.complete && im.naturalWidth) {   // objeto: solo el primer frame (cuadrado = alto)
			const fs = im.naturalHeight;
			ctx.drawImage(im, 0, 0, fs, fs, x * DISP, y * DISP, DISP, DISP);
		} else { ctx.fillStyle = '#725800'; ctx.fillRect(x * DISP + 2, y * DISP + 2, DISP - 4, DISP - 4); }
	}
	if (kind === 'platform') drawPlatformLayer(ctx, true);
	ctx.strokeStyle = dark ? 'rgba(255,255,255,0.06)' : 'rgba(28,46,81,0.08)'; ctx.lineWidth = 1;
	for (let x = 0; x <= w; x++) { ctx.beginPath(); ctx.moveTo(x * DISP + .5, 0); ctx.lineTo(x * DISP + .5, h * DISP); ctx.stroke(); }
	for (let y = 0; y <= h; y++) { ctx.beginPath(); ctx.moveTo(0, y * DISP + .5); ctx.lineTo(w * DISP, y * DISP + .5); ctx.stroke(); }
}
// Bloques nine-patch, plataformas móviles e inicio. `editable` = marcas de edición (B, punto A pendiente)
function drawPlatformLayer(ctx, editable) {
	const map = store.platform.grid;
	for (const k in map) {
		const [x, y] = k.split(',').map(Number); const im = itemImg('platform', map[k]);
		if (im && im.complete && im.naturalWidth) {   // nine-patch 3×3 según vecinos
			const pw = im.naturalWidth / 3, ph = im.naturalHeight / 3, p = autotile(map, x, y);
			ctx.drawImage(im, p[0] * pw, p[1] * ph, pw, ph, x * DISP, y * DISP, DISP, DISP);
		} else { ctx.fillStyle = '#00693f'; ctx.fillRect(x * DISP + 2, y * DISP + 2, DISP - 4, DISP - 4); }
	}
	{
		// plataformas móviles A→B
		const mim = movingImgEl();
		store.platform.moving.forEach(m => {
			const ax = m.ax * DISP, ay = m.ay * DISP;
			const mh = DISP * (store.platform.movingScale || 1);   // alto según la escala elegida
			const t0 = store.platform.textures[0], tim = t0 ? itemImg('platform', t0.id) : null;
			if (mim && mim.complete && mim.naturalWidth) { const sc = mh / mim.naturalHeight; ctx.drawImage(mim, ax, ay, mim.naturalWidth * sc, mh); }
			else if (tim && tim.complete && tim.naturalWidth) {   // sin textura propia: fila de arriba del bloque (igual que en el juego)
				const ts = Math.floor(tim.naturalWidth / 3); ctx.drawImage(tim, 0, 0, ts * 3, ts, ax, ay, mh * 3, mh);
			}
			else { ctx.fillStyle = 'rgba(51,153,255,0.9)'; ctx.fillRect(ax, ay, DISP * 3 * (store.platform.movingScale || 1), mh); }
			const acx = (m.ax + .5) * DISP, acy = (m.ay + .5) * DISP, bcx = (m.bx + .5) * DISP, bcy = (m.by + .5) * DISP;
			ctx.strokeStyle = 'rgba(51,204,255,0.95)'; ctx.lineWidth = 2; ctx.beginPath(); ctx.moveTo(acx, acy); ctx.lineTo(bcx, bcy); ctx.stroke();
			ctx.fillStyle = 'rgba(51,204,255,0.95)'; ctx.beginPath(); ctx.arc(bcx, bcy, DISP * 0.35, 0, 7); ctx.fill();
			ctx.fillStyle = '#fff'; ctx.font = `bold ${DISP - 6}px sans-serif`; ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.fillText('B', bcx, bcy + 1);
		});
		// marcador del punto A pendiente (herramienta móvil)
		if (editable && editors.platform.pendingA) { const a = editors.platform.pendingA; ctx.strokeStyle = '#fb5151'; ctx.lineWidth = 2; ctx.strokeRect(a.x * DISP + 1, a.y * DISP + 1, DISP - 2, DISP - 2); }
		// punto de inicio del jugador
		const s = store.platform.spawn;
		ctx.fillStyle = '#005da4'; ctx.fillRect(s.x * DISP, s.y * DISP, DISP, DISP);
		ctx.fillStyle = '#fff'; ctx.font = `${DISP - 4}px sans-serif`; ctx.textAlign = 'center'; ctx.textBaseline = 'middle'; ctx.fillText('▶', s.x * DISP + DISP / 2, s.y * DISP + DISP / 2 + 1);
	}
}
function paintAt(kind, clientX, clientY) {
	const canvas = $('#' + kind + '-canvas'); const r = canvas.getBoundingClientRect();
	const { map, w, h } = levelData(kind);
	const x = Math.floor((clientX - r.left) / (r.width / w));
	const y = Math.floor((clientY - r.top) / (r.height / h));
	if (x < 0 || y < 0 || x >= w || y >= h) return;
	const key = x + ',' + y, tool = editors[kind].tool;
	if (tool === 'erase') delete map[key];
	else if (tool === 'spawn') store.platform.spawn = { x, y };
	else if (tool === 'moving') {
		const e = editors.platform;
		if (!e.pendingA) { e.pendingA = { x, y }; drawLevel(kind); return; }
		store.platform.moving.push({ ax: e.pendingA.x, ay: e.pendingA.y, bx: x, by: y });
		e.pendingA = null; drawLevel(kind); saveStore(); renderMovingList(); return;
	}
	else if (tool != null) map[key] = tool;
	else return;
	drawLevel(kind);
}
function bindCanvas(kind) {
	const canvas = $('#' + kind + '-canvas'); if (!canvas || canvas._bound) return; canvas._bound = true;
	let painting = false;
	canvas.addEventListener('pointerdown', (e) => { painting = true; canvas.setPointerCapture(e.pointerId); paintAt(kind, e.clientX, e.clientY); });
	canvas.addEventListener('pointermove', (e) => { if (painting && editors[kind].tool !== 'moving') paintAt(kind, e.clientX, e.clientY); });
	const end = () => { if (painting) { painting = false; saveStore(); } };
	canvas.addEventListener('pointerup', end); canvas.addEventListener('pointercancel', end); canvas.addEventListener('pointerleave', end);
}
function renderPalette(kind) {
	const { items } = levelData(kind); const e = editors[kind];
	const pal = $('#' + (kind === 'platform' ? 'plat' : 'obj') + '-palette');
	pal.innerHTML = items.map(it => {
		// objetos: mostrar solo el 1er frame (tira horizontal); plataformas: imagen completa (3×3)
		const thumb = kind === 'objetos'
			? `<div class="w-full h-full" style="image-rendering:pixelated;background-image:url('${it.dataUrl}');background-repeat:no-repeat;background-position:left center;background-size:${(it.frames || 1) * 100}% 100%"></div>`
			: (it.dataUrl ? `<img src="${it.dataUrl}" class="w-full h-full object-contain" style="image-rendering:pixelated" />` : '');
		return `<button data-pick="${kind}:${it.id}" class="aspect-square rounded-lg overflow-hidden grid place-items-center bg-surface-container dark:bg-d-surface-container-low ${e.tool === it.id ? 'ring-4 ring-primary' : 'ring-1 ring-outline-variant/20'}">${thumb}</button>`;
	}).join('') || `<p class="col-span-full text-xs text-on-surface-variant dark:text-d-on-surface-variant">Sin ${kind === 'platform' ? 'bloques' : 'objetos'}. Sube uno.</p>`;
	// botones de herramienta activa
	$$(`[data-tool^="${kind}:"]`).forEach(b => b.classList.toggle('bg-primary', e.tool === b.dataset.tool.split(':')[1]));
	$$(`[data-tool^="${kind}:"]`).forEach(b => b.classList.toggle('text-on-primary', e.tool === b.dataset.tool.split(':')[1]));
	if (kind === 'objetos') renderObjProps();
	if (kind === 'platform') renderMovingList();
}
function renderMovingList() {
	const sc = $('#platmov-scale'); if (sc) { sc.value = store.platform.movingScale || 1; $('#platmov-scale-val').textContent = 'x' + (store.platform.movingScale || 1); }
	const thumb = $('#platmov-thumb'); const mi = store.platform.movingImg;
	if (thumb) thumb.innerHTML = mi && mi.dataUrl ? `<img src="${mi.dataUrl}" class="w-full h-full object-cover" style="image-rendering:pixelated" />` : `<span class="material-symbols-rounded text-on-surface-variant dark:text-d-on-surface-variant text-[18px]">image</span>`;
	const box = $('#platmov-list'); if (!box) return;
	box.innerHTML = store.platform.moving.map((m, i) => `
		<div class="flex items-center justify-between text-xs bg-surface-container-lowest dark:bg-d-surface-container rounded-lg px-3 py-1.5">
			<span class="font-mono text-on-surface-variant dark:text-d-on-surface-variant">#${i + 1} (${m.ax},${m.ay})→(${m.bx},${m.by})</span>
			<button data-mov-del="${i}" class="text-error active:scale-90"><span class="material-symbols-rounded text-[16px]">delete</span></button>
		</div>`).join('') || `<p class="text-xs text-on-surface-variant dark:text-d-on-surface-variant">Sin móviles. Pulsa "Añadir móvil" y haz clic en A y luego en B.</p>`;
}
function renderObjProps() {
	const box = $('#obj-props'); if (!box) return;
	const it = store.fruits.items.find(x => x.id === editors.objetos.tool);
	if (!it) { box.innerHTML = `<p class="text-on-surface-variant dark:text-d-on-surface-variant text-xs">Selecciona un objeto para ver sus propiedades.</p>`; return; }
	box.innerHTML = `
		<h4 class="font-headline font-bold mb-3">Propiedades</h4>
		<label class="flex items-center justify-between mb-2">Puntos
			<input data-prop="points" type="number" value="${it.points}" class="w-20 rounded-lg bg-surface-container dark:bg-d-surface-container-low border-0 text-right py-1 px-2" /></label>
		<label class="flex items-center justify-between mb-2">FPS
			<input data-prop="fps" type="number" value="${it.fps}" class="w-20 rounded-lg bg-surface-container dark:bg-d-surface-container-low border-0 text-right py-1 px-2" /></label>
		<label class="flex items-center justify-between mb-2 cursor-pointer">Es peligro (daño)
			<input data-prop="is_hazard" type="checkbox" ${it.is_hazard ? 'checked' : ''} class="accent-error w-5 h-5" /></label>
		<label class="flex items-center justify-between mb-2 ${it.is_hazard ? '' : 'opacity-40'}">Daño
			<input data-prop="damage" type="number" value="${it.damage}" class="w-20 rounded-lg bg-surface-container dark:bg-d-surface-container-low border-0 text-right py-1 px-2" /></label>
		<label class="flex items-center justify-between mb-2 cursor-pointer">Cura
			<input data-prop="is_healer" type="checkbox" ${it.is_healer ? 'checked' : ''} class="accent-secondary w-5 h-5" /></label>
		<label class="flex items-center justify-between ${it.is_healer ? '' : 'opacity-40'}">Vida que cura
			<input data-prop="heal_amount" type="number" value="${it.heal_amount}" class="w-20 rounded-lg bg-surface-container dark:bg-d-surface-container-low border-0 text-right py-1 px-2" /></label>`;
}
function nextId(items) { return items.reduce((m, x) => Math.max(m, x.id), 0) + 1; }
function renderWorldSub(kind) { renderPalette(kind); bindCanvas(kind); drawLevel(kind); }

// ── Sub-pestañas de Mundo ─────────────────────────────────────────────
let worldSub = 'fondo';
function setWorldSub(sub) {
	worldSub = sub;
	$$('#world-subtabs [data-subtab]').forEach(b => {
		const on = b.dataset.subtab === sub;
		b.classList.toggle('bg-surface-container-lowest', on); b.classList.toggle('dark:bg-d-surface-container', on);
		b.classList.toggle('text-primary', on); b.classList.toggle('dark:text-primary-container', on); b.classList.toggle('shadow-sm', on);
		b.classList.toggle('text-on-surface-variant', !on); b.classList.toggle('dark:text-d-on-surface-variant', !on);
	});
	$('#sub-fondo').classList.toggle('hidden', sub !== 'fondo');
	$('#sub-platform').classList.toggle('hidden', sub !== 'platform');
	$('#sub-objetos').classList.toggle('hidden', sub !== 'objetos');
	if (sub === 'fondo') renderWorld();
	else renderWorldSub(sub);
}

// ── Progreso ──────────────────────────────────────────────────────────
function musicHasNotes() { const M = store.music; return M.melody.some(r => r.some(Boolean)) || M.percussion.some(r => r.some(Boolean)); }
function renderProgress() {
	const steps = [
		Object.keys(store.character).length > 0,
		store.parallax.layers.length > 0,
		musicHasNotes() || Object.keys(store.sounds).length > 0,
	];
	const done = steps.filter(Boolean).length;
	const pct = Math.max(8, Math.round((done / steps.length) * 100));
	const bar = $('#progress-bar'); if (bar) bar.style.width = pct + '%';
	const lbl = $('#progress-label');
	if (lbl) lbl.textContent = done === 0 ? 'Empieza subiendo tu personaje' : done === steps.length ? '¡Todo listo para jugar! 🎉' : `${done} de ${steps.length} pasos completados`;
}

// ── Carga de imágenes (medir tamaño + frames) ─────────────────────────
function loadImageMeta(dataUrl) {
	return new Promise((res) => {
		const im = new Image();
		im.onload = () => {
			const w = im.naturalWidth, h = im.naturalHeight;
			const frames = h > 0 ? Math.max(1, Math.round(w / h)) : 1;
			res({ w, h, frames, size: h });
		};
		im.src = dataUrl;
	});
}

// ── Interacciones de edición ──────────────────────────────────────────
let pendingState = null;
const fileInput = $('#file-input');
document.addEventListener('click', (e) => {
	const u = e.target.closest('[data-upload]');
	if (u) { pendingState = u.dataset.upload; fileInput.value = ''; fileInput.click(); return; }

	const fr = e.target.closest('[data-frames]');
	if (fr) {
		const [id, delta] = fr.dataset.frames.split(':'); const d = store.character[id];
		if (d) { d.frames = Math.max(1, d.frames + Number(delta)); saveStore(); renderCharacter(); }
		return;
	}
	const fl = e.target.closest('[data-flip]');
	if (fl) { const d = store.character[fl.dataset.flip]; if (d) { d.flip = !d.flip; saveStore(); renderCharacter(); } return; }

	// ── Parallax ──
	const li = e.target.closest('[data-layer-img]');
	if (li) { pendingLayer = Number(li.dataset.layerImg); imgInput.value = ''; imgInput.click(); return; }
	const ld = e.target.closest('[data-layer-del]');
	if (ld) { store.parallax.layers.splice(Number(ld.dataset.layerDel), 1); saveStore(); renderWorld(); return; }

	// ── Música ──
	const mc = e.target.closest('[data-cell]');
	if (mc) {
		const [r, c] = mc.dataset.cell.split(':').map(Number);
		if (r < MELODY_ROWS) store.music.melody[r][c] = !store.music.melody[r][c];
		else store.music.percussion[r - MELODY_ROWS][c] = !store.music.percussion[r - MELODY_ROWS][c];
		saveStore(); renderMusicGrid(); return;
	}
	if (e.target.closest('#music-clear')) { store.music.melody = emptyGrid(MELODY_ROWS, store.music.cols); store.music.percussion = emptyGrid(PERC_ROWS, store.music.cols); saveStore(); renderMusicGrid(); return; }
	if (e.target.closest('#music-cols')) { setMusicCols(store.music.cols === 16 ? 32 : 16); return; }
	if (e.target.closest('#music-play')) { toggleMusicPlay(); return; }

	// ── Efectos ──
	const su = e.target.closest('[data-sfx-up]');
	if (su) { pendingSfx = su.dataset.sfxUp; audioInput.value = ''; audioInput.click(); return; }
	const sd = e.target.closest('[data-sfx-del]');
	if (sd) { delete store.sounds[sd.dataset.sfxDel]; saveStore(); renderSfx(); return; }
	const sp = e.target.closest('[data-sfx-play]');
	if (sp) { playSfx(sp.dataset.sfxPlay); return; }

	// ── Añadir capa ──
	if (e.target.closest('#btn-add-layer')) {
		store.parallax.layers.push({ dataUrl: '', name: '', distance: 0.5, y_offset: 0, repeat_h: true, repeat_v: false, size_scale: 1.0 });
		pendingLayer = store.parallax.layers.length - 1; saveStore(); renderWorld();
		imgInput.value = ''; imgInput.click(); return;
	}
});
document.addEventListener('input', (e) => {
	const t = e.target;
	const f = t.closest?.('[data-fps]');
	if (f) { const d = store.character[f.dataset.fps]; if (d) { d.fps = Number(f.value); saveStore(); const lbl = f.previousElementSibling; if (lbl) lbl.textContent = 'FPS ' + d.fps; } return; }

	// Sliders de capa parallax (sin re-render completo, para no cortar el arrastre)
	const lr = t.closest?.('[data-layer]');
	if (lr) {
		const [i, prop] = lr.dataset.layer.split(':'); const l = store.parallax.layers[Number(i)];
		if (l) {
			l[prop] = Number(lr.value); saveStore();
			const b = lr.parentElement.querySelector('b');
			if (b) b.textContent = prop === 'distance' ? Math.round(l.distance * 100) + '%' : prop === 'size_scale' ? l.size_scale.toFixed(2) + '×' : l.y_offset;
			renderParallaxPreview();
		}
		return;
	}
	if (t.id === 'sky-top' || t.id === 'sky-bot') {
		store.parallax.colors[t.id === 'sky-top' ? 'top' : 'bot'] = t.value; saveStore(); renderParallaxPreview(); return;
	}
	if (t.id === 'platmov-scale') { store.platform.movingScale = Number(t.value); $('#platmov-scale-val').textContent = 'x' + t.value; saveStore(); drawLevel('platform'); return; }
	if (t.id === 'bpm-slider') { store.music.bpm = Number(t.value); $('#bpm-val').textContent = t.value; saveStore(); return; }
});
document.addEventListener('change', (e) => {
	const c = e.target.closest?.('[data-layer-chk]');
	if (c) { const [i, prop] = c.dataset.layerChk.split(':'); const l = store.parallax.layers[Number(i)]; if (l) { l[prop] = c.checked; saveStore(); } }
});
fileInput.addEventListener('change', async () => {
	const file = fileInput.files[0];
	if (!file || !pendingState) return;
	const dataUrl = await fileToDataUrl(file);
	const meta = await loadImageMeta(dataUrl);
	store.character[pendingState] = { dataUrl, name: file.name, flip: false, fps: 8, ...meta };
	saveStore(); renderCharacter();
	toast(`"${STATES.find(s => s.id === pendingState).label}" actualizado`);
	pendingState = null;
});
function fileToDataUrl(file) { return new Promise(r => { const fr = new FileReader(); fr.onload = () => r(fr.result); fr.readAsDataURL(file); }); }
function dataUrlToBytes(dataUrl) { const b = atob(dataUrl.split(',')[1]); const u = new Uint8Array(b.length); for (let i = 0; i < b.length; i++) u[i] = b.charCodeAt(i); return u; }
function extOf(name) { const m = /\.([a-z0-9]+)$/i.exec(name || ''); return m ? m[1].toLowerCase() : 'wav'; }

// Imagen de capa parallax o de tile (bloque/objeto)
let pendingLayer = null, pendingTile = null;
const imgInput = $('#img-input');
imgInput.addEventListener('change', async () => {
	const file = imgInput.files[0]; if (!file) return;
	const dataUrl = await fileToDataUrl(file);
	if (pendingTile) {
		if (pendingTile === 'moving') {
			store.platform.movingImg = { dataUrl, name: file.name }; _movingImgSrc = null;
			saveStore(); renderMovingList(); drawLevel('platform'); toast('Textura de móvil actualizada'); pendingTile = null; return;
		}
		if (pendingTile === 'platform') {
			const id = nextId(store.platform.textures);
			store.platform.textures.push({ id, dataUrl, name: file.name });
			editors.platform.tool = id; editors.platform.imgs = {};
		} else {
			const id = nextId(store.fruits.items);
			const fm = await loadImageMeta(dataUrl);
			store.fruits.items.push({ id, dataUrl, name: file.name, frames: fm.frames, w: fm.w, h: fm.h, points: 100, is_hazard: false, damage: 1, is_healer: false, heal_amount: 1, fps: 8 });
			editors.objetos.tool = id; editors.objetos.imgs = {};
		}
		saveStore(); renderWorldSub(pendingTile); toast('Añadido a la paleta'); pendingTile = null; return;
	}
	if (pendingLayer != null) {
		const l = store.parallax.layers[pendingLayer];
		if (l) { l.dataUrl = dataUrl; l.name = file.name; saveStore(); renderWorld(); toast('Capa actualizada'); }
		pendingLayer = null;
	}
});

// Interacciones del editor de mundo (sub-tabs, paleta, herramientas, subir tile, props)
document.addEventListener('click', (e) => {
	const st = e.target.closest('[data-subtab]'); if (st) { setWorldSub(st.dataset.subtab); return; }
	const pk = e.target.closest('[data-pick]');
	if (pk) { const [kind, id] = pk.dataset.pick.split(':'); editors[kind].tool = Number(id); renderPalette(kind); return; }
	const tl = e.target.closest('[data-tool]');
	if (tl) { const [kind, t] = tl.dataset.tool.split(':'); editors[kind].tool = (editors[kind].tool === t ? null : t); renderPalette(kind); return; }
	if (e.target.closest('#plat-add')) { pendingTile = 'platform'; imgInput.value = ''; imgInput.click(); return; }
	if (e.target.closest('#obj-add')) { pendingTile = 'objetos'; imgInput.value = ''; imgInput.click(); return; }
	if (e.target.closest('#platmov-add')) { pendingTile = 'moving'; imgInput.value = ''; imgInput.click(); return; }
	const md = e.target.closest('[data-mov-del]');
	if (md) { store.platform.moving.splice(Number(md.dataset.movDel), 1); saveStore(); renderMovingList(); drawLevel('platform'); return; }
});
document.addEventListener('input', (e) => {
	const p = e.target.closest?.('[data-prop]'); if (!p) return;
	const it = store.fruits.items.find(x => x.id === editors.objetos.tool); if (!it) return;
	const prop = p.dataset.prop;
	it[prop] = p.type === 'checkbox' ? p.checked : Number(p.value);
	saveStore();
	if (prop === 'is_hazard' || prop === 'is_healer') renderObjProps();
});
// Sonido (efecto)
let pendingSfx = null;
const audioInput = $('#audio-input');
audioInput.addEventListener('change', async () => {
	const file = audioInput.files[0];
	if (!file || !pendingSfx) return;
	store.sounds[pendingSfx] = { dataUrl: await fileToDataUrl(file), name: file.name, format: extOf(file.name) };
	saveStore(); renderSfx(); toast('Sonido añadido');
	pendingSfx = null;
});

// Personaje de ejemplo
$('#btn-demo-char').addEventListener('click', async () => {
	const demo = makeDemoSprite();
	const meta = await loadImageMeta(demo);
	STATES.forEach(s => { store.character[s.id] = { dataUrl: demo, name: 'ejemplo.png', flip: false, fps: 8, ...meta }; });
	saveStore(); renderCharacter(); toast('Personaje de ejemplo cargado');
});
function makeDemoSprite() {
	const c = document.createElement('canvas'); c.width = 256; c.height = 64; const x = c.getContext('2d');
	for (let i = 0; i < 4; i++) {
		const ox = i * 64, bob = [0, 2, 0, -2][i];
		x.fillStyle = '#005da4'; x.fillRect(ox + 20, 10 + bob, 24, 22);
		x.fillStyle = '#4fa4ff'; x.fillRect(ox + 16, 32 + bob, 32, 20);
		x.fillStyle = '#fbd368'; x.fillRect(ox + 27, 17 + bob, 4, 4); x.fillRect(ox + 35, 17 + bob, 4, 4);
	}
	return c.toDataURL('image/png');
}
function makeDemoBg(a, b) {
	const c = document.createElement('canvas'); c.width = 160; c.height = 90; const x = c.getContext('2d');
	const g = x.createLinearGradient(0, 0, 0, 90); g.addColorStop(0, a); g.addColorStop(1, b); x.fillStyle = g; x.fillRect(0, 0, 160, 90);
	return c.toDataURL('image/png');
}
function makeNineTile() {   // tile 3×3 (48×48): césped arriba, tierra debajo
	const c = document.createElement('canvas'); c.width = 48; c.height = 48; const x = c.getContext('2d');
	x.fillStyle = '#7a5433'; x.fillRect(0, 0, 48, 48);
	x.fillStyle = '#5e3d1c'; x.fillRect(0, 16, 48, 32);
	x.fillStyle = '#4caf50'; x.fillRect(0, 0, 48, 14);
	x.fillStyle = '#3d8c40'; x.fillRect(0, 14, 48, 3);
	x.fillStyle = 'rgba(0,0,0,0.12)'; x.fillRect(0, 0, 3, 48); x.fillRect(45, 0, 3, 48);
	return c.toDataURL('image/png');
}
function makeCoinStrip(n) {   // tira horizontal de n frames 16×16
	const c = document.createElement('canvas'); c.width = 16 * n; c.height = 16; const x = c.getContext('2d');
	for (let i = 0; i < n; i++) {
		const ox = i * 16, w = 10 - Math.abs(i - n / 2) * 1.2;   // "gira" estrechándose
		x.fillStyle = '#ffb300'; x.beginPath(); x.ellipse(ox + 8, 8, Math.max(2, w / 2), 6, 0, 0, 7); x.fill();
		x.fillStyle = '#ffe082'; x.beginPath(); x.ellipse(ox + 8, 8, Math.max(1, w / 4), 3, 0, 0, 7); x.fill();
	}
	return c.toDataURL('image/png');
}

// ── Nombre del juego ──────────────────────────────────────────────────
const nameInput = $('#game-name');
nameInput.value = store.meta.name || 'Mi Juego';
nameInput.addEventListener('input', () => { store.meta.name = nameInput.value.trim() || 'Mi Juego'; saveStore(); });

// ── EXPORTAR (ZIP compatible Godot) ───────────────────────────────────
function sanitize(name) { return (name || 'Mi Juego').replace(/[^\p{L}\p{N}_-]+/gu, '_').replace(/^_+|_+$/g, '') || 'Juego'; }
function stamp() {
	const d = new Date(), p = n => String(n).padStart(2, '0');
	return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}_${p(d.getHours())}-${p(d.getMinutes())}`;
}
// Genera el PNG final de un estado (aplica flip por cuadro, como Godot)
async function statePng(d) {
	const img = await loadImg(d.dataUrl);
	const fs = d.h, n = Math.max(1, d.frames), w = img.naturalWidth, h = img.naturalHeight;
	if (!d.flip) return await canvasToBytes(drawTo(img, w, h));
	const c = document.createElement('canvas'); c.width = w; c.height = h;
	const ctx = c.getContext('2d'); ctx.imageSmoothingEnabled = false;
	for (let i = 0; i < n; i++) {
		ctx.save(); ctx.translate((i + 1) * fs, 0); ctx.scale(-1, 1);
		ctx.drawImage(img, i * fs, 0, fs, h, 0, 0, fs, h); ctx.restore();
	}
	return await canvasToBytes(c);
}
function drawTo(img, w, h) { const c = document.createElement('canvas'); c.width = w; c.height = h; c.getContext('2d').drawImage(img, 0, 0); return c; }
function loadImg(src) { return new Promise(r => { const i = new Image(); i.onload = () => r(i); i.src = src; }); }
function canvasToBytes(c) { return new Promise(r => c.toBlob(async b => r(new Uint8Array(await b.arrayBuffer())), 'image/png')); }

// Ficheros cuya sección ya edita la web (se regeneran, no se pasan "tal cual")
function isOwnedFile(name) {
	return STATES.some(s => name === s.key + '.png')
		|| /^parallax_\d+\.png$/.test(name)
		|| /^sound_(jump|coin|damage)\./.test(name)
		|| /^platform_\d+\.png$/.test(name) || name === 'platform.png'
		|| name === 'platform_moving.png'
		|| /^fruit_.+\.png$/.test(name);
}
// Construye el config + ficheros del proyecto (sin descargar). Reutilizable y testeable.
// Godot espera PNG en el ZIP: si la imagen subida es JPG/WebP/GIF… se convierte
async function pngBytes(dataUrl) {
	if (/^data:image\/png/i.test(dataUrl)) return dataUrlToBytes(dataUrl);
	const img = await loadImg(dataUrl);
	return canvasToBytes(drawTo(img, img.naturalWidth, img.naturalHeight));
}
async function buildProject() {
	// Parte del baseline importado (passthrough) y se sobreescribe lo editable
	const config = JSON.parse(JSON.stringify(store.rawConfig || {}));
	STATES.forEach(s => { delete config[s.key]; });
	const files = [];

	// 1) Personaje
	for (const s of STATES) {
		const d = store.character[s.id]; if (!d || !d.dataUrl) continue;
		config[s.key] = { fps: d.fps, frames: d.frames, size: d.size };
		files.push({ name: s.key + '.png', data: await statePng(d) });
	}

	// 2) Fondo (parallax)
	const px = { _global_colors: { top: store.parallax.colors.top, bot: store.parallax.colors.bot } };
	for (const [i, l] of store.parallax.layers.entries()) {
		px[String(i)] = { distance: l.distance, y_offset: l.y_offset, repeat_h: l.repeat_h, repeat_v: l.repeat_v, size_scale: l.size_scale };
		if (l.dataUrl) files.push({ name: `parallax_${i}.png`, data: await pngBytes(l.dataUrl) });
	}
	config.parallax = px;

	// 3) Música
	config.music = { bpm: store.music.bpm, cols: store.music.cols, melody: store.music.melody, percussion: store.music.percussion };

	// 4) Sonidos
	const snd = {};
	for (const s of SFX) { const d = store.sounds[s.key]; if (d && d.dataUrl) { snd[s.key] = { format: d.format }; files.push({ name: `sound_${s.key}.${d.format}`, data: dataUrlToBytes(d.dataUrl) }); } }
	if (Object.keys(snd).length) config.sounds = snd; else delete config.sounds;

	// 5) Plataformas (conserva "moving" del proyecto importado)
	const plat = Object.assign({}, (store.rawConfig && store.rawConfig.platform) || {});
	plat.spawn_x = store.platform.spawn.x; plat.spawn_y = store.platform.spawn.y;
	plat.grid_w = store.platform.grid_w; plat.grid_h = store.platform.grid_h;
	plat.texture_ids = store.platform.textures.map(t => t.id);
	plat.grid = store.platform.grid;
	if (store.platform.moving.length) plat.moving = store.platform.moving; else delete plat.moving;
	plat.moving_scale = store.platform.movingScale || 1;
	config.platform = plat;
	for (const t of store.platform.textures) if (t.dataUrl) files.push({ name: `platform_${t.id}.png`, data: await pngBytes(t.dataUrl) });
	if (store.platform.movingImg && store.platform.movingImg.dataUrl) files.push({ name: 'platform_moving.png', data: await pngBytes(store.platform.movingImg.dataUrl) });

	// 6) Objetos (frutas)
	const fdata = {};
	for (const it of store.fruits.items) {
		fdata[String(it.id)] = { points: it.points, is_hazard: it.is_hazard, damage: it.damage, is_healer: it.is_healer, heal_amount: it.heal_amount, fps: it.fps };
		if (it.dataUrl) files.push({ name: `fruit_${it.id}.png`, data: await pngBytes(it.dataUrl) });
	}
	if (Object.keys(fdata).length || Object.keys(store.fruits.map).length) config.fruits = { data: fdata, map: store.fruits.map };
	else delete config.fruits;

	// 7) Eventos (placa): bloques de la web → formato de eventos_tab.gd
	if (window.Eventos) config.eventos = window.Eventos.toGodot();

	// 8) Secciones que la web aún NO edita → se conservan tal cual (passthrough)
	for (const [name, bytes] of passFiles) { if (!isOwnedFile(name)) files.push({ name, data: bytes }); }

	// 6) Defaults + meta
	if (!config.player) config.player = { max_health: 3 };
	config.meta = Object.assign({}, config.meta, { name: store.meta.name, app: 'EduCraft Web', exported: new Date().toISOString() });

	files.push({ name: 'config.json', data: JSON.stringify(config, null, '\t') });
	return { config, files, filename: `${sanitize(store.meta.name)}_${stamp()}.zip` };
}
async function exportProject() {
	toast('Preparando el ZIP…');
	const { files, filename } = await buildProject();
	downloadBlob(await window.EduZip.create(files), filename);
	toast('Descargado: ' + filename);
}
function downloadBlob(blob, filename) {
	const a = document.createElement('a');
	a.href = URL.createObjectURL(blob); a.download = filename;
	document.body.appendChild(a); a.click();
	setTimeout(() => { URL.revokeObjectURL(a.href); a.remove(); }, 1000);
}

// ── IMPORTAR ──────────────────────────────────────────────────────────
const zipInput = $('#zip-input');
$('#btn-import').addEventListener('click', () => { zipInput.value = ''; zipInput.click(); });
zipInput.addEventListener('change', async () => {
	const file = zipInput.files[0]; if (!file) return;
	try { await importProject(await file.arrayBuffer()); toast('Proyecto importado'); }
	catch (e) { console.error(e); toast('No se pudo leer el ZIP'); }
});
async function importProject(arrayBuffer) {
	const map = await window.EduZip.read(arrayBuffer);
	const cfgBytes = map.get('config.json');
	if (!cfgBytes) throw new Error('Falta config.json');
	const config = JSON.parse(new TextDecoder().decode(cfgBytes));
	store.rawConfig = config;
	store.meta.name = (config.meta && config.meta.name) || store.meta.name || 'Mi Juego';
	nameInput.value = store.meta.name;

	// Personaje
	store.character = {};
	for (const s of STATES) {
		const c = config[s.key]; const png = map.get(s.key + '.png');
		if (c && png) {
			const dataUrl = bytesToDataUrl(png, 'image/png');
			const meta = await loadImageMeta(dataUrl);
			store.character[s.id] = { dataUrl, name: s.key + '.png', flip: false,
				fps: Number(c.fps) || 8, frames: Number(c.frames) || meta.frames, size: Number(c.size) || meta.size, w: meta.w, h: meta.h };
		}
	}
	// Fondo (parallax)
	store.parallax = { layers: [], colors: { top: '#8ec5ff', bot: '#e9f3ff' } };
	const px = config.parallax || {};
	if (px._global_colors) { store.parallax.colors.top = px._global_colors.top || '#8ec5ff'; store.parallax.colors.bot = px._global_colors.bot || '#e9f3ff'; }
	const idxs = Object.keys(px).filter(k => /^\d+$/.test(k)).map(Number).sort((a, b) => a - b);
	for (const i of idxs) {
		const c = px[String(i)]; const png = map.get(`parallax_${i}.png`);
		store.parallax.layers.push({
			dataUrl: png ? bytesToDataUrl(png, 'image/png') : '', name: `parallax_${i}.png`,
			distance: Number(c.distance ?? 0.5), y_offset: Number(c.y_offset ?? 0),
			repeat_h: c.repeat_h !== false, repeat_v: !!c.repeat_v, size_scale: Number(c.size_scale ?? 1.0),
		});
	}

	// Música
	store.music = defaultMusic(16);
	if (config.music) {
		const m = config.music; const cols = Number(m.cols) || 16;
		store.music = { bpm: Number(m.bpm) || 120, cols, melody: emptyGrid(MELODY_ROWS, cols), percussion: emptyGrid(PERC_ROWS, cols) };
		(m.melody || []).forEach((row, r) => { if (r < MELODY_ROWS) (row || []).forEach((v, c) => { if (c < cols) store.music.melody[r][c] = !!v; }); });
		(m.percussion || []).forEach((row, r) => { if (r < PERC_ROWS) (row || []).forEach((v, c) => { if (c < cols) store.music.percussion[r][c] = !!v; }); });
	}

	// Sonidos
	store.sounds = {};
	for (const s of SFX) {
		const c = config.sounds && config.sounds[s.key]; if (!c) continue;
		const fmt = c.format || 'wav'; const bytes = map.get(`sound_${s.key}.${fmt}`);
		if (bytes) store.sounds[s.key] = { dataUrl: bytesToDataUrl(bytes, 'audio/' + (fmt === 'mp3' ? 'mpeg' : fmt)), name: `sound_${s.key}.${fmt}`, format: fmt };
	}

	// Plataformas
	store.platform = { spawn: { x: 10, y: 10 }, grid_w: 50, grid_h: 30, textures: [], grid: {}, moving: [], movingImg: null, movingScale: 1 };
	const pc = config.platform;
	if (pc) {
		store.platform.spawn = { x: Number(pc.spawn_x ?? 10), y: Number(pc.spawn_y ?? 10) };
		store.platform.grid_w = Number(pc.grid_w) || 50; store.platform.grid_h = Number(pc.grid_h) || 30;
		store.platform.moving = (pc.moving || []).map(m => ({ ax: Number(m.ax), ay: Number(m.ay), bx: Number(m.bx), by: Number(m.by) }));
		const mpng = map.get('platform_moving.png'); store.platform.movingImg = mpng ? { dataUrl: bytesToDataUrl(mpng, 'image/png'), name: 'platform_moving.png' } : null; _movingImgSrc = null;
		store.platform.movingScale = Number(pc.moving_scale) || 1;
		// Igual que main.gd: texture_ids → si falta, probar platform_1.png, platform_2.png…
		// → si tampoco, el formato antiguo con un único platform.png
		let ids = (pc.texture_ids || []).map(Number);
		if (!ids.length) for (let i = 1; i <= 32 && map.has(`platform_${i}.png`); i++) ids.push(i);
		for (const id of ids) { const png = map.get(`platform_${id}.png`); if (png) store.platform.textures.push({ id, dataUrl: bytesToDataUrl(png, 'image/png'), name: `platform_${id}.png` }); }
		const remap = {};
		if (!store.platform.textures.length && map.has('platform.png')) {
			store.platform.textures.push({ id: 1, dataUrl: bytesToDataUrl(map.get('platform.png'), 'image/png'), name: 'platform.png' });
			remap[0] = 1; remap[1] = 1;
		}
		const first = store.platform.textures.length ? store.platform.textures[0].id : 1;
		const g = pc.grid || {};
		for (const k in g) { const v = g[k]; store.platform.grid[k] = (v === true) ? first : (remap[Number(v)] ?? Number(v)); }
	}

	// Objetos (frutas)
	store.fruits = { items: [], map: {} };
	const fc = config.fruits;
	if (fc) {
		const data = fc.data || {};
		for (const k in data) { const id = Number(k); const d = data[k]; const png = map.get(`fruit_${k}.png`) || map.get(`fruit_${id}.png`);
			const dataUrl = png ? bytesToDataUrl(png, 'image/png') : ''; const fm = dataUrl ? await loadImageMeta(dataUrl) : { frames: 1, w: 0, h: 0 };
			store.fruits.items.push({ id, dataUrl, name: `fruit_${id}.png`, frames: fm.frames, w: fm.w, h: fm.h,
				points: Number(d.points ?? 100), is_hazard: !!d.is_hazard, damage: Number(d.damage ?? 1), is_healer: !!d.is_healer, heal_amount: Number(d.heal_amount ?? 1), fps: Number(d.fps ?? 8) }); }
		const m = fc.map || {}; for (const k in m) store.fruits.map[k] = Number(m[k]);
	}
	editors.platform.tool = null; editors.platform.imgs = {}; editors.objetos.tool = null; editors.objetos.imgs = {};
	if (window.Eventos) window.Eventos.fromGodot(config.eventos);

	// Passthrough: solo lo que la web todavía NO edita (plataformas, objetos…)
	passFiles.clear();
	for (const [name, bytes] of map) { if (name !== 'config.json' && !isOwnedFile(name)) passFiles.set(name, bytes); }

	saveStore();
	renderCharacter(); renderAudio(); renderProgress();
	if (current === 'world') setWorldSub(worldSub); else renderWorld();
}
function bytesToDataUrl(bytes, mime) {
	let bin = ''; const chunk = 0x8000;
	for (let i = 0; i < bytes.length; i += chunk) bin += String.fromCharCode.apply(null, bytes.subarray(i, i + chunk));
	return `data:${mime};base64,` + btoa(bin);
}

$('#btn-export').addEventListener('click', () => exportProject().catch(err => { console.error(err); toast('Error al exportar'); }));

// ── Motor de audio (WebAudio) ─────────────────────────────────────────
let audioCtx = null;
function actx() { if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)(); if (audioCtx.state === 'suspended') audioCtx.resume(); return audioCtx; }
function playTone(freq, dur, vol = 0.5) {
	const ac = actx(), t = ac.currentTime;
	const o = ac.createOscillator(), g = ac.createGain();
	o.type = 'triangle'; o.frequency.value = freq;
	g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + 0.01);
	g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
	o.connect(g).connect(ac.destination); o.start(t); o.stop(t + dur + 0.02);
}
function playKick() { const ac = actx(), t = ac.currentTime, o = ac.createOscillator(), g = ac.createGain();
	o.frequency.setValueAtTime(150, t); o.frequency.exponentialRampToValueAtTime(50, t + 0.12);
	g.gain.setValueAtTime(0.9, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.18);
	o.connect(g).connect(ac.destination); o.start(t); o.stop(t + 0.2); }
function noiseBuffer(ac, dur) { const b = ac.createBuffer(1, ac.sampleRate * dur, ac.sampleRate); const d = b.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; return b; }
function playSnare() { const ac = actx(), t = ac.currentTime, s = ac.createBufferSource(), g = ac.createGain(), f = ac.createBiquadFilter();
	s.buffer = noiseBuffer(ac, 0.2); f.type = 'highpass'; f.frequency.value = 1500;
	g.gain.setValueAtTime(0.6, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.15);
	s.connect(f).connect(g).connect(ac.destination); s.start(t); s.stop(t + 0.2); }
function playHihat() { const ac = actx(), t = ac.currentTime, s = ac.createBufferSource(), g = ac.createGain(), f = ac.createBiquadFilter();
	s.buffer = noiseBuffer(ac, 0.05); f.type = 'highpass'; f.frequency.value = 7000;
	g.gain.setValueAtTime(0.4, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.05);
	s.connect(f).connect(g).connect(ac.destination); s.start(t); s.stop(t + 0.06); }

let musicTimer = null;
function toggleMusicPlay() {
	const btn = $('#music-play span');
	if (musicTimer) { clearInterval(musicTimer); musicTimer = null; musicPlayCol = -1; renderMusicGrid(); if (btn) btn.textContent = 'play_arrow'; return; }
	if (btn) btn.textContent = 'stop';
	const M = store.music; let col = 0;
	const stepDur = 60 / M.bpm / 2;   // corchea (igual que level_1.gd: 60/bpm/2)
	const step = () => {
		for (let r = 0; r < MELODY_ROWS; r++) if (M.melody[r][col]) playTone(NOTE_FREQS[r], stepDur * 0.9, 0.35);
		if (M.percussion[0][col]) playKick();
		if (M.percussion[1][col]) playSnare();
		if (M.percussion[2][col]) playHihat();
		musicPlayCol = col; renderMusicGrid();
		col = (col + 1) % M.cols;
	};
	step(); musicTimer = setInterval(step, stepDur * 1000);
}
function setMusicCols(n) {
	const M = store.music; const copy = (grid) => grid.map(row => { const r = Array(n).fill(false); for (let c = 0; c < Math.min(n, row.length); c++) r[c] = row[c]; return r; });
	M.melody = copy(M.melody); M.percussion = copy(M.percussion); M.cols = n;
	if (musicTimer) toggleMusicPlay();   // reinicia si sonaba
	saveStore(); renderMusicGrid();
}
async function playSfx(key) {
	const d = store.sounds[key]; if (!d) return;
	try { const buf = await actx().decodeAudioData(dataUrlToBytes(d.dataUrl).buffer.slice(0));
		const src = actx().createBufferSource(); src.buffer = buf; src.connect(actx().destination); src.start(); }
	catch (e) { toast('No se pudo reproducir ' + key); }
}

// ── Juego (embed Godot) ───────────────────────────────────────────────
function blobToBase64(blob) {
	return new Promise((res, rej) => { const fr = new FileReader(); fr.onload = () => res(String(fr.result).split(',')[1]); fr.onerror = rej; fr.readAsDataURL(blob); });
}
// El juego (export de Godot) vive en ../exports/ junto a la carpeta web/.
// Ruta relativa: vale igual en GitHub Pages (/educraft/web/) y en local (serve.js).
const GAME_URL = '../exports/';
const POSTER_HTML = $('#game-poster') ? $('#game-poster').outerHTML : '';
// Godot avisa con postMessage cuando el jugador sale del nivel: cerramos el juego
// y volvemos al póster (en vez de ver el editor antiguo de Godot dentro del marco)
window.addEventListener('message', (e) => {
	if (e.origin !== location.origin || !e.data || e.data.type !== 'educraft:exit') return;
	closeGame();
});
function closeGame() {
	const f = $('#game-frame'); if (!f) return;
	if (document.fullscreenElement) document.exitFullscreen?.();
	f.remove();
	if (POSTER_HTML && !$('#game-poster')) $('#game-shell').insertAdjacentHTML('afterbegin', POSTER_HTML);
	if (window.Eventos) window.Eventos.despuesDeJugar();
}
// opts.zipBlob: jugar ese ZIP (p. ej. la demo) en lugar del proyecto del editor
async function launchGame(opts = {}) {
	const shell = $('#game-shell'); if ($('#game-frame')) return;
	const poster = $('#game-poster');
	if (poster) poster.innerHTML = `<div class="text-center"><span class="material-symbols-rounded fill text-primary dark:text-primary-container text-[48px] animate-pulse">deployed_code</span><p class="mt-3 font-headline font-bold">Preparando tu juego…</p></div>`;
	// La placa no puede estar abierta en dos sitios: la web la suelta y el juego la coge
	if (window.Eventos) await window.Eventos.antesDeJugar();
	// Construye el proyecto y déjalo en sessionStorage para que Godot lo lea y juegue directo
	try {
		let zip = opts.zipBlob;
		if (!zip) { const { files } = await buildProject(); zip = await window.EduZip.create(files); }
		const b64 = await blobToBase64(zip);
		sessionStorage.setItem('educraft_zip_b64', b64);
	} catch (e) {
		console.warn('No se pudo preparar el proyecto; se abrirá el editor del juego.', e);
		if (e && /quota/i.test(e.name || '')) toast('Proyecto muy grande para lanzar directo; abre el editor interno.');
	}
	$('#game-poster')?.remove();
	shell.appendChild(el(`<iframe id="game-frame" src="${GAME_URL}" title="EduCraft" allow="autoplay; fullscreen; gamepad; serial" class="absolute inset-0 w-full h-full border-0 bg-[#f5f6ff]"></iframe>`));
}
// «Jugar demo» (portada): juega web/demo/demo.zip sin tocar el proyecto del editor
async function playDemo() {
	go('play');
	closeGame();
	try {
		const res = await fetch('demo/demo.zip');
		if (!res.ok) throw new Error('HTTP ' + res.status);
		await launchGame({ zipBlob: await res.blob() });
		toast('Jugando la demo · tu proyecto no se ha tocado');
	} catch (err) { console.error(err); toast('No se pudo cargar la demo'); }
}
document.addEventListener('click', async (e) => {
	if (e.target.closest('#btn-play-demo')) { playDemo(); return; }
	if (e.target.closest('#btn-launch')) launchGame();
	if (e.target.closest('#btn-fullscreen')) { const shell = $('#game-shell'); if (!$('#game-frame')) await launchGame(); shell.requestFullscreen?.(); }
});

// ── Tema ──────────────────────────────────────────────────────────────
const themeBtn = $('#theme-btn');
function applyTheme(dark) {
	document.documentElement.classList.toggle('dark', dark);
	document.documentElement.classList.toggle('light', !dark);
	themeBtn.querySelector('span').textContent = dark ? 'light_mode' : 'dark_mode';
	try { localStorage.setItem('educraft.theme', dark ? 'dark' : 'light'); } catch (e) {}
}
themeBtn.addEventListener('click', () => applyTheme(!document.documentElement.classList.contains('dark')));
applyTheme((() => { try { return localStorage.getItem('educraft.theme') === 'dark'; } catch (e) { return false; } })());

// ── Toast ─────────────────────────────────────────────────────────────
let toastTimer = null;
function toast(msg) {
	let t = $('#toast');
	if (!t) { t = el(`<div id="toast" class="fixed z-[60] bottom-24 lg:bottom-8 left-1/2 -translate-x-1/2 bg-on-surface text-surface dark:bg-d-on-surface dark:text-d-surface px-5 py-3 rounded-full font-bold shadow-ambient flex items-center gap-2 transition-all duration-300"></div>`); document.body.appendChild(t); }
	t.innerHTML = `<span class="material-symbols-rounded fill text-secondary text-[20px]">check_circle</span>${msg}`;
	t.style.opacity = '1'; t.style.transform = 'translate(-50%, 0)';
	clearTimeout(toastTimer); toastTimer = setTimeout(() => { t.style.opacity = '0'; t.style.transform = 'translate(-50%, 8px)'; }, 2200);
}

// ── Arranque ──────────────────────────────────────────────────────────
// normaliza personajes guardados sin metadatos (versión previa)
(async () => {
	for (const s of STATES) {
		const d = store.character[s.id];
		if (d && d.dataUrl && (d.w == null || d.frames == null)) Object.assign(d, { fps: d.fps || 8, flip: d.flip || false }, await loadImageMeta(d.dataUrl));
	}
	renderHome(); renderCharacter(); renderWorld(); renderAudio(); renderProgress();
	go(location.hash.replace('#', '') || 'home');
	const qs = new URLSearchParams(location.search);
	if (qs.has('selftest')) runSelfTest();
	if (qs.has('demo')) {   // precarga de ejemplo para inspección visual
		const demo = makeDemoSprite(); const meta = await loadImageMeta(demo);
		STATES.forEach(s => { store.character[s.id] = { dataUrl: demo, name: 'ejemplo.png', flip: false, fps: 10, ...meta }; });
		store.character.jump.flip = true;
		store.parallax.layers = [
			{ dataUrl: makeDemoBg('#bcdfff', '#7fb5ff'), name: 'cielo.png', distance: 0.8, y_offset: 0, repeat_h: true, repeat_v: false, size_scale: 1.0 },
			{ dataUrl: makeDemoBg('#7ed9a6', '#2e9e63'), name: 'colinas.png', distance: 0.4, y_offset: 40, repeat_h: true, repeat_v: false, size_scale: 1.2 },
		];
		store.music.melody[2][0] = store.music.melody[6][2] = store.music.melody[4][4] = store.music.melody[0][6] = true;
		store.music.percussion[0][0] = store.music.percussion[0][8] = store.music.percussion[2][2] = store.music.percussion[2][6] = true;
		store.sounds.jump = { dataUrl: 'data:audio/wav;base64,' + btoa('RIFFxxxx'), name: 'saltar.wav', format: 'wav' };
		store.platform.textures = [{ id: 1, dataUrl: makeNineTile(), name: 'tierra.png' }];
		store.platform.spawn = { x: 4, y: 20 };
		for (let x = 2; x < 22; x++) { store.platform.grid[x + ',24'] = 1; store.platform.grid[x + ',25'] = 1; }
		for (let x = 10; x < 14; x++) store.platform.grid[x + ',19'] = 1;
		store.platform.movingImg = { dataUrl: makeNineTile(), name: 'movil.png' };
		store.platform.moving = [{ ax: 26, ay: 20, bx: 34, by: 20 }];
		const coin = makeCoinStrip(6);
		store.fruits.items = [{ id: 1, dataUrl: coin, name: 'moneda.png', frames: 6, w: 96, h: 16, points: 100, is_hazard: false, damage: 1, is_healer: false, heal_amount: 1, fps: 8 }];
		store.fruits.map = { '11,17': 1, '12,17': 1, '7,23': 1 };
		renderCharacter(); renderAudio(); renderProgress();
		const d = qs.get('demo');
		if (d === 'platform' || d === 'objetos') { worldSub = d; go('world'); }
		else if (d === 'world' || d === 'audio') go(d === 'world' ? 'world' : 'audio');
		else { renderWorld(); go('character'); }
	}
	if (qs.has('bootgame')) {   // prueba: construye el proyecto actual y abre el juego directo
		try {
			const { files } = await buildProject();
			sessionStorage.setItem('educraft_zip_b64', await blobToBase64(await window.EduZip.create(files)));
		} catch (e) { console.warn(e); }
		location.href = GAME_URL;
	}
})();

// ── Auto-test (solo con ?selftest=1): ciclo completo ejemplo→zip→relectura ──
async function runSelfTest() {
	const log = [];
	const ok = (c, m) => log.push((c ? '✅' : '❌') + ' ' + m) && c;
	let pass = true;
	try {
		// 1) Personaje
		const demo = makeDemoSprite(); const meta = await loadImageMeta(demo);
		pass &= ok(meta.frames === 4 && meta.size === 64, `recorte ejemplo: frames=${meta.frames} size=${meta.size}`);
		STATES.forEach(s => { store.character[s.id] = { dataUrl: demo, name: 'ejemplo.png', flip: false, fps: 10, ...meta }; });
		store.character.jump.flip = true;
		store.meta.name = 'MarioPlataforma';
		// 2) Fondo / Música / Sonidos
		store.parallax = { layers: [{ dataUrl: demo, name: 'bg.png', distance: 0.7, y_offset: 20, repeat_h: true, repeat_v: false, size_scale: 1.5 }], colors: { top: '#112233', bot: '#445566' } };
		store.music = defaultMusic(16); store.music.bpm = 140; store.music.melody[0][0] = true; store.music.percussion[0][4] = true;
		store.sounds = { jump: { dataUrl: 'data:audio/wav;base64,' + btoa('RIFFxxxxWAVE'), name: 'j.wav', format: 'wav' } };
		store.platform = { spawn: { x: 3, y: 7 }, grid_w: 50, grid_h: 30, textures: [{ id: 1, dataUrl: demo, name: 'b.png' }], grid: { '5,20': 1, '6,20': 1 }, moving: [{ ax: 1, ay: 2, bx: 9, by: 2 }], movingImg: { dataUrl: demo, name: 'm.png' } };
		store.fruits = { items: [{ id: 1, dataUrl: demo, name: 'f.png', frames: 4, w: 256, h: 64, points: 250, is_hazard: false, damage: 1, is_healer: true, heal_amount: 2, fps: 8 }], map: { '8,10': 1 } };
		// 3) Construir
		const { config, files, filename } = await buildProject();
		pass &= ok(/^MarioPlataforma_\d{4}-\d{2}-\d{2}_\d{2}-\d{2}\.zip$/.test(filename), 'nombre zip: ' + filename);
		pass &= ok(config.Idle.fps === 10 && config.Idle.frames === 4, 'config.Idle correcto');
		pass &= ok(config.parallax._global_colors.top === '#112233' && config.parallax['0'].size_scale === 1.5, 'parallax config');
		pass &= ok(config.music.bpm === 140 && config.music.melody[0][0] === true, 'music config');
		pass &= ok(config.sounds.jump.format === 'wav', 'sounds config');
		pass &= ok(config.platform.grid['5,20'] === 1 && config.platform.spawn_x === 3 && config.platform.texture_ids[0] === 1, 'platform config');
		pass &= ok(config.platform.moving[0].bx === 9, 'plataforma móvil config');
		pass &= ok(config.fruits.data['1'].points === 250 && config.fruits.data['1'].is_healer === true && config.fruits.map['8,10'] === 1, 'fruits config');
		pass &= ok(['Walk.png', 'parallax_0.png', 'sound_jump.wav', 'platform_1.png', 'platform_moving.png', 'fruit_1.png', 'config.json'].every(n => files.some(f => f.name === n)), 'ficheros en el ZIP');
		// 4) Round-trip ZIP
		const blob = await window.EduZip.create(files);
		const bytes = new Uint8Array(await blob.arrayBuffer());
		const map = await window.EduZip.read(bytes);
		const jp = map.get('Jump.png'); pass &= ok(jp && jp[0] === 0x89 && jp[1] === 0x50, 'Jump.png (flip) es PNG válido');
		// 5) Re-importar y comprobar que hidrata el estado (sin pérdidas)
		store.character = {}; store.parallax = { layers: [], colors: { top: '#000', bot: '#000' } }; store.music = defaultMusic(16); store.sounds = {};
		store.platform = { spawn: { x: 10, y: 10 }, grid_w: 50, grid_h: 30, textures: [], grid: {}, moving: [] }; store.fruits = { items: [], map: {} };
		await importProject(bytes.buffer);
		pass &= ok(store.parallax.layers.length === 1 && store.parallax.layers[0].size_scale === 1.5, 'import hidrata parallax');
		pass &= ok(store.music.bpm === 140 && store.music.melody[0][0] === true, 'import hidrata música');
		pass &= ok(store.sounds.jump && store.sounds.jump.format === 'wav', 'import hidrata sonidos');
		pass &= ok(store.platform.grid['5,20'] === 1 && store.platform.spawn.x === 3 && store.platform.textures.length === 1, 'import hidrata plataformas');
		pass &= ok(store.platform.moving.length === 1 && store.platform.moving[0].bx === 9 && !!store.platform.movingImg, 'import hidrata móviles');
		pass &= ok(store.fruits.items[0] && store.fruits.items[0].points === 250 && store.fruits.items[0].frames === 4 && store.fruits.map['8,10'] === 1, 'import hidrata objetos');
		pass &= ok(Object.keys(store.character).length === 4, 'import hidrata personaje');
	} catch (e) { pass = false; log.push('❌ EXCEPCIÓN: ' + (e.message || e)); }
	const box = el(`<div id="selftest" class="fixed inset-x-4 top-32 z-[70] max-w-lg mx-auto bg-surface-container-lowest dark:bg-d-surface-container rounded-xl p-6 shadow-ambient text-sm font-mono whitespace-pre-line">
		<div class="font-headline text-lg font-bold mb-3 ${pass ? 'text-secondary' : 'text-error'}">${pass ? '✅ SELF-TEST OK' : '❌ SELF-TEST FALLÓ'}</div>${log.join('\n')}</div>`);
	document.body.appendChild(box);
	document.title = (pass ? 'SELFTEST_OK' : 'SELFTEST_FAIL');
}
