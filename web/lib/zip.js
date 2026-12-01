// ZIP mínimo sin dependencias, compatible con los ZIP de Godot (ZIPPacker/ZIPReader).
// - Escritura: método DEFLATE (via CompressionStream 'deflate-raw') o STORE de reserva.
// - Lectura: parsea el directorio central; inflate con DecompressionStream.
// Exporta window.EduZip = { create, read }.
(function () {
	'use strict';

	// ── CRC-32 ────────────────────────────────────────────────────────
	const CRC_TABLE = (() => {
		const t = new Uint32Array(256);
		for (let n = 0; n < 256; n++) {
			let c = n;
			for (let k = 0; k < 8; k++) c = (c & 1) ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
			t[n] = c >>> 0;
		}
		return t;
	})();
	function crc32(bytes) {
		let c = 0xFFFFFFFF;
		for (let i = 0; i < bytes.length; i++) c = CRC_TABLE[(c ^ bytes[i]) & 0xFF] ^ (c >>> 8);
		return (c ^ 0xFFFFFFFF) >>> 0;
	}

	async function deflateRaw(bytes) {
		if (typeof CompressionStream === 'undefined') return null;
		const cs = new CompressionStream('deflate-raw');
		const stream = new Blob([bytes]).stream().pipeThrough(cs);
		return new Uint8Array(await new Response(stream).arrayBuffer());
	}
	async function inflateRaw(bytes) {
		const ds = new DecompressionStream('deflate-raw');
		const stream = new Blob([bytes]).stream().pipeThrough(ds);
		return new Uint8Array(await new Response(stream).arrayBuffer());
	}

	const enc = new TextEncoder();

	// ── Crear ZIP ─────────────────────────────────────────────────────
	// files: [{ name:string, data:Uint8Array|string }]
	async function create(files) {
		const parts = [];      // trozos del stream de datos locales
		const central = [];    // entradas del directorio central
		let offset = 0;

		for (const f of files) {
			const nameBytes = enc.encode(f.name);
			let data = typeof f.data === 'string' ? enc.encode(f.data) : f.data;
			const crc = crc32(data);
			const uncompSize = data.length;

			let method = 8;                      // deflate
			let comp = await deflateRaw(data);
			if (!comp || comp.length >= uncompSize) { method = 0; comp = data; }  // store si no ayuda
			const compSize = comp.length;

			// Local file header
			const lh = new DataView(new ArrayBuffer(30));
			lh.setUint32(0, 0x04034b50, true);
			lh.setUint16(4, 20, true);           // versión
			lh.setUint16(6, 0, true);            // flags
			lh.setUint16(8, method, true);
			lh.setUint16(10, 0, true);           // hora
			lh.setUint16(12, 0, true);           // fecha
			lh.setUint32(14, crc, true);
			lh.setUint32(18, compSize, true);
			lh.setUint32(22, uncompSize, true);
			lh.setUint16(26, nameBytes.length, true);
			lh.setUint16(28, 0, true);           // extra
			parts.push(new Uint8Array(lh.buffer), nameBytes, comp);

			// Central directory record
			const cd = new DataView(new ArrayBuffer(46));
			cd.setUint32(0, 0x02014b50, true);
			cd.setUint16(4, 20, true);
			cd.setUint16(6, 20, true);
			cd.setUint16(8, 0, true);
			cd.setUint16(10, method, true);
			cd.setUint16(12, 0, true);
			cd.setUint16(14, 0, true);
			cd.setUint32(16, crc, true);
			cd.setUint32(20, compSize, true);
			cd.setUint32(24, uncompSize, true);
			cd.setUint16(28, nameBytes.length, true);
			cd.setUint16(30, 0, true);
			cd.setUint16(32, 0, true);
			cd.setUint16(34, 0, true);
			cd.setUint16(36, 0, true);
			cd.setUint32(38, 0, true);
			cd.setUint32(42, offset, true);
			central.push({ header: new Uint8Array(cd.buffer), name: nameBytes });

			offset += 30 + nameBytes.length + compSize;
		}

		// Directorio central
		const cdStart = offset;
		let cdSize = 0;
		for (const c of central) { parts.push(c.header, c.name); cdSize += c.header.length + c.name.length; }

		// End of central directory
		const eocd = new DataView(new ArrayBuffer(22));
		eocd.setUint32(0, 0x06054b50, true);
		eocd.setUint16(8, central.length, true);
		eocd.setUint16(10, central.length, true);
		eocd.setUint32(12, cdSize, true);
		eocd.setUint32(16, cdStart, true);
		parts.push(new Uint8Array(eocd.buffer));

		return new Blob(parts, { type: 'application/zip' });
	}

	// ── Leer ZIP ──────────────────────────────────────────────────────
	// buffer: ArrayBuffer | Uint8Array → devuelve Map<name, Uint8Array>
	async function read(buffer) {
		const u8 = buffer instanceof Uint8Array ? buffer : new Uint8Array(buffer);
		const dv = new DataView(u8.buffer, u8.byteOffset, u8.byteLength);
		// Busca EOCD desde el final
		let eocd = -1;
		for (let i = u8.length - 22; i >= 0; i--) {
			if (dv.getUint32(i, true) === 0x06054b50) { eocd = i; break; }
		}
		if (eocd < 0) throw new Error('ZIP inválido: falta EOCD');
		const count = dv.getUint16(eocd + 10, true);
		let p = dv.getUint32(eocd + 16, true);   // inicio del directorio central

		const out = new Map();
		for (let n = 0; n < count; n++) {
			if (dv.getUint32(p, true) !== 0x02014b50) break;
			const method = dv.getUint16(p + 10, true);
			const compSize = dv.getUint32(p + 20, true);
			const nameLen = dv.getUint16(p + 28, true);
			const extraLen = dv.getUint16(p + 30, true);
			const commentLen = dv.getUint16(p + 32, true);
			const localOff = dv.getUint32(p + 42, true);
			const name = new TextDecoder().decode(u8.subarray(p + 46, p + 46 + nameLen));

			// Cabecera local → datos
			const lNameLen = dv.getUint16(localOff + 26, true);
			const lExtraLen = dv.getUint16(localOff + 28, true);
			const dataStart = localOff + 30 + lNameLen + lExtraLen;
			const raw = u8.subarray(dataStart, dataStart + compSize);
			out.set(name, method === 8 ? await inflateRaw(raw) : raw.slice());

			p += 46 + nameLen + extraLen + commentLen;
		}
		return out;
	}

	window.EduZip = { create, read, crc32 };
})();
