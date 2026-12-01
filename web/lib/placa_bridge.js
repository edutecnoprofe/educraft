// ─────────────────────────────────────────────────────────────────────────────
// Puente WebSerial para EduCraft: Echidna Black2 (Firmata), micro:bit y
// cualquier placa que envíe texto por el puerto serie.
//
// API para Godot (JavaScriptBridge):
//   window.conectarPlaca(tipo)   tipo: "echidna" | "microbit" | "texto"
//   window.enviarAPlaca(texto)
//   window.desconectarPlaca()
//   window._godot_placa_cb(msg)  lo define Godot. Mensajes:
//       "STATE:CONNECTED" | "STATE:DISCONNECTED"
//       "RX:<PALABRA>"       palabra recibida (o generada por un sensor)
//       "ERR:<texto>"        error para el log
//       "INFO:<texto>"       aviso para el log
//       "MON:<json>"         lecturas de sensores (solo Echidna)
// ─────────────────────────────────────────────────────────────────────────────
(function () {
	'use strict';

	// ── Configuración de placas ─────────────────────────────────────────────
	const PLACAS = {
		echidna:  { baud: 57600,  filtros: [{ usbVendorId: 0x1a86 }] },   // CH340
		microbit: { baud: 115200, filtros: [{ usbVendorId: 0x0d28 }] },   // DAPLink
		texto:    { baud: 9600,   filtros: [] },                           // Arduino u otra
	};

	// Pines de la EchidnaBlack2 (manual EchidnaBlack2 + pruebas con la placa)
	const PIN = {
		JOY_X: 0, JOY_Y: 1, LUZ: 3, TEMP: 6, MICRO: 7,   // analógicos (A0..A7)
		SR: 2, SL: 3,                                      // digitales
		LED_ROJO: 13, LED_NARANJA: 12, LED_VERDE: 11,
		ZUMBADOR: 10, RGB_R: 9, RGB_G: 5, RGB_B: 6,
	};
	const ACEL_I2C = 0x18;   // LIS3DH

	// Comandos que la Echidna entiende (juego → placa)
	const LEDS = { ROJO: PIN.LED_ROJO, NARANJA: PIN.LED_NARANJA, VERDE: PIN.LED_VERDE };
	const COLORES = {
		ROJO: [255, 0, 0], NARANJA: [255, 80, 0], AMARILLO: [255, 180, 0], VERDE: [0, 255, 0],
		CIAN: [0, 255, 255], AZUL: [0, 0, 255], MAGENTA: [255, 0, 255], BLANCO: [255, 255, 255],
	};
	const COMANDOS = {
		PITIDO:        () => pulso(PIN.ZUMBADOR, 150),
		PITIDO_LARGO:  () => pulso(PIN.ZUMBADOR, 600),
		ZUMBADOR_ON:   () => digital(PIN.ZUMBADOR, true),
		ZUMBADOR_OFF:  () => digital(PIN.ZUMBADOR, false),
		RGB_APAGA:     () => rgb(0, 0, 0),
		APAGA_TODO:    () => apagarTodo(),
		CELEBRA:       () => secuencia([[PIN.LED_VERDE, 1, PIN.ZUMBADOR, 1], 120, [PIN.LED_VERDE, 0, PIN.ZUMBADOR, 0], 120,
		                                [PIN.LED_VERDE, 1, PIN.ZUMBADOR, 1], 120, [PIN.LED_VERDE, 0, PIN.ZUMBADOR, 0], 120,
		                                [PIN.LED_VERDE, 1, PIN.ZUMBADOR, 1], 300, [PIN.LED_VERDE, 0, PIN.ZUMBADOR, 0]]),
		ALARMA:        () => secuencia([[PIN.LED_ROJO, 1, PIN.ZUMBADOR, 1], 250, [PIN.LED_ROJO, 0, PIN.ZUMBADOR, 0], 150,
		                                [PIN.LED_ROJO, 1, PIN.ZUMBADOR, 1], 250, [PIN.LED_ROJO, 0, PIN.ZUMBADOR, 0], 150,
		                                [PIN.LED_ROJO, 1, PIN.ZUMBADOR, 1], 250, [PIN.LED_ROJO, 0, PIN.ZUMBADOR, 0]]),
		SEMAFORO:      () => secuencia([[PIN.LED_VERDE, 1], 600, [PIN.LED_VERDE, 0, PIN.LED_NARANJA, 1], 600,
		                                [PIN.LED_NARANJA, 0, PIN.LED_ROJO, 1], 600, [PIN.LED_ROJO, 0]]),
	};
	for (const [n, pin] of Object.entries(LEDS)) {
		COMANDOS['LED_' + n] = () => pulso(pin, 400);
		COMANDOS['LED_' + n + '_ON'] = () => digital(pin, true);
		COMANDOS['LED_' + n + '_OFF'] = () => digital(pin, false);
	}
	for (const [n, c] of Object.entries(COLORES)) COMANDOS['RGB_' + n] = () => rgb(...c);

	// Umbrales de los sensores (Godot los cambia con placaUmbrales). null = calibrar al conectar
	const UMBRAL_DEF = { joy: 300, luz: null, micro: null, incl: 0.45, agitar: 1.8, temp: 30 };
	let umbral = Object.assign({}, UMBRAL_DEF);
	window.placaUmbrales = function (json) {
		try {
			const u = typeof json === 'string' ? JSON.parse(json) : json;
			for (const k of Object.keys(UMBRAL_DEF)) if (k in u) umbral[k] = (u[k] === null || u[k] < 0) ? UMBRAL_DEF[k] : +u[k];
		} catch (e) { cb('ERR:Umbrales no válidos'); }
	};
	// Recalibra luz y micrófono con las lecturas actuales (placa en reposo, sin ruido)
	window.placaCalibrar = function () {
		if (!st.base) return;
		umbral.luz = Math.max(20, Math.round(st.analog[PIN.LUZ] * 0.5));
		umbral.micro = Math.min(1000, st.analog[PIN.MICRO] + 150);
		cb('CAL:' + JSON.stringify(umbral));
	};

	const st = {
		tipo: null, port: null, reader: null, writer: null, leyendo: false,
		// Firmata
		version: null, analog: new Array(8).fill(0), puertos: [0, 0],
		acel: { x: 0, y: 0, z: 0 }, base: null, prev: {}, monTimer: null,
		ultPalmada: 0, timers: {},
	};

	function cb(msg) { if (window._godot_placa_cb) window._godot_placa_cb(msg); }
	function rx(palabra) { cb('RX:' + palabra); }
	function wait(ms) { return new Promise(r => setTimeout(r, ms)); }

	// ── Conexión ────────────────────────────────────────────────────────────
	// Conecta sin preguntar a un puerto que el usuario ya autorizó en esta web
	// (navigator.serial.getPorts). Lo usa el juego cuando lo lanza el Creator Hub.
	window.conectarPlacaAuto = async function (tipo) {
		if (!('serial' in navigator)) return false;
		const cfg = PLACAS[tipo] || PLACAS.texto;
		const ports = await navigator.serial.getPorts();
		const vids = cfg.filtros.map(f => f.usbVendorId);
		const port = ports.find(p => !vids.length || vids.includes(p.getInfo().usbVendorId)) || ports[0];
		if (!port) { cb('INFO:No hay ninguna placa autorizada todavía. Pulsa «Conectar placa».'); return false; }
		await window.conectarPlaca(tipo, port);
		return true;
	};

	window.conectarPlaca = async function (tipo, portElegido) {
		if (!('serial' in navigator)) {
			cb('ERR:Este navegador no tiene WebSerial. Usa Chrome, Edge o Chromium.');
			return;
		}
		if (st.port) await window.desconectarPlaca();
		const cfg = PLACAS[tipo] || PLACAS.texto;
		let port = portElegido;
		if (!port) try {
			port = await navigator.serial.requestPort({ filters: cfg.filtros });
		} catch (e) {
			console.warn('requestPort', e);
			if (e.name === 'NotFoundError') {
				if (/Electron/i.test(navigator.userAgent))
					cb('ERR:Este navegador no muestra la lista de puertos. Abre la página en Google Chrome o Edge.');
				else
					cb('ERR:No se eligió ningún puerto. Si la lista salía vacía: revisa el cable USB-C (que sea de datos) y cierra EchidnaML.');
				return;
			}
			// El navegador exige un clic "real" en la página: ofrecemos un botón HTML
			cb('INFO:Pulsa el botón azul "Elegir puerto de la placa" que ha aparecido arriba.');
			botonRespaldo(tipo);
			return;
		}
		ocultarBoton();
		window.placaTipo = tipo;
		try {
			await port.open({ baudRate: cfg.baud });
		} catch (e) {
			cb('ERR:No se pudo abrir el puerto: ' + (e.message || e) +
				' (¿está abierto en EchidnaML u otra pestaña? En Linux: grupo dialout)');
			return;
		}
		Object.assign(st, { tipo, port, leyendo: true, version: null, base: null, prev: {} });
		st.writer = port.writable.getWriter();
		st.reader = port.readable.getReader();
		if (tipo === 'echidna') {
			bucleLectura(procesarFirmata);
			await iniciarFirmata();
		} else {
			bucleLectura(crearLectorTexto());
			cb('STATE:CONNECTED');
		}
	};

	// Botón HTML de respaldo: requestPort() necesita un gesto del usuario en el DOM
	let boton = null;
	function botonRespaldo(tipo) {
		if (!boton) {
			boton = document.createElement('button');
			boton.textContent = '🔌 Elegir puerto de la placa';
			boton.style.cssText = 'position:fixed;top:12px;left:50%;transform:translateX(-50%);z-index:1000;' +
				'padding:12px 22px;font:700 16px sans-serif;color:#fff;background:#005da4;border:0;' +
				'border-radius:12px;box-shadow:0 4px 16px rgba(0,0,0,.25);cursor:pointer';
			document.body.appendChild(boton);
		}
		boton.onclick = () => window.conectarPlaca(tipo);
		boton.style.display = 'block';
	}
	function ocultarBoton() { if (boton) boton.style.display = 'none'; }

	window.desconectarPlaca = async function () {
		if (!st.port) { cb('STATE:DISCONNECTED'); return; }
		try { if (st.tipo === 'echidna') await apagarTodo(); } catch (e) {}
		st.leyendo = false;
		clearInterval(st.monTimer);
		try { await st.reader.cancel(); } catch (e) {}
		try { st.reader.releaseLock(); } catch (e) {}
		try { st.writer.releaseLock(); } catch (e) {}
		try { await st.port.close(); } catch (e) {}
		st.port = null; st.reader = null; st.writer = null;
		cb('STATE:DISCONNECTED');
	};

	window.enviarAPlaca = async function (texto) {
		if (!st.writer) return;
		const palabra = String(texto).trim().toUpperCase();
		if (st.tipo === 'echidna') {
			const fn = COMANDOS[palabra];
			if (fn) await fn();
			else cb('INFO:"' + palabra + '" no es un comando de la Echidna. Usa: ' + Object.keys(COMANDOS).join(', '));
			return;
		}
		await escribir(new TextEncoder().encode(texto + '\n'));
	};

	async function escribir(bytes) {
		try { await st.writer.write(bytes instanceof Uint8Array ? bytes : new Uint8Array(bytes)); }
		catch (e) { cb('ERR:' + (e.message || e)); }
	}

	async function bucleLectura(procesar) {
		try {
			while (st.leyendo) {
				const { value, done } = await st.reader.read();
				if (done) break;
				if (value) procesar(value);
			}
		} catch (e) {
			if (st.leyendo) cb('ERR:Se perdió la conexión con la placa (' + (e.message || e) + ')');
		} finally {
			if (st.leyendo) {           // desconexión física, no pedida
				st.leyendo = false;
				clearInterval(st.monTimer);
				try { st.reader.releaseLock(); } catch (e) {}
				try { st.writer.releaseLock(); } catch (e) {}
				try { await st.port.close(); } catch (e) {}
				st.port = null; st.writer = null;
				cb('STATE:DISCONNECTED');
			}
		}
	}

	// ── Modo texto (micro:bit / Arduino) ────────────────────────────────────
	function crearLectorTexto() {
		const dec = new TextDecoder();
		let buf = '', timer = null;
		const flush = () => { const l = buf.trim(); buf = ''; timer = null; if (l) rx(l); };
		return function (bytes) {
			buf += dec.decode(bytes, { stream: true });
			let i;
			while ((i = buf.search(/[\r\n]/)) >= 0) {
				const l = buf.slice(0, i).trim();
				buf = buf.slice(i + 1);
				if (l) rx(l);
			}
			// serial.write_string() no añade \n → vaciar tras 50 ms de silencio
			if (buf.trim()) { clearTimeout(timer); timer = setTimeout(flush, 50); }
		};
	}

	// ── Firmata (Echidna) ───────────────────────────────────────────────────
	const fp = { cmd: null, need: 0, data: [], sysex: false, sx: [] };

	function procesarFirmata(bytes) {
		for (const b of bytes) {
			if (fp.sysex) {
				if (b === 0xF7) { fp.sysex = false; sysex(fp.sx); }
				else fp.sx.push(b);
				continue;
			}
			if (b === 0xF0) { fp.sysex = true; fp.sx = []; continue; }
			if (b & 0x80) {
				fp.cmd = b; fp.data = [];
				const t = b & 0xF0;
				fp.need = (t === 0xE0 || t === 0x90 || b === 0xF9) ? 2 : 0;
				continue;
			}
			if (fp.cmd === null || fp.need === 0) continue;
			fp.data.push(b);
			if (fp.data.length < fp.need) continue;
			const v = fp.data[0] | (fp.data[1] << 7);
			const t = fp.cmd & 0xF0;
			if (t === 0xE0) st.analog[fp.cmd & 0x0F] = v;
			else if (t === 0x90) st.puertos[fp.cmd & 0x0F] = v;
			else if (fp.cmd === 0xF9) st.version = fp.data[0] + '.' + fp.data[1];
			fp.data = [];   // mensajes analógicos/digitales se repiten con el mismo comando
			if (fp.cmd === 0xF9) fp.cmd = null;
		}
	}

	function sysex(d) {
		if (d[0] === 0x77 && d.length >= 17) {          // respuesta I2C
			const v = [];
			for (let i = 5; i + 1 < d.length; i += 2) v.push(d[i] | (d[i + 1] << 7));
			const eje = (lo, hi) => { let r = (hi << 8) | lo; if (r & 0x8000) r -= 0x10000; return r / 16384; };   // g
			st.acel = { x: eje(v[0], v[1]), y: eje(v[2], v[3]), z: eje(v[4], v[5]) };
		} else if (d[0] === 0x79 && !st.version) {
			st.version = d[1] + '.' + d[2];
		}
	}

	async function iniciarFirmata() {
		cb('INFO:Esperando a la Echidna (se reinicia al conectar)...');
		// La placa se reinicia al abrir el puerto; StandardFirmata anuncia su versión al arrancar
		for (let i = 0; i < 40 && !st.version; i++) {
			if (i === 15 || i === 30) await escribir([0xF9]);
			await wait(100);
		}
		if (!st.version) {
			cb('ERR:La placa no responde con Firmata. ¿Tiene cargado StandardFirmata? (manual EchidnaML, apartado 6)');
			await window.desconectarPlaca();
			return;
		}
		const m = [];
		m.push(0xF0, 0x7A, 20, 0, 0xF7);                                 // muestreo cada 20 ms
		for (const p of [PIN.SR, PIN.SL]) m.push(0xF4, p, 0x00);         // entradas
		for (const p of [PIN.LED_ROJO, PIN.LED_NARANJA, PIN.LED_VERDE, PIN.ZUMBADOR]) m.push(0xF4, p, 0x01);
		for (const p of [PIN.RGB_R, PIN.RGB_G, PIN.RGB_B]) m.push(0xF4, p, 0x03);   // PWM
		m.push(0xD0, 1);                                                 // informar puerto D0-D7
		for (const a of [PIN.JOY_X, PIN.JOY_Y, PIN.LUZ, PIN.TEMP, PIN.MICRO]) m.push(0xC0 | a, 1);
		// Acelerómetro LIS3DH: CTRL_REG1 = 0x57 (100 Hz, XYZ), CTRL_REG4 = 0x80 (BDU)
		m.push(0xF0, 0x78, 0, 0, 0xF7);
		m.push(0xF0, 0x76, ACEL_I2C, 0x00, 0x20, 0x00, 0x57, 0x00, 0xF7);
		m.push(0xF0, 0x76, ACEL_I2C, 0x00, 0x23, 0x00, 0x00, 0x01, 0xF7);
		// lectura continua de 6 bytes desde 0x28 con autoincremento (0xA8)
		m.push(0xF0, 0x76, ACEL_I2C, 0x10, 0x28, 0x01, 0x06, 0x00, 0xF7);
		await escribir(m);
		await apagarTodo();
		await wait(400);
		// Calibrar luz y ruido ambiente si no hay umbral guardado
		st.base = true;
		if (umbral.luz == null) umbral.luz = Math.max(20, Math.round(st.analog[PIN.LUZ] * 0.5));
		if (umbral.micro == null) umbral.micro = Math.min(1000, st.analog[PIN.MICRO] + 150);
		cb('CAL:' + JSON.stringify(umbral));
		cb('INFO:Echidna lista (Firmata ' + st.version + ')');
		cb('STATE:CONNECTED');
		st.monTimer = setInterval(vigilarSensores, 30);
	}

	// Convierte lecturas en palabras, solo cuando cambia el estado
	function cambio(clave, valor, palabra) {
		if (st.prev[clave] === valor) return;
		const habia = st.prev[clave] !== undefined;
		st.prev[clave] = valor;
		if (habia && palabra) rx(palabra);
	}

	let monCont = 0;
	function vigilarSensores() {
		const a = st.analog, d0 = st.puertos[0], u = umbral;
		// Joystick: 0..1023, reposo ≈ 512. u.joy = distancia al centro para disparar
		const jx = a[PIN.JOY_X], jy = a[PIN.JOY_Y], zona = u.joy * 0.6;
		const dirX = jx > 512 + u.joy ? 'DERECHA' : jx < 512 - u.joy ? 'IZQUIERDA' : (Math.abs(jx - 512) < zona ? 'C' : st.prev.jx);
		const dirY = jy > 512 + u.joy ? 'ARRIBA' : jy < 512 - u.joy ? 'ABAJO' : (Math.abs(jy - 512) < zona ? 'C' : st.prev.jy);
		const antesX = st.prev.jx, antesY = st.prev.jy;
		cambio('jx', dirX, dirX !== 'C' ? dirX : null);
		cambio('jy', dirY, dirY !== 'C' ? dirY : null);
		if ((antesX && antesX !== 'C' && dirX === 'C' && dirY === 'C') ||
			(antesY && antesY !== 'C' && dirY === 'C' && dirX === 'C')) rx('CENTRO');
		// Pulsadores (1 = pulsado)
		const sl = (d0 >> PIN.SL) & 1, sr = (d0 >> PIN.SR) & 1;
		cambio('sl', sl, sl ? 'SL' : 'SL_SUELTA');
		cambio('sr', sr, sr ? 'SR' : 'SR_SUELTA');
		const luz = a[PIN.LUZ], mic = a[PIN.MICRO];
		const temp = Math.round((((a[PIN.TEMP] * 5 / 1023) - 0.5) * 100) * 10) / 10;
		if (st.base) {
			// Luz con histéresis del 20 %
			const osc = luz < u.luz ? 1 : luz > u.luz * 1.2 + 5 ? 0 : st.prev.osc;
			cambio('osc', osc, osc ? 'OSCURO' : 'LUZ');
			// Micrófono: pico por encima del umbral
			if (mic > u.micro && performance.now() - st.ultPalmada > 400) {
				st.ultPalmada = performance.now(); rx('PALMADA');
			}
			// Temperatura con histéresis de 0,5 °C
			const cal = temp > u.temp ? 1 : temp < u.temp - 0.5 ? 0 : st.prev.cal;
			cambio('cal', cal, cal ? 'CALOR' : 'FRESCO');
		}
		// Acelerómetro (en g): inclinación y agitar
		const { x: ax, y: ay, z: az } = st.acel;
		const incX = ax > u.incl ? 'INCLINA_DER' : ax < -u.incl ? 'INCLINA_IZQ' : null;
		const incY = ay > u.incl ? 'INCLINA_DELANTE' : ay < -u.incl ? 'INCLINA_ATRAS' : null;
		const plana = Math.abs(ax) < u.incl * 0.6 && Math.abs(ay) < u.incl * 0.6;
		const inc = incX || incY || (plana ? 'PLANA' : st.prev.inc);
		cambio('inc', inc, inc);
		const fuerza = Math.sqrt(ax * ax + ay * ay + az * az);
		if (fuerza > u.agitar && performance.now() - (st.ultAgitar || 0) > 600) {
			st.ultAgitar = performance.now(); rx('AGITAR');
		}
		// Monitor para Godot (≈ 11 veces por segundo)
		if (++monCont % 3 === 0) {
			cb('MON:' + JSON.stringify({
				jx, jy, sl, sr, luz, micro: mic, temp,
				ax: +ax.toFixed(2), ay: +ay.toFixed(2), az: +az.toFixed(2), g: +fuerza.toFixed(2),
			}));
		}
	}

	// ── Actuadores ──────────────────────────────────────────────────────────
	function digital(pin, on) { return escribir([0xF5, pin, on ? 1 : 0]); }
	function pwm(pin, v) { return escribir([0xE0 | pin, v & 0x7F, (v >> 7) & 0x7F]); }
	async function pulso(pin, ms) {
		clearTimeout(st.timers[pin]);
		await digital(pin, true);
		st.timers[pin] = setTimeout(() => digital(pin, false), ms);
	}
	async function rgb(r, g, b) { await pwm(PIN.RGB_R, r); await pwm(PIN.RGB_G, g); await pwm(PIN.RGB_B, b); }
	async function secuencia(pasos) {
		for (const p of pasos) {
			if (typeof p === 'number') { await wait(p); continue; }
			for (let i = 0; i < p.length; i += 2) await digital(p[i], !!p[i + 1]);
		}
	}
	async function apagarTodo() {
		for (const p of [PIN.LED_ROJO, PIN.LED_NARANJA, PIN.LED_VERDE, PIN.ZUMBADOR]) await digital(p, false);
		await rgb(0, 0, 0);
	}

	window.placaComandos = Object.keys(COMANDOS).sort();
	window.placaConectada = () => !!st.port;
	window.placaPin = PIN;    // para depurar desde la consola
	window.placaEstado = st;
})();
