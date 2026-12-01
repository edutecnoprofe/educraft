// EduCraft · Creator Hub — Eventos de la placa (Echidna Black2, micro:bit, Arduino)
// Tres sub-pestañas: Sensores (gráficas + umbrales), Placa → Juego y Juego → Placa
// (editor de bloques estilo Scratch). Se guarda en config.eventos con el mismo
// formato que eventos_tab.gd de Godot (+ la disposición de los bloques en "web").
'use strict';
(function () {

// ══ Catálogos (los mismos que eventos_tab.gd / placa_bridge.js) ═══════════
const SENSOR_GROUPS = [
	{ id: 'joystick', label: 'el joystick',      icon: 'gamepad',        words: ['IZQUIERDA', 'DERECHA', 'ARRIBA', 'ABAJO', 'CENTRO'] },
	{ id: 'botones',  label: 'un botón',         icon: 'radio_button_checked', words: ['SL', 'SL_SUELTA', 'SR', 'SR_SUELTA'] },
	{ id: 'luz',      label: 'la luz',           icon: 'light_mode',     words: ['OSCURO', 'LUZ'] },
	{ id: 'micro',    label: 'el micrófono',     icon: 'mic',            words: ['PALMADA'] },
	{ id: 'mov',      label: 'la placa',         icon: 'screen_rotation', words: ['INCLINA_IZQ', 'INCLINA_DER', 'INCLINA_DELANTE', 'INCLINA_ATRAS', 'PLANA', 'AGITAR'] },
	{ id: 'temp',     label: 'la temperatura',   icon: 'thermostat',     words: ['CALOR', 'FRESCO'] },
];
const WORD_TXT = {
	IZQUIERDA: 'va a la izquierda', DERECHA: 'va a la derecha', ARRIBA: 'va arriba', ABAJO: 'va abajo', CENTRO: 'vuelve al centro',
	SL: 'SL se pulsa', SL_SUELTA: 'SL se suelta', SR: 'SR se pulsa', SR_SUELTA: 'SR se suelta',
	OSCURO: 'se apaga (oscuro)', LUZ: 'vuelve', PALMADA: 'oye una palmada',
	INCLINA_IZQ: 'se inclina a la izquierda', INCLINA_DER: 'se inclina a la derecha', INCLINA_DELANTE: 'se inclina hacia delante',
	INCLINA_ATRAS: 'se inclina hacia atrás', PLANA: 'queda plana', AGITAR: 'se agita',
	CALOR: 'sube (calor)', FRESCO: 'baja (fresco)',
};
const WORD_DESC = {
	IZQUIERDA: 'joystick a la izquierda', DERECHA: 'joystick a la derecha', ARRIBA: 'joystick arriba', ABAJO: 'joystick abajo', CENTRO: 'joystick vuelve al centro',
	SL: 'pulsar SL', SL_SUELTA: 'soltar SL', SR: 'pulsar SR (o el joystick)', SR_SUELTA: 'soltar SR',
	OSCURO: 'luz por debajo del umbral', LUZ: 'vuelve la luz', PALMADA: 'sonido por encima del umbral',
	INCLINA_IZQ: 'placa inclinada a la izquierda', INCLINA_DER: 'placa inclinada a la derecha', INCLINA_DELANTE: 'placa inclinada hacia delante',
	INCLINA_ATRAS: 'placa inclinada hacia atrás', PLANA: 'placa en horizontal', AGITAR: 'sacudir la placa',
	CALOR: 'temperatura por encima del umbral', FRESCO: 'vuelve a bajar la temperatura',
};
const groupOf = (w) => SENSOR_GROUPS.find(g => g.words.includes(w)) || SENSOR_GROUPS[0];

// Acciones del juego (ACTIONS_IDS de eventos_tab.gd)
const ACTIONS = [
	{ id: 'ui_left',      label: 'Andar a la izquierda', icon: 'west',          cat: 'mov' },
	{ id: 'ui_right',     label: 'Andar a la derecha',   icon: 'east',          cat: 'mov' },
	{ id: 'ui_accept',    label: 'Saltar',               icon: 'north',         cat: 'mov' },
	{ id: 'ui_up',        label: 'Saltar (flecha arriba)', icon: 'keyboard_arrow_up', cat: 'mov' },
	{ id: 'ui_down',      label: 'Agacharse',            icon: 'south',         cat: 'mov' },
	{ id: 'game_stop',    label: 'Parar de moverse',     icon: 'front_hand',    cat: 'mov' },
	{ id: 'game_restart', label: 'Reiniciar el nivel',   icon: 'restart_alt',   cat: 'juego' },
	{ id: 'game_heal',    label: 'Curar una vida',       icon: 'favorite',      cat: 'juego' },
	{ id: 'game_damage',  label: 'Quitar una vida',      icon: 'heart_broken',  cat: 'juego' },
	{ id: 'game_points',  label: 'Sumar 100 puntos',     icon: 'stars',         cat: 'juego' },
];
const ACTION_DESC = {
	ui_left: 'Anda a la izquierda hasta «Parar de moverse»', ui_right: 'Anda a la derecha hasta «Parar de moverse»',
	ui_accept: 'El personaje salta (como Espacio)', ui_up: 'El personaje salta (como la flecha arriba)',
	ui_down: 'Se agacha hasta «Parar de moverse»', game_stop: 'Suelta izquierda, derecha y agacharse',
	game_restart: 'Vuelve a empezar el nivel', game_heal: 'Recupera una vida', game_damage: 'Pierde una vida', game_points: 'Suma 100 puntos',
};
// Eventos del juego (EVENT_IDS de eventos_tab.gd)
const GAME_EVENTS = [
	{ id: 'jumped', label: 'salta' }, { id: 'crouched', label: 'se agacha' }, { id: 'fruit_collected', label: 'coge un objeto' },
	{ id: 'player_died', label: 'recibe daño o muere' }, { id: 'level_restarted', label: 'reinicia el nivel' },
	{ id: 'level_started', label: 'empieza el nivel' }, { id: 'back_to_menu_pressed', label: 'sale al menú' }, { id: 'test_level_pressed', label: 'pulsa Probar nivel' },
];
const LED_COLORS = [['ROJO', 'rojo'], ['NARANJA', 'naranja'], ['VERDE', 'verde']];
const LED_MODES = [['', 'parpadea'], ['_ON', 'se enciende'], ['_OFF', 'se apaga']];
const SOUNDS = [['PITIDO', 'pitido corto'], ['PITIDO_LARGO', 'pitido largo'], ['ZUMBADOR_ON', 'zumbador encendido'], ['ZUMBADOR_OFF', 'zumbador apagado']];
const RGB = [['ROJO', 'rojo', '#ef4444'], ['NARANJA', 'naranja', '#f97316'], ['AMARILLO', 'amarillo', '#facc15'], ['VERDE', 'verde', '#22c55e'],
	['CIAN', 'cian', '#06b6d4'], ['AZUL', 'azul', '#3b82f6'], ['MAGENTA', 'magenta', '#d946ef'], ['BLANCO', 'blanco', '#e5e7eb'], ['APAGA', 'apagado', '#334155']];
const SEQS = [['CELEBRA', 'celebración (verde y pitidos)'], ['ALARMA', 'alarma (rojo y pitidos)'], ['SEMAFORO', 'semáforo']];
const FUENTES = [['jy', 'el joystick arriba / abajo'], ['jx', 'el joystick izquierda / derecha'], ['ay', 'inclinar delante / atrás'], ['ax', 'inclinar izquierda / derecha'], ['luz', 'el nivel de luz']];
const UMBRALES_DEF = { joy: 300, luz: -1, micro: -1, incl: 0.45, agitar: 1.8, temp: 30 };
const CONT = ['mover', 'tamano', 'moviles'];   // bloques continuos: van sueltos, como un «Cuando…»
const isCont = (h) => !!h && CONT.includes(h.t);
const PLACA_LBL = { echidna: 'Echidna Black2', microbit: 'micro:bit', texto: 'Arduino / otra' };

// Colores de las categorías de bloques
const CAT = {
	evento: { bg: '#fbd368', fg: '#3d2f00', label: 'Eventos' },
	mov:    { bg: '#005da4', fg: '#ffffff', label: 'Movimiento' },
	juego:  { bg: '#7c3aed', fg: '#ffffff', label: 'Juego' },
	cont:   { bg: '#00693f', fg: '#ffffff', label: 'Continuo' },
	led:    { bg: '#c2410c', fg: '#ffffff', label: 'LEDs' },
	sonido: { bg: '#0e7490', fg: '#ffffff', label: 'Sonido' },
	rgb:    { bg: '#be185d', fg: '#ffffff', label: 'LED RGB' },
	control:{ bg: '#725800', fg: '#ffffff', label: 'Control' },
	texto:  { bg: '#005da4', fg: '#ffffff', label: 'Enviar' },
};

// ══ Estado ════════════════════════════════════════════════════════════════
let uid = 1;
const nid = () => 's' + (uid++) + Math.random().toString(36).slice(2, 6);
function S(x, y, hat, blocks) { return { id: nid(), x, y, hat, blocks: blocks || [] }; }

function defaultScripts(placa) {
	if (placa === 'echidna') return {
		entrada: [
			S(30, 60, { t: 'sensor', v: 'IZQUIERDA' }, [{ t: 'accion', v: 'ui_left' }]),
			S(400, 60, { t: 'sensor', v: 'DERECHA' }, [{ t: 'accion', v: 'ui_right' }]),
			S(30, 200, { t: 'sensor', v: 'CENTRO' }, [{ t: 'accion', v: 'game_stop' }]),
			S(400, 200, { t: 'sensor', v: 'SR' }, [{ t: 'accion', v: 'ui_accept' }]),
			S(30, 340, { t: 'sensor', v: 'ABAJO' }, [{ t: 'accion', v: 'ui_down' }]),
			S(400, 340, { t: 'sensor', v: 'PALMADA' }, [{ t: 'accion', v: 'ui_accept' }]),
		],
		salida: [
			S(30, 60, { t: 'juego', v: 'jumped' }, [{ t: 'led', c: 'VERDE', m: '' }]),
			S(400, 60, { t: 'juego', v: 'fruit_collected' }, [{ t: 'sonido', v: 'PITIDO' }]),
			S(30, 200, { t: 'juego', v: 'player_died' }, [{ t: 'seq', v: 'ALARMA' }]),
			S(400, 200, { t: 'juego', v: 'level_started' }, [{ t: 'rgb', v: 'VERDE' }]),
			S(30, 340, { t: 'juego', v: 'crouched' }, [{ t: 'led', c: 'NARANJA', m: '' }]),
			S(400, 340, { t: 'juego', v: 'back_to_menu_pressed' }, [{ t: 'apagar' }]),
		],
	};
	return {
		entrada: [
			S(30, 60, { t: 'texto', v: 'A' }, [{ t: 'accion', v: 'ui_accept' }]),
			S(400, 60, { t: 'texto', v: 'B' }, [{ t: 'accion', v: 'ui_down' }]),
		],
		salida: [
			S(30, 60, { t: 'juego', v: 'jumped' }, [{ t: 'enviar', v: 'SALTO' }]),
			S(400, 60, { t: 'juego', v: 'fruit_collected' }, [{ t: 'enviar', v: 'PUNTO' }]),
			S(30, 200, { t: 'juego', v: 'player_died' }, [{ t: 'enviar', v: 'DANO' }]),
		],
	};
}
function ensureState() {
	if (!store.eventos || typeof store.eventos !== 'object') store.eventos = {};
	const E = store.eventos;
	if (!PLACA_LBL[E.placa]) E.placa = 'echidna';
	E.umbrales = E.umbrales || {};
	for (const k in UMBRALES_DEF) if (E.umbrales[k] == null) E.umbrales[k] = UMBRALES_DEF[k];
	E.porPlaca = E.porPlaca || {};
	for (const p of Object.keys(PLACA_LBL)) if (!E.porPlaca[p]) E.porPlaca[p] = defaultScripts(p);
	for (const p of Object.keys(E.porPlaca)) for (const sc of E.porPlaca[p].entrada || []) {
		if (sc.hat && sc.hat.t === 'siempre') {
			const tb = sc.blocks.find(b => b.t === 'tamano');
			sc.hat = tb ? { t: 'tamano', f: tb.f || 'ay', inv: !!tb.inv } : null; sc.blocks = [];
		}
	}
	return E;
}
const E = () => ensureState();
const scripts = (kind) => E().porPlaca[E().placa][kind];

// ══ Formato Godot (config.eventos) ════════════════════════════════════════
function cmdOf(b) {
	switch (b.t) {
		case 'led': return 'LED_' + b.c + (b.m || '');
		case 'sonido': return b.v;
		case 'rgb': return 'RGB_' + b.v;
		case 'seq': return b.v;
		case 'apagar': return 'APAGA_TODO';
		case 'esperar': return 'WAIT ' + (Number(b.s) || 0.5);
		case 'enviar': return String(b.v || '').trim();
	}
	return '';
}
function toGodot() {
	const st = E(); const set = st.porPlaca[st.placa];
	const word_actions = [];
	let tamano = { fuente: '', invertir: false }, moviles = { fuente: '', invertir: false }, mover = { fuente: '', invertir: false };
	for (const sc of set.entrada) {
		if (!sc.hat) continue;
		if (sc.hat.t === 'tamano') { tamano = { fuente: sc.hat.f || 'ay', invertir: !!sc.hat.inv }; continue; }
		if (sc.hat.t === 'moviles') { moviles = { fuente: sc.hat.f || 'ax', invertir: !!sc.hat.inv }; continue; }
		if (sc.hat.t === 'mover') { mover = { fuente: sc.hat.f || 'ax', invertir: !!sc.hat.inv }; continue; }
		const kw = String(sc.hat.v || '').trim(); if (!kw) continue;
		for (const b of sc.blocks) if (b.t === 'accion') word_actions.push({ keyword: kw, action: b.v });
	}
	const keywords = {}; GAME_EVENTS.forEach(ev => keywords[ev.id] = '');
	for (const sc of set.salida) {
		if (!sc.hat || sc.hat.t !== 'juego') continue;
		const cmds = sc.blocks.map(cmdOf).filter(Boolean);
		if (!cmds.length) continue;
		keywords[sc.hat.v] = keywords[sc.hat.v] ? keywords[sc.hat.v] + ',' + cmds.join(',') : cmds.join(',');
	}
	return { placa: st.placa, keywords, word_actions, umbrales: Object.assign({}, st.umbrales), tamano, moviles, mover,
		web: { porPlaca: st.porPlaca } };
}
function parseCmd(c) {
	c = String(c).trim(); let m;
	if ((m = /^WAIT\s+([\d.]+)/i.exec(c))) return { t: 'esperar', s: Number(m[1]) };
	if ((m = /^LED_(ROJO|NARANJA|VERDE)(_ON|_OFF)?$/.exec(c))) return { t: 'led', c: m[1], m: m[2] || '' };
	if (SOUNDS.some(s => s[0] === c)) return { t: 'sonido', v: c };
	if ((m = /^RGB_(\w+)$/.exec(c)) && RGB.some(r => r[0] === m[1])) return { t: 'rgb', v: m[1] };
	if (SEQS.some(s => s[0] === c)) return { t: 'seq', v: c };
	if (c === 'APAGA_TODO') return { t: 'apagar' };
	return { t: 'enviar', v: c };
}
function fromGodot(cfg) {
	store.eventos = {};
	const st = ensureState();
	if (!cfg || typeof cfg !== 'object') { saveStore(); return; }
	st.placa = PLACA_LBL[cfg.placa] ? cfg.placa : 'microbit';   // proyectos antiguos eran de micro:bit
	if (cfg.umbrales) st.umbrales = Object.assign({}, UMBRALES_DEF, cfg.umbrales);
	if (cfg.web && cfg.web.porPlaca) {
		for (const p of Object.keys(PLACA_LBL)) if (cfg.web.porPlaca[p]) st.porPlaca[p] = cfg.web.porPlaca[p];
	} else {
		// Proyecto hecho en Godot: convertir sus reglas a bloques
		const ent = [], sal = []; const byKw = new Map();
		(cfg.word_actions || []).forEach(p => { const k = String(p.keyword || '').trim(); if (!k) return; if (!byKw.has(k)) byKw.set(k, []); if (p.action) byKw.get(k).push({ t: 'accion', v: p.action }); });
		let i = 0;
		for (const [k, acts] of byKw) {
			const hat = (st.placa === 'echidna' && WORD_TXT[k.toUpperCase()]) ? { t: 'sensor', v: k.toUpperCase() } : { t: 'texto', v: k };
			ent.push(S(30 + (i % 2) * 370, 60 + Math.floor(i / 2) * 140, hat, acts)); i++;
		}
		if (cfg.tamano && cfg.tamano.fuente) { ent.push(S(30 + (i % 2) * 370, 60 + Math.floor(i / 2) * 140, { t: 'tamano', f: cfg.tamano.fuente, inv: !!cfg.tamano.invertir })); i++; }
		if (cfg.mover && cfg.mover.fuente) { ent.push(S(30 + (i % 2) * 370, 60 + Math.floor(i / 2) * 140, { t: 'mover', f: cfg.mover.fuente, inv: !!cfg.mover.invertir })); i++; }
		if (cfg.moviles && cfg.moviles.fuente) { ent.push(S(30 + (i % 2) * 370, 60 + Math.floor(i / 2) * 140, { t: 'moviles', f: cfg.moviles.fuente, inv: !!cfg.moviles.invertir })); i++; }
		i = 0;
		for (const ev of GAME_EVENTS) {
			const kw = cfg.keywords && cfg.keywords[ev.id]; if (!kw) continue;
			sal.push(S(30 + (i % 2) * 370, 60 + Math.floor(i / 2) * 140, { t: 'juego', v: ev.id }, String(kw).split(',').filter(x => x.trim()).map(parseCmd))); i++;
		}
		st.porPlaca[st.placa] = { entrada: ent, salida: sal };
	}
	saveStore();
	if (current === 'events') render();
}

// ══ Conexión con la placa (placa_bridge.js en esta misma página) ═══════════
let conectada = false, tab = 'sensores';
const logLines = [];
function log(html) { if (html) { logLines.push(html); if (logLines.length > 60) logLines.shift(); } $$('.ev-log').forEach(l => { l.innerHTML = logLines.join('') || '<p class="text-xs text-on-surface-variant py-2">Aún no hay mensajes.</p>'; l.scrollTop = l.scrollHeight; }); }
const logRow = (icon, color, txt, nota) => `<div class="flex items-center gap-2 py-1 border-b border-outline-variant/10 text-xs"><span class="material-symbols-rounded text-[16px]" style="color:${color}">${icon}</span><span class="font-mono font-bold">${txt}</span>${nota ? `<span class="text-on-surface-variant dark:text-d-on-surface-variant truncate">${nota}</span>` : ''}</div>`;

window._godot_placa_cb = function (msg) {
	msg = String(msg);
	if (msg.startsWith('MON:')) return onMonitor(JSON.parse(msg.slice(4)));
	if (msg.startsWith('RX:')) return onWord(msg.slice(3).trim().toUpperCase());
	if (msg.startsWith('STATE:')) { conectada = msg.slice(6) === 'CONNECTED'; if (!conectada) resetChips(); renderStatus(); return; }
	if (msg.startsWith('CAL:')) { const d = JSON.parse(msg.slice(4)); const u = E().umbrales; if (d.luz != null) u.luz = d.luz; if (d.micro != null) u.micro = d.micro; saveStore(); syncSliders(); log(logRow('tune', '#8899aa', 'Calibrado', `oscuro < ${u.luz}, palmada > ${u.micro}`)); return; }
	if (msg.startsWith('INFO:')) return log(logRow('info', '#8899aa', '', msg.slice(5)));
	if (msg.startsWith('ERR:')) { log(logRow('error', '#ef4444', '', msg.slice(4))); toast(msg.slice(4)); }
};
function sendUmbrales() { if (window.placaUmbrales) window.placaUmbrales(JSON.stringify(E().umbrales)); }
async function toggleConnect() {
	if (conectada) { await window.desconectarPlaca(); return; }
	if (E().placa === 'echidna') sendUmbrales();
	await window.conectarPlaca(E().placa);
}
function renderStatus() {
	const s = $('#ev-status'), b = $('#ev-connect'), sel = $('#ev-placa'); if (!s) return;
	s.innerHTML = `<span class="w-2.5 h-2.5 rounded-full ${conectada ? 'bg-secondary animate-pulse' : 'bg-outline-variant'}"></span>${conectada ? 'Conectada · ' + PLACA_LBL[E().placa] : 'Desconectada'}`;
	s.classList.toggle('text-secondary', conectada);
	b.querySelector('span:last-child').textContent = conectada ? 'Desconectar' : 'Conectar placa';
	sel.disabled = conectada; sel.value = E().placa;
}
// El juego (iframe) usa el mismo puerto: la web lo suelta antes y lo recupera después
let reconectar = null;
async function antesDeJugar() {
	try { sessionStorage.removeItem('educraft_placa_auto'); } catch (e) {}
	if (!conectada) { reconectar = null; return; }
	reconectar = E().placa;
	try { sessionStorage.setItem('educraft_placa_auto', E().placa); } catch (e) {}
	await window.desconectarPlaca();
	await new Promise(r => setTimeout(r, 300));
}
function despuesDeJugar() {
	if (!reconectar) return;
	const tipo = reconectar; reconectar = null;
	setTimeout(() => { if (E().placa === 'echidna') sendUmbrales(); window.conectarPlacaAuto(tipo); }, 600);
}

// ══ Sensores ══════════════════════════════════════════════════════════════
const HIST = 110;
const hist = { luz: [], micro: [], acel: [], temp: [] };
const chipOn = {};
const EXCL = [['IZQUIERDA', 'DERECHA'], ['ARRIBA', 'ABAJO'], ['OSCURO', 'LUZ'], ['CALOR', 'FRESCO'], ['INCLINA_IZQ', 'INCLINA_DER', 'INCLINA_DELANTE', 'INCLINA_ATRAS', 'PLANA']];
const MOMENT = ['CENTRO', 'PALMADA', 'AGITAR', 'SL_SUELTA', 'SR_SUELTA'];
let lastMon = null;

const card = (title, key, body) => `
	<div class="bg-surface-container-lowest dark:bg-d-surface-container rounded-xl p-4 shadow-card flex flex-col gap-3">
		<div class="flex items-center justify-between"><h3 class="font-headline font-bold">${title}</h3>${key ? `<span id="ev-val-${key}" class="font-mono text-sm font-bold text-primary dark:text-primary-container">-</span>` : ''}</div>
		${body}
	</div>`;
const chips = (words) => `<div class="flex flex-wrap gap-1">${words.map(w => `<span data-chip="${w}" title="${WORD_DESC[w]}" class="ev-chip px-2.5 py-1 rounded-full text-[11px] font-bold font-mono bg-surface-container dark:bg-d-surface-container-low text-on-surface-variant dark:text-d-on-surface-variant transition">${w}</span>`).join('')}</div>`;
const slider = (key, label, min, max, step) => `
	<label class="block">
		<span class="flex justify-between text-xs font-bold"><span>${label}</span><span id="ev-sl-${key}" class="text-on-surface-variant dark:text-d-on-surface-variant font-normal"></span></span>
		<input data-umbral="${key}" type="range" min="${min}" max="${max}" step="${step}" class="w-full accent-primary" />
	</label>`;
const SL_FMT = {
	joy: v => `distancia al centro: ${v}`, luz: v => `OSCURO por debajo de ${v}`, micro: v => `PALMADA por encima de ${v}`,
	incl: v => `a partir de ${Number(v).toFixed(2)} g`, agitar: v => `fuerza mayor de ${Number(v).toFixed(1)} g`, temp: v => `CALOR por encima de ${Number(v).toFixed(1)} °C`,
};
function renderSensores() {
	const box = $('#ev-sub-sensores');
	if (E().placa !== 'echidna') {
		box.innerHTML = `<div class="bg-surface-container-lowest dark:bg-d-surface-container rounded-xl p-10 shadow-card text-center text-on-surface-variant dark:text-d-on-surface-variant">
			<span class="material-symbols-rounded text-[48px] opacity-40">sensors_off</span>
			<p class="mt-3 max-w-lg mx-auto">Los sensores en directo solo están con la <b>Echidna Black2</b>. Con ${PLACA_LBL[E().placa]}, programa tu placa para que envíe palabras y úsalas en <b>Placa → Juego</b> con el bloque «Cuando la placa envía».</p></div>`;
		return;
	}
	box.innerHTML = `
		<div class="flex flex-wrap items-center gap-3 mb-4">
			<p class="flex-1 min-w-[240px] text-sm text-on-surface-variant dark:text-d-on-surface-variant">Mueve los deslizadores: la línea discontinua es el <b>umbral</b>. Cuando la señal entra en la zona sombreada, la placa envía la palabra (se ilumina en verde).</p>
			<button id="ev-recal" class="px-4 py-2 rounded-full bg-surface-container-high dark:bg-d-surface-container font-bold text-sm text-primary dark:text-primary-container active:scale-95 flex items-center gap-1.5"><span class="material-symbols-rounded text-[18px]">tune</span>Recalibrar luz y micro</button>
			<button id="ev-defaults" class="px-4 py-2 rounded-full bg-surface-container-high dark:bg-d-surface-container font-bold text-sm text-primary dark:text-primary-container active:scale-95 flex items-center gap-1.5"><span class="material-symbols-rounded text-[18px]">restart_alt</span>Valores por defecto</button>
		</div>
		<div class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
			${card('Joystick', 'joy', `<div class="flex gap-4 items-center"><canvas id="ev-pad" width="120" height="120" class="rounded-lg shrink-0"></canvas><div class="space-y-2">${chips(['IZQUIERDA', 'DERECHA'])}${chips(['ARRIBA', 'ABAJO'])}${chips(['CENTRO'])}</div></div>${slider('joy', 'Sensibilidad', 100, 480, 10)}`)}
			${card('Botones', '', `<div class="flex justify-center gap-12 py-3">${['SL', 'SR'].map(b => `<div class="text-center"><div id="ev-btn-${b}" class="w-14 h-14 rounded-full bg-surface-container dark:bg-d-surface-container-low transition shadow-inner"></div><div class="font-bold mt-1">${b}</div></div>`).join('')}</div>${chips(['SL', 'SL_SUELTA', 'SR', 'SR_SUELTA'])}<p class="text-xs text-on-surface-variant dark:text-d-on-surface-variant">Pulsar el joystick equivale a SR.</p>`)}
			${card('Luz', 'luz', `<canvas id="ev-g-luz" height="90" class="w-full rounded-lg"></canvas>${chips(['OSCURO', 'LUZ'])}${slider('luz', 'Umbral oscuro', 10, 1000, 5)}`)}
			${card('Micrófono', 'micro', `<canvas id="ev-g-micro" height="90" class="w-full rounded-lg"></canvas>${chips(['PALMADA'])}${slider('micro', 'Umbral palmada', 20, 1020, 5)}`)}
			${card('Movimiento (acelerómetro)', 'acel', `<canvas id="ev-g-acel" height="90" class="w-full rounded-lg"></canvas>${chips(['INCLINA_IZQ', 'INCLINA_DER', 'INCLINA_DELANTE', 'INCLINA_ATRAS', 'PLANA', 'AGITAR'])}${slider('incl', 'Inclinación', 0.15, 0.95, 0.05)}${slider('agitar', 'Agitar', 1.2, 3, 0.1)}`)}
			${card('Temperatura', 'temp', `<canvas id="ev-g-temp" height="90" class="w-full rounded-lg"></canvas>${chips(['CALOR', 'FRESCO'])}${slider('temp', 'Umbral calor', 10, 45, 0.5)}`)}
		</div>
		<div class="mt-4 bg-surface-container-lowest dark:bg-d-surface-container rounded-xl p-4 shadow-card">
			<h3 class="font-headline font-bold mb-2 flex items-center gap-2"><span class="material-symbols-rounded text-[20px] text-primary">receipt_long</span>Lo que llega de la placa</h3>
			<div class="ev-log max-h-40 overflow-auto"></div>
		</div>`;
	syncSliders(); Object.keys(chipOn).forEach(w => setChip(w, chipOn[w])); drawAll(); log('');
}
function syncSliders() {
	const u = E().umbrales;
	$$('[data-umbral]').forEach(inp => {
		const k = inp.dataset.umbral, v = u[k];
		inp.value = v >= 0 ? v : (Number(inp.min) + Number(inp.max)) / 2;
		const l = $('#ev-sl-' + k); if (l) l.textContent = v >= 0 ? SL_FMT[k](v) : 'automático al conectar';
	});
	drawAll();
}
function setChip(w, on) {
	chipOn[w] = on;
	$$(`[data-chip="${w}"]`).forEach(c => {
		c.style.background = on ? '#06d6a0' : ''; c.style.color = on ? '#fff' : '';
	});
}
function resetChips() { Object.keys(chipOn).forEach(w => setChip(w, false)); }
function lightWord(w) {
	if (MOMENT.includes(w)) {
		if (w === 'CENTRO') ['IZQUIERDA', 'DERECHA', 'ARRIBA', 'ABAJO'].forEach(x => setChip(x, false));
		if (w === 'SL_SUELTA') setChip('SL', false);
		if (w === 'SR_SUELTA') setChip('SR', false);
		setChip(w, true); setTimeout(() => setChip(w, false), 600); return;
	}
	const g = EXCL.find(g => g.includes(w));
	if (g) g.forEach(x => setChip(x, x === w)); else setChip(w, true);
}
function onWord(w) {
	lightWord(w);
	// Destaca las pilas de «Placa → Juego» que reaccionan a esta palabra
	const hits = scripts('entrada').filter(sc => sc.hat && !isCont(sc.hat) && String(sc.hat.v).toUpperCase() === w);
	hits.forEach(sc => { const elx = document.querySelector(`[data-script="${sc.id}"]`); if (elx) { elx.classList.add('ev-flash'); setTimeout(() => elx.classList.remove('ev-flash'), 500); } });
	const acts = hits.flatMap(sc => sc.blocks.filter(b => b.t === 'accion').map(b => (ACTIONS.find(a => a.id === b.v) || {}).label)).filter(Boolean);
	log(logRow('call_received', '#e09f00', w, acts.length ? '→ ' + acts.join(', ') : '(sin bloques)'));
}
function onMonitor(d) {
	lastMon = d;
	const push = (k, v) => { hist[k].push(v); if (hist[k].length > HIST) hist[k].shift(); };
	push('luz', d.luz); push('micro', d.micro); push('acel', [d.ax, d.ay, d.az]); push('temp', d.temp);
	if (current !== 'events' || tab !== 'sensores') return;
	const set = (id, t) => { const x = $('#ev-val-' + id); if (x) x.textContent = t; };
	set('joy', `X ${d.jx}  Y ${d.jy}`); set('luz', d.luz); set('micro', d.micro); set('temp', d.temp.toFixed(1) + ' °C');
	set('acel', `X ${d.ax.toFixed(2)} Y ${d.ay.toFixed(2)} Z ${d.az.toFixed(2)} |${d.g.toFixed(1)}g|`);
	['SL', 'SR'].forEach(b => { const x = $('#ev-btn-' + b); if (x) x.style.background = d[b.toLowerCase()] ? '#06d6a0' : ''; });
	drawAll();
}
function drawGraph(id, data, min, max, thresholds, colors) {
	const c = $('#' + id); if (!c) return;
	const w = c.clientWidth || 300; if (c.width !== w) c.width = w;
	const h = c.height, ctx = c.getContext('2d');
	const dark = document.documentElement.classList.contains('dark');
	ctx.fillStyle = dark ? '#0f1a38' : '#ffffff'; ctx.fillRect(0, 0, w, h);
	ctx.strokeStyle = dark ? '#1d2d5a' : '#e0e6f5'; ctx.lineWidth = 1;
	for (let i = 1; i < 4; i++) { ctx.beginPath(); ctx.moveTo(0, h * i / 4); ctx.lineTo(w, h * i / 4); ctx.stroke(); }
	const Y = v => h - 2 - (Math.min(max, Math.max(min, v)) - min) / (max - min) * (h - 4);
	for (const t of thresholds) {
		if (t.v == null || t.v < min - 1e6) continue;
		const y = Y(t.v);
		ctx.fillStyle = 'rgba(239,71,111,0.10)';
		if (t.above) ctx.fillRect(0, 0, w, y); else ctx.fillRect(0, y, w, h - y);
		ctx.strokeStyle = '#ef476f'; ctx.lineWidth = 2; ctx.setLineDash([6, 4]); ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(w, y); ctx.stroke(); ctx.setLineDash([]);
	}
	const step = w / (HIST - 1);
	const series = data.length && Array.isArray(data[0]) ? data[0].length : 1;
	for (let s = 0; s < series; s++) {
		ctx.strokeStyle = colors[s % colors.length]; ctx.lineWidth = 2; ctx.beginPath();
		data.forEach((p, i) => { const v = Array.isArray(p) ? p[s] : p; const x = w - (data.length - 1 - i) * step; i ? ctx.lineTo(x, Y(v)) : ctx.moveTo(x, Y(v)); });
		ctx.stroke();
	}
}
function drawPad() {
	const c = $('#ev-pad'); if (!c) return;
	const ctx = c.getContext('2d'), s = c.width, k = s / 1023, u = E().umbrales.joy;
	const dark = document.documentElement.classList.contains('dark');
	ctx.fillStyle = dark ? '#0f1a38' : '#fff'; ctx.fillRect(0, 0, s, s);
	ctx.strokeStyle = dark ? '#1d2d5a' : '#e0e6f5'; ctx.beginPath(); ctx.moveTo(s / 2, 0); ctx.lineTo(s / 2, s); ctx.moveTo(0, s / 2); ctx.lineTo(s, s / 2); ctx.stroke();
	ctx.fillStyle = 'rgba(0,93,164,0.10)'; ctx.fillRect(s / 2 - u * k, s / 2 - u * k, u * k * 2, u * k * 2);
	ctx.strokeStyle = 'rgba(0,93,164,0.6)'; ctx.strokeRect(s / 2 - u * k, s / 2 - u * k, u * k * 2, u * k * 2);
	const jx = lastMon ? lastMon.jx : 512, jy = lastMon ? lastMon.jy : 512;
	const out = Math.abs(jx - 512) > u || Math.abs(jy - 512) > u;
	ctx.fillStyle = out ? '#ef476f' : '#005da4'; ctx.beginPath(); ctx.arc(jx * k, s - jy * k, 8, 0, 7); ctx.fill();
}
function drawAll() {
	if (current !== 'events' || tab !== 'sensores' || E().placa !== 'echidna') return;
	const u = E().umbrales;
	drawPad();
	drawGraph('ev-g-luz', hist.luz, 0, 1023, u.luz >= 0 ? [{ v: u.luz, above: false }] : [], ['#005da4']);
	drawGraph('ev-g-micro', hist.micro, 0, 1023, u.micro >= 0 ? [{ v: u.micro, above: true }] : [], ['#005da4']);
	drawGraph('ev-g-acel', hist.acel, -1.5, 1.5, [{ v: u.incl, above: true }, { v: -u.incl, above: false }], ['#ef476f', '#06a77d', '#3a86ff']);
	drawGraph('ev-g-temp', hist.temp, 0, 45, [{ v: u.temp, above: true }], ['#005da4']);
}

// ══ Editor de bloques (Placa → Juego y Juego → Placa) ═════════════════════
const sel = (key, opts, val, cls = '') => `<select data-k="${key}" class="ev-in ${cls} rounded-full border-0 bg-white/95 text-[#1c2e51] text-xs font-bold py-1 pl-2.5 pr-7 focus:ring-2 focus:ring-white/60 max-w-[13rem]">${opts.map(o => `<option value="${o[0]}" ${String(o[0]) === String(val) ? 'selected' : ''}>${o[1]}</option>`).join('')}</select>`;
const txt = (key, val, w = 'w-24', type = 'text', extra = '') => `<input data-k="${key}" type="${type}" ${extra} value="${val ?? ''}" class="ev-in ${w} rounded-full border-0 bg-white/95 text-[#1c2e51] text-xs font-bold py-1 px-2.5 focus:ring-2 focus:ring-white/60" />`;

function catOf(b, isHat) {
	if (isHat) return isCont(b) ? 'cont' : 'evento';
	switch (b.t) {
		case 'accion': return (ACTIONS.find(a => a.id === b.v) || {}).cat || 'mov';
		case 'led': return 'led'; case 'sonido': return 'sonido'; case 'rgb': return 'rgb';
		case 'seq': case 'apagar': case 'esperar': return 'control';
		case 'enviar': return 'texto';
	}
	return 'mov';
}
// HTML interior de un bloque (texto + desplegables)
const invChk = (b) => `<label class="flex items-center gap-1 text-[11px]"><input data-k="inv" type="checkbox" ${b.inv ? 'checked' : ''} class="ev-in rounded text-secondary" />invertir</label>`;
function blockInner(b, isHat) {
	if (isHat) {
		switch (b.t) {
			case 'sensor': {
				const g = groupOf(b.v);
				return `<span class="material-symbols-rounded text-[18px]">bolt</span><span>Cuando ${g.label}</span>${sel('v', g.words.map(w => [w, WORD_TXT[w]]), b.v)}`;
			}
			case 'texto': return `<span class="material-symbols-rounded text-[18px]">bolt</span><span>Cuando la placa envía</span>${txt('v', b.v, 'w-24')}`;
			case 'mover': return `<span class="material-symbols-rounded text-[18px]">directions_walk</span><span>Mover al personaje según</span>${sel('f', FUENTES, b.f || 'ax')}${invChk(b)}`;
			case 'tamano': return `<span class="material-symbols-rounded text-[18px]">open_in_full</span><span>Tamaño del personaje según</span>${sel('f', FUENTES, b.f || 'ay')}${invChk(b)}`;
			case 'moviles': return `<span class="material-symbols-rounded text-[18px]">swap_horiz</span><span>Plataformas móviles según</span>${sel('f', FUENTES, b.f || 'ax')}${invChk(b)}`;
			case 'juego': return `<span class="material-symbols-rounded text-[18px]">bolt</span><span>Cuando el jugador</span>${sel('v', GAME_EVENTS.map(e => [e.id, e.label]), b.v)}`;
		}
	}
	switch (b.t) {
		case 'accion': { const a = ACTIONS.find(x => x.id === b.v) || ACTIONS[0]; return `<span class="material-symbols-rounded text-[18px]">${a.icon}</span><span>${a.label}</span>`; }
		case 'led': return `<span class="material-symbols-rounded text-[18px]">lightbulb</span><span>LED</span>${sel('c', LED_COLORS, b.c)}${sel('m', LED_MODES, b.m || '')}`;
		case 'sonido': return `<span class="material-symbols-rounded text-[18px]">volume_up</span><span>Sonar</span>${sel('v', SOUNDS, b.v)}`;
		case 'rgb': { const c = RGB.find(r => r[0] === b.v) || RGB[0]; return `<span class="w-4 h-4 rounded-full ring-2 ring-white/70" style="background:${c[2]}"></span><span>LED RGB en</span>${sel('v', RGB.map(r => [r[0], r[1]]), b.v)}`; }
		case 'seq': return `<span class="material-symbols-rounded text-[18px]">auto_awesome</span><span>Secuencia</span>${sel('v', SEQS, b.v)}`;
		case 'apagar': return `<span class="material-symbols-rounded text-[18px]">power_settings_new</span><span>Apagar LEDs y sonido</span>`;
		case 'esperar': return `<span class="material-symbols-rounded text-[18px]">hourglass_top</span><span>Esperar</span>${txt('s', b.s ?? 0.5, 'w-14', 'number', 'min="0.1" max="10" step="0.1"')}<span>seg</span>`;
		case 'enviar': return `<span class="material-symbols-rounded text-[18px]">send</span><span>Enviar el texto</span>${txt('v', b.v, 'w-24')}`;
	}
	return '';
}
function blockHtml(b, isHat, attrs = '') {
	const c = CAT[catOf(b, isHat)];
	const shape = isHat ? 'rounded-t-[22px] rounded-b-xl pt-3' : 'rounded-xl';
	return `<div ${attrs} class="ev-block ${isHat ? 'ev-hat' : ''} relative inline-flex flex-wrap items-center gap-2 ${shape} px-3.5 py-2 font-headline font-bold text-sm shadow-[0_3px_0_rgba(0,0,0,0.18)] cursor-grab select-none whitespace-nowrap" style="background:${c.bg};color:${c.fg}">${blockInner(b, isHat)}</div>`;
}
// Paleta: solo lo que tiene sentido en cada pestaña y con la placa elegida
function paletteDefs(kind) {
	const echidna = E().placa === 'echidna';
	if (kind === 'entrada') {
		const cats = [];
		if (echidna) cats.push({ cat: 'evento', items: SENSOR_GROUPS.map(g => ({ hat: true, b: { t: 'sensor', v: g.words[0] } })) });
		else cats.push({ cat: 'evento', items: [{ hat: true, b: { t: 'texto', v: 'A' } }] });
		cats.push({ cat: 'mov', items: ACTIONS.filter(a => a.cat === 'mov').map(a => ({ b: { t: 'accion', v: a.id } })) });
		cats.push({ cat: 'juego', items: ACTIONS.filter(a => a.cat === 'juego').map(a => ({ b: { t: 'accion', v: a.id } })) });
		if (echidna) cats.push({ cat: 'cont', items: [{ hat: true, b: { t: 'mover', f: 'ax', inv: false } }, { hat: true, b: { t: 'tamano', f: 'ay', inv: false } }, { hat: true, b: { t: 'moviles', f: 'ax', inv: false } }] });
		return cats;
	}
	const cats = [{ cat: 'evento', items: [{ hat: true, b: { t: 'juego', v: 'jumped' } }] }];
	if (echidna) {
		cats.push({ cat: 'led', items: [{ b: { t: 'led', c: 'ROJO', m: '' } }, { b: { t: 'led', c: 'VERDE', m: '_ON' } }, { b: { t: 'led', c: 'VERDE', m: '_OFF' } }] });
		cats.push({ cat: 'sonido', items: [{ b: { t: 'sonido', v: 'PITIDO' } }, { b: { t: 'sonido', v: 'PITIDO_LARGO' } }] });
		cats.push({ cat: 'rgb', items: [{ b: { t: 'rgb', v: 'AZUL' } }, { b: { t: 'rgb', v: 'APAGA' } }] });
		cats.push({ cat: 'control', items: [{ b: { t: 'esperar', s: 0.5 } }, { b: { t: 'seq', v: 'CELEBRA' } }, { b: { t: 'apagar' } }] });
	} else {
		cats.push({ cat: 'texto', items: [{ b: { t: 'enviar', v: 'HOLA' } }] });
		cats.push({ cat: 'control', items: [{ b: { t: 'esperar', s: 0.5 } }] });
	}
	return cats;
}
const palCat = { entrada: 'evento', salida: 'evento' };
function renderEditor(kind) {
	const box = $('#ev-sub-' + kind);
	const defs = paletteDefs(kind);
	if (!defs.some(d => d.cat === palCat[kind])) palCat[kind] = defs[0].cat;
	const active = defs.find(d => d.cat === palCat[kind]);
	const help = kind === 'entrada'
		? 'Arrastra un bloque amarillo <b>«Cuando…»</b> y engancha debajo lo que debe hacer el juego.'
		: 'Arrastra <b>«Cuando el jugador…»</b> y engancha debajo lo que hará la placa. Usa <b>Esperar</b> para hacer secuencias.';
	box.innerHTML = `
	<div class="flex flex-col lg:flex-row gap-4 select-none">
		<aside class="lg:w-64 shrink-0 bg-surface-container-low dark:bg-d-surface-container-low rounded-xl p-4 shadow-card">
			<span class="text-[11px] font-bold tracking-widest uppercase text-on-surface-variant dark:text-d-on-surface-variant">Caja de piezas</span>
			<h3 class="font-headline text-xl font-extrabold mb-3">Bloques</h3>
			<div class="flex flex-wrap gap-1.5 mb-4">${defs.map(d => `<button data-palcat="${d.cat}" class="px-3 py-1.5 rounded-full text-xs font-bold flex items-center gap-1.5 transition ${d.cat === active.cat ? 'bg-surface-container-lowest dark:bg-d-surface-container shadow-sm' : 'text-on-surface-variant dark:text-d-on-surface-variant'}"><span class="w-2.5 h-2.5 rounded-full" style="background:${CAT[d.cat].bg}"></span>${CAT[d.cat].label}</button>`).join('')}</div>
			<div class="flex flex-col items-start gap-2.5" id="ev-pal-${kind}">
				${active.items.map((it, i) => blockHtml(it.b, !!it.hat, `data-pal="${i}"`)).join('')}
			</div>
			<p class="text-xs text-on-surface-variant dark:text-d-on-surface-variant mt-4">${help} Para borrar, arrastra un bloque de vuelta aquí.</p>
		</aside>
		<div class="flex-1 min-w-0 flex flex-col gap-4">
		<div class="relative">
			<div class="absolute top-3 left-3 z-10 text-xs font-bold bg-surface-container-low dark:bg-d-surface-container-low rounded-full px-3 py-1.5 text-on-surface-variant dark:text-d-on-surface-variant">${kind === 'entrada' ? 'Placa → Juego' : 'Juego → Placa'} · ${PLACA_LBL[E().placa]}</div>
			<div class="absolute top-3 right-3 z-10 flex gap-1.5">
				<button data-evact="tidy" title="Ordenar" class="w-9 h-9 grid place-items-center rounded-full bg-surface-container-lowest dark:bg-d-surface-container shadow-sm active:scale-95"><span class="material-symbols-rounded text-[18px]">grid_view</span></button>
				<button data-evact="reset" title="Volver a los bloques de ejemplo" class="w-9 h-9 grid place-items-center rounded-full bg-surface-container-lowest dark:bg-d-surface-container shadow-sm active:scale-95"><span class="material-symbols-rounded text-[18px]">restart_alt</span></button>
				<button data-evact="clear" title="Borrar todo" class="w-9 h-9 grid place-items-center rounded-full bg-error-container/20 text-error shadow-sm active:scale-95"><span class="material-symbols-rounded text-[18px]">delete</span></button>
			</div>
			<div id="ev-ws-${kind}" class="ev-ws relative h-[620px] overflow-auto rounded-xl bg-surface-container-lowest dark:bg-d-surface-container shadow-card" style="background-image:radial-gradient(rgba(101,119,157,0.28) 1.2px, transparent 1.2px);background-size:22px 22px">
				<div class="ev-canvas relative" style="width:2200px;height:1200px"></div>
			</div>
		</div>
		<!-- Registro de la placa, debajo del espacio de trabajo -->
		<section class="bg-surface-container-low dark:bg-d-surface-container-low rounded-xl p-4 shadow-card">
			<div class="flex flex-wrap items-baseline gap-x-3 mb-2">
				<h3 class="font-headline text-lg font-extrabold flex items-center gap-2"><span class="material-symbols-rounded text-[20px] text-primary">receipt_long</span>${kind === 'entrada' ? 'Lo que llega de la placa' : 'Lo que se envía a la placa'}</h3>
				<p class="text-xs text-on-surface-variant dark:text-d-on-surface-variant">${kind === 'entrada' ? 'Con la placa conectada, las pilas que reaccionan se iluminan.' : 'Pulsa ▶ en un bloque «Cuando el jugador…» para probarlo en la placa.'}</p>
			</div>
			<div class="ev-log h-36 overflow-auto bg-surface-container-lowest dark:bg-d-surface-container rounded-lg px-3 py-1"></div>
		</section>
		</div>
	</div>`;
	renderWorkspace(kind); log('');
}
function renderWorkspace(kind) {
	const cv = $(`#ev-ws-${kind} .ev-canvas`); if (!cv) return;
	cv.innerHTML = scripts(kind).map(sc => {
		const loose = !sc.hat;
		const play = kind === 'salida' && sc.hat && sc.hat.t === 'juego' ? `<button data-run="${sc.id}" title="Probar en la placa" class="absolute -top-2 -right-2 z-10 w-7 h-7 grid place-items-center rounded-full bg-secondary text-white shadow active:scale-90"><span class="material-symbols-rounded fill text-[16px]">play_arrow</span></button>` : '';
		const warn = (isCont(sc.hat) && sc.blocks.length) ? `<div class="text-[11px] font-bold text-error mt-1">Este bloque funciona solo: los de debajo no hacen nada</div>` : '';
		return `<div data-script="${sc.id}" class="ev-script absolute flex flex-col items-start ${loose ? 'opacity-60' : ''}" style="left:${sc.x}px;top:${sc.y}px">
			${play}
			${sc.hat ? blockHtml(sc.hat, true, `data-bi="-1"`) : `<div class="text-[11px] font-bold text-on-surface-variant mb-1">Sin «Cuando…»: no hace nada</div>`}
			${sc.blocks.map((b, i) => `<div class="ev-row -mt-0.5">${blockHtml(b, false, `data-bi="${i}"`)}</div>`).join('')}
			${warn}
		</div>`;
	}).join('') || `<div class="absolute inset-0 grid place-items-center text-on-surface-variant dark:text-d-on-surface-variant text-sm pointer-events-none" style="width:100%;height:560px"><div class="text-center"><span class="material-symbols-rounded text-[42px] opacity-40">extension</span><p>Arrastra aquí los bloques de la izquierda</p></div></div>`;
}

// ── Arrastrar y soltar ────────────────────────────────────────────────────
let drag = null;
function startDrag(e, kind, payload, srcEl) {
	const r = srcEl.getBoundingClientRect();
	const ghost = srcEl.cloneNode(true);
	ghost.style.cssText += `;position:fixed;left:${r.left}px;top:${r.top}px;z-index:90;pointer-events:none;opacity:.9;transform:rotate(-2deg) scale(1.03);`;
	ghost.classList.add('shadow-ambient');
	document.body.appendChild(ghost);
	drag = { kind, payload, ghost, dx: e.clientX - r.left, dy: e.clientY - r.top };
	e.preventDefault();
}
document.addEventListener('pointerdown', (e) => {
	if (e.button !== 0 || e.target.closest('.ev-in, [data-run]')) return;
	const blk = e.target.closest('.ev-block'); if (!blk) return;
	const ws = e.target.closest('.ev-ws'); const pal = blk.closest('[id^="ev-pal-"]');
	if (pal) {
		const kind = pal.id.replace('ev-pal-', '');
		const defs = paletteDefs(kind).find(d => d.cat === palCat[kind]);
		const it = defs.items[Number(blk.dataset.pal)];
		startDrag(e, kind, { hat: it.hat ? JSON.parse(JSON.stringify(it.b)) : null, blocks: it.hat ? [] : [JSON.parse(JSON.stringify(it.b))] }, blk);
		return;
	}
	if (ws) {
		const kind = ws.id.replace('ev-ws-', '');
		const scEl = blk.closest('[data-script]'); const sc = scripts(kind).find(s => s.id === scEl.dataset.script);
		const bi = Number(blk.dataset.bi);
		let payload, srcEl;
		if (bi < 0) {   // el «Cuando…» arrastra toda la pila
			payload = { move: sc }; srcEl = scEl;
			startDrag(e, kind, payload, srcEl);
			scEl.style.visibility = 'hidden';   // solo se ve la copia que se arrastra
			return;
		} else {        // un bloque arrastra también los de debajo
			const moved = sc.blocks.splice(bi);
			if (!sc.hat && !sc.blocks.length) scripts(kind).splice(scripts(kind).indexOf(sc), 1);
			payload = { hat: null, blocks: moved };
			// fantasma con el bloque y los que tiene debajo
			const r = blk.getBoundingClientRect();
			const tmp = document.createElement('div'); tmp.className = 'flex flex-col items-start';
			[...scEl.querySelectorAll(':scope > .ev-row')].slice(bi).forEach(n => tmp.appendChild(n.cloneNode(true)));
			tmp.style.cssText = `position:fixed;left:${r.left}px;top:${r.top}px;width:max-content`;
			document.body.appendChild(tmp);
			startDrag(e, kind, payload, tmp); tmp.remove(); renderWorkspace(kind); return;
		}
		startDrag(e, kind, payload, srcEl);
	}
});
document.addEventListener('pointermove', (e) => {
	if (!drag) return;
	drag.ghost.style.left = (e.clientX - drag.dx) + 'px'; drag.ghost.style.top = (e.clientY - drag.dy) + 'px';
});
document.addEventListener('pointerup', (e) => {
	if (!drag) return;
	const d = drag; drag = null; d.ghost.remove();
	const list = scripts(d.kind);
	const ws = $('#ev-ws-' + d.kind);
	const wr = ws.getBoundingClientRect();
	const overWs = e.clientX >= wr.left && e.clientX <= wr.right && e.clientY >= wr.top && e.clientY <= wr.bottom;
	if (!overWs) {   // fuera del espacio de trabajo = borrar
		if (d.payload.move) list.splice(list.indexOf(d.payload.move), 1);
		saveStore(); renderWorkspace(d.kind); return;
	}
	const x = Math.max(0, Math.round(e.clientX - d.dx - wr.left + ws.scrollLeft));
	const y = Math.max(0, Math.round(e.clientY - d.dy - wr.top + ws.scrollTop));
	if (d.payload.move) { d.payload.move.x = x; d.payload.move.y = y; saveStore(); renderWorkspace(d.kind); return; }
	// ¿Encaja debajo de alguna pila? (cerca de su último bloque)
	if (!d.payload.hat) {
		let best = null, bestD = 60;
		for (const sc of list) {
			if (isCont(sc.hat)) continue;
			const el = ws.querySelector(`[data-script="${sc.id}"]`); if (!el) continue;
			const bx = sc.x, by = sc.y + el.offsetHeight;
			const dist = Math.hypot(x - bx, y - by);
			if (dist < bestD) { best = sc; bestD = dist; }
		}
		if (best) { best.blocks.push(...d.payload.blocks); saveStore(); renderWorkspace(d.kind); return; }
	}
	list.push(S(x, y, d.payload.hat, d.payload.blocks));
	saveStore(); renderWorkspace(d.kind);
});
// Cambios en desplegables / casillas de los bloques
document.addEventListener('change', (e) => {
	const inp = e.target.closest('.ev-in'); if (!inp) return;
	const ws = inp.closest('.ev-ws'); if (!ws) return;
	const kind = ws.id.replace('ev-ws-', '');
	const sc = scripts(kind).find(s => s.id === inp.closest('[data-script]').dataset.script);
	const bi = Number(inp.closest('.ev-block').dataset.bi);
	const b = bi < 0 ? sc.hat : sc.blocks[bi];
	b[inp.dataset.k] = inp.type === 'checkbox' ? inp.checked : inp.type === 'number' ? Number(inp.value) : inp.value;
	saveStore();
	if (b.t === 'rgb' || b.t === 'sensor') renderWorkspace(kind);
});
// Ordena las pilas en columnas según el ancho visible y el alto real de cada una
function tidy(kind) {
	const ws = $('#ev-ws-' + kind);
	const cols = Math.max(1, Math.floor((ws.clientWidth - 30) / 390));
	const colY = Array(cols).fill(60);
	for (const sc of scripts(kind)) {
		const elx = ws.querySelector(`[data-script="${sc.id}"]`);
		const h = (elx ? elx.offsetHeight : 100) + 30;
		const c = colY.indexOf(Math.min(...colY));   // la columna más baja
		sc.x = 30 + c * 390; sc.y = colY[c]; colY[c] += h;
	}
	saveStore(); renderWorkspace(kind);
}
async function runScript(id) {
	const sc = scripts('salida').find(s => s.id === id); if (!sc) return;
	if (!conectada) { toast('Conecta la placa para probar'); return; }
	for (const b of sc.blocks) {
		const c = cmdOf(b); if (!c) continue;
		if (b.t === 'esperar') { await new Promise(r => setTimeout(r, Math.min(10, Number(b.s) || 0.5) * 1000)); continue; }
		await window.enviarAPlaca(c);
		log(logRow('call_made', '#3a86ff', c, '(prueba)'));
	}
}

// ══ Ayuda ═════════════════════════════════════════════════════════════════
const BOARD_PARTS = [
	['Joystick', 'A0 (X), A1 (Y)', 12, 49, 'sensor', 'L'], ['Pulsar joystick', '= SR (D2)', 14, 62, 'sensor', 'L'], ['Zumbador', 'D10', 13, 82, 'act', 'L'],
	['Volumen', 'rueda del sonido', 36, 27, 'act', 'L'], ['Pines I/O', 'A2, D4, D7, D8', 11, 13, 'conn', 'L'], ['LED RGB', 'D9, D5, D6', 49, 17, 'act', 'L'],
	['LED rojo', 'D13', 49, 28, 'act', 'L'], ['LED naranja', 'D12', 49, 37, 'act', 'L'], ['LED verde', 'D11', 49, 46, 'act', 'L'],
	['Entradas MkMk', 'A0 A1 A2 A3 A6 A7 D2 D3', 47, 93, 'mode', 'L'], ['USB-C', 'conexión al PC', 71, 3, 'conn', 'R'], ['Selector modo', 'Sensores / MkMk', 81, 5, 'mode', 'R'],
	['Sensor de luz (LDR)', 'A3', 92, 11, 'sensor', 'R'], ['Pulsador SR', 'D2', 88, 30, 'sensor', 'R'], ['Pulsador SL', 'D3', 80, 55, 'sensor', 'R'],
	['Acelerómetro', 'I2C (A4, A5)', 50, 56, 'sensor', 'R'], ['Micrófono', 'A7', 49, 66, 'sensor', 'R'], ['Temperatura', 'A6', 67, 69, 'sensor', 'R'],
];
const PCOL = { sensor: '#5fa83a', act: '#f07c1e', conn: '#1b7f9a', mode: '#d9a400' };
function boardSvg() {
	const W = 980, H = 520, bx = 300, by = 70, bw = 380, bh = 300, P = (x, y) => [bx + x / 100 * bw, by + y / 100 * bh];
	const lab = (side) => {
		const ps = BOARD_PARTS.filter(p => p[5] === side).sort((a, b) => a[3] - b[3]);
		const step = (H - 20) / ps.length;
		return ps.map((p, i) => {
			const y = 10 + step * (i + 0.5), x = side === 'L' ? bx - 260 : bx + bw + 40, [tx, ty] = P(p[2], p[3]), c = PCOL[p[4]];
			const sx = side === 'L' ? x + 220 : x;
			return `<line x1="${sx}" y1="${y}" x2="${tx}" y2="${ty}" stroke="${c}" stroke-width="1.5"/><circle cx="${tx}" cy="${ty}" r="3.5" fill="${c}"/>
				<rect x="${x}" y="${y - 17}" width="220" height="34" rx="8" fill="#fff" stroke="${c}" stroke-width="2"/>
				<text x="${x + 9}" y="${y - 2}" font-size="12" font-weight="700" fill="#1c2e51">${p[0]}</text><text x="${x + 9}" y="${y + 12}" font-size="11" fill="${c}">${p[1]}</text>`;
		}).join('');
	};
	const [jx, jy] = P(12, 49), [zx, zy] = P(13, 82), [rx, ry] = P(49, 28), [ox, oy] = P(49, 37), [gx, gy] = P(49, 46), [cx, cy] = P(49, 17);
	const pins = ['A0', 'A1', 'A2', 'A3', 'A6', 'A7', 'D2', 'D3'].map((t, i) => { const [x, y] = P(27 + i * 5.8, 93); return `<circle cx="${x}" cy="${y}" r="8" fill="#c9ccd2"/><circle cx="${x}" cy="${y}" r="4" fill="#22252b"/><text x="${x}" y="${y - 12}" font-size="9" fill="#fff" text-anchor="middle">${t}</text>`; }).join('');
	const btn = (x, y) => { const [a, b] = P(x, y); return `<rect x="${a - 18}" y="${b - 18}" width="36" height="36" fill="#d7d9de"/><circle cx="${a}" cy="${b}" r="11" fill="#222"/>`; };
	return `<svg viewBox="0 0 ${W} ${H}" class="w-full h-auto" font-family="Be Vietnam Pro, sans-serif">
		<rect x="${bx}" y="${by}" width="${bw}" height="${bh}" rx="26" fill="#22252b" stroke="#3a3f48" stroke-width="3"/>
		<circle cx="${jx}" cy="${jy}" r="42" fill="#111"/><circle cx="${jx}" cy="${jy}" r="30" fill="#2c2c2c" stroke="#444" stroke-width="2"/>
		<circle cx="${zx}" cy="${zy}" r="25" fill="#111"/><circle cx="${zx}" cy="${zy}" r="5" fill="#e8d23a"/>
		<circle cx="${cx}" cy="${cy}" r="9" fill="#fff"/><circle cx="${rx}" cy="${ry}" r="11" fill="#e0322e"/><circle cx="${ox}" cy="${oy}" r="11" fill="#f2d10f"/><circle cx="${gx}" cy="${gy}" r="11" fill="#33b54a"/>
		${btn(88, 30)}${btn(80, 55)}${pins}
		<text x="${bx + bw * 0.7}" y="${by + bh * 0.86}" font-size="13" fill="rgba(255,255,255,.8)">EchidnaBlack2</text>
		${lab('L')}${lab('R')}
	</svg>`;
}
function openHelp() {
	const tbl = (head, rows) => `<table class="w-full text-sm"><thead><tr>${head.map(h => `<th class="text-left font-bold text-primary dark:text-primary-container bg-surface-container-low dark:bg-d-surface-container-low px-3 py-2">${h}</th>`).join('')}</tr></thead>
		<tbody>${rows.map((r, i) => `<tr class="${i % 2 ? 'bg-surface-container-low/50 dark:bg-d-surface-container-low/40' : ''}">${r.map((c, j) => `<td class="px-3 py-1.5 ${j === 0 ? 'font-mono font-bold text-primary dark:text-primary-container' : ''}">${c}</td>`).join('')}</tr>`).join('')}</tbody></table>`;
	const sec = (t, body) => `<section class="bg-surface-container-lowest dark:bg-d-surface-container rounded-xl p-5 shadow-card"><h3 class="font-headline text-lg font-bold text-primary dark:text-primary-container mb-3">${t}</h3>${body}</section>`;
	const cmdRows = [
		...LED_COLORS.flatMap(([c, l]) => LED_MODES.map(([m, ml]) => ['LED_' + c + m, 'LED ' + l, ml])),
		...SOUNDS.map(([v, l]) => [v, 'Sonido', l]),
		...RGB.map(([v, l]) => ['RGB_' + v, 'LED RGB', l]),
		...SEQS.map(([v, l]) => [v, 'Secuencia', l]), ['APAGA_TODO', 'Control', 'apaga LEDs y sonido'], ['WAIT 0.5', 'Control', 'bloque «Esperar» (segundos)'],
	];
	const m = el(`<div id="ev-help-modal" class="fixed inset-0 z-[80] bg-[#0b1430]/60 backdrop-blur-sm p-4 sm:p-8">
		<div class="h-full max-w-6xl mx-auto bg-surface dark:bg-d-surface rounded-xl shadow-ambient flex flex-col overflow-hidden">
			<div class="flex items-center justify-between px-6 py-4 bg-surface-container-low dark:bg-d-surface-container-low">
				<h2 class="font-headline text-2xl font-extrabold">Ayuda · placa y eventos</h2>
				<button id="ev-help-close" class="bg-gradient-to-br from-primary to-primary-container text-on-primary font-bold px-5 py-2.5 rounded-full flex items-center gap-1.5 active:scale-95"><span class="material-symbols-rounded text-[20px]">close</span>Cerrar</button>
			</div>
			<div class="flex-1 overflow-auto p-6 space-y-5">
				${sec('1. La placa Echidna Black2', `<div class="flex flex-wrap gap-4 text-xs font-bold mb-2">${[['Sensores (entradas)', 'sensor'], ['Actuadores (salidas)', 'act'], ['Conexiones', 'conn'], ['Modo MkMk', 'mode']].map(([t, k]) => `<span class="flex items-center gap-1.5"><span class="w-3 h-3 rounded-sm" style="background:${PCOL[k]}"></span>${t}</span>`).join('')}</div>${boardSvg()}<p class="text-xs text-on-surface-variant dark:text-d-on-surface-variant mt-2">Pon el selector en «Sensores» (testigo rojo apagado) para usar joystick, luz, micrófono, temperatura y acelerómetro. La Echidna no se programa: usa su firmware de fábrica.</p>`)}
				${sec('2. Lo que la placa envía al juego (bloques «Cuando…»)', tbl(['Palabra', 'Sensor', 'Cuándo se envía'], SENSOR_GROUPS.flatMap(g => g.words.map(w => [w, g.label, WORD_DESC[w]]))))}
				${sec('3. Lo que el juego hace (bloques de Placa → Juego)', tbl(['Bloque', 'Qué pasa en el juego'], ACTIONS.map(a => [a.label, ACTION_DESC[a.id]])))}
				${sec('4. Lo que el juego manda a la placa (bloques de Juego → Placa)', tbl(['Comando', 'Componente', 'Qué hace'], cmdRows))}
				${sec('5. Bloques continuos (verdes)', `<p class="text-sm">Funcionan solos, sin engancharlos a nada, mientras se juega con la placa conectada.</p>
					<ul class="text-sm list-disc pl-5 mt-2 space-y-1"><li><b>«Mover al personaje según…»</b>: el personaje anda a la izquierda o a la derecha según el sensor; cuanto más inclinas (o mueves el joystick), más rápido. En reposo se para.</li>
					<li><b>«Tamaño del personaje según…»</b>: el sensor cambia el tamaño poco a poco, de la mitad (×½) en un extremo al doble (×2) en el otro; en reposo, tamaño normal. Al crecer salta más alto y anda algo más despacio.</li>
					<li><b>«Plataformas móviles según…»</b>: las plataformas móviles dejan de ir y volver solas. Inclina (o mueve el joystick) hacia un lado y avanzan hacia un extremo (A→B); hacia el otro, vuelven. Cuanto más inclinas, más rápido. En reposo se quedan quietas. Sin placa conectada siguen yendo y volviendo.</li>
					<li><b>«Invertir»</b> cambia el sentido.</li></ul>`)}
				${sec('6. micro:bit y Arduino', `<p class="text-sm">Programa tu placa para que envíe una palabra por el puerto serie y úsala en <b>«Cuando la placa envía…»</b>.<br>MakeCode: <code>serial → write line "PALABRA"</code> · MicroPython: <code>print("PALABRA")</code> · Arduino: <code>Serial.begin(9600); Serial.println("PALABRA");</code><br>Para recibir del juego usa el bloque <b>«Enviar el texto»</b>: llega una línea de texto.</p>`)}
			</div>
		</div></div>`);
	document.body.appendChild(m);
	const close = () => { m.remove(); document.removeEventListener('keydown', esc); };
	const esc = (e) => { if (e.key === 'Escape') close(); };
	document.addEventListener('keydown', esc);
	m.querySelector('#ev-help-close').addEventListener('click', close);
}

// ══ Render y eventos de la vista ══════════════════════════════════════════
function setTab(t) {
	tab = t;
	$$('#ev-subtabs [data-evtab]').forEach(b => {
		const on = b.dataset.evtab === t;
		b.classList.toggle('bg-surface-container-lowest', on); b.classList.toggle('dark:bg-d-surface-container', on);
		b.classList.toggle('text-primary', on); b.classList.toggle('dark:text-primary-container', on); b.classList.toggle('shadow-sm', on);
		b.classList.toggle('text-on-surface-variant', !on); b.classList.toggle('dark:text-d-on-surface-variant', !on);
	});
	['sensores', 'entrada', 'salida'].forEach(k => $('#ev-sub-' + k).classList.toggle('hidden', k !== t));
	if (t === 'sensores') renderSensores(); else renderEditor(t);
}
function render() { ensureState(); renderStatus(); setTab(tab); }

document.addEventListener('click', (e) => {
	const t = e.target;
	const evtab = t.closest('[data-evtab]'); if (evtab) { setTab(evtab.dataset.evtab); return; }
	if (t.closest('#ev-connect')) { toggleConnect(); return; }
	if (t.closest('#ev-help')) { openHelp(); return; }
	if (t.closest('#ev-recal')) { if (conectada) window.placaCalibrar(); else toast('Conecta la Echidna para calibrar'); return; }
	if (t.closest('#ev-defaults')) { E().umbrales = Object.assign({}, UMBRALES_DEF); saveStore(); syncSliders(); sendUmbrales(); if (conectada) window.placaCalibrar(); return; }
	const pc = t.closest('[data-palcat]'); if (pc) { const kind = tab; palCat[kind] = pc.dataset.palcat; renderEditor(kind); return; }
	const run = t.closest('[data-run]'); if (run) { runScript(run.dataset.run); return; }
	const act = t.closest('[data-evact]');
	if (act) {
		const kind = tab, a = act.dataset.evact;
		if (a === 'tidy') tidy(kind);
		if (a === 'clear' && confirm('¿Borrar todos los bloques de esta pestaña?')) { E().porPlaca[E().placa][kind] = []; saveStore(); renderWorkspace(kind); }
		if (a === 'reset' && confirm('¿Volver a los bloques de ejemplo? Se pierden los de esta pestaña.')) { E().porPlaca[E().placa][kind] = defaultScripts(E().placa)[kind]; saveStore(); renderWorkspace(kind); }
	}
});
document.addEventListener('change', (e) => {
	if (e.target.id === 'ev-placa') { E().placa = e.target.value; saveStore(); render(); }
});
document.addEventListener('input', (e) => {
	const k = e.target.dataset && e.target.dataset.umbral; if (!k) return;
	E().umbrales[k] = Number(e.target.value); saveStore(); syncSliders(); sendUmbrales();
});
// Estilo del destello de pilas
document.head.appendChild(el(`<style>.ev-flash .ev-block{filter:brightness(1.25) drop-shadow(0 0 8px #06d6a0)} .ev-block select{background-position:right .3rem center}</style>`));

window.Eventos = { render, toGodot, fromGodot, antesDeJugar, despuesDeJugar };
ensureState();
})();
