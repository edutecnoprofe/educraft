# EduCraft — Migración a web (sin perder funcionalidad)

> **Principio rector (tu requisito): no se pierde ninguna funcionalidad.**
>
> 1. **La app Godot actual sigue intacta y accesible** durante toda la migración. No se borra nada.
> 2. Cada función se porta a web **una a una**. Una función solo se da por "migrada" cuando
>    **iguala** a la de Godot (paridad). Hasta entonces, la versión Godot sigue siendo la válida.
> 3. **Formato de guardado = contrato compartido.** El ZIP actual (`config.json` + PNGs) lo leen y
>    escriben tanto la web como Godot. Un proyecto hecho en una abre en la otra. Nada se queda atrás.
> 4. El puente de placa `placa_bridge.js` **ya es JavaScript** y lo usa tanto la web como Godot:
>    los sensores en vivo y la placa funcionan igual sin reescribir nada.

---

## Arquitectura objetivo

```
┌─────────────────────────── WEB (responsiva, bonita) ───────────────────────────┐
│  Landing · Personaje · Fondo · Plataformas · Objetos · Música · Sonidos ·       │
│  Eventos (mapeo placa) · Exportar/Importar · Ayuda · Conexión de placa          │
│                         │  produce config.json + PNGs                           │
└─────────────────────────┼───────────────────────────────────────────────────────┘
                          ▼  (JavaScriptBridge / ZIP)
┌─────────────────────── GODOT (solo motor de juego) ────────────────────────────┐
│  level_1.setup(anim, parallax, platform, fruit, sounds, music, player)          │
│  Física (Jolt) · TileMap · Parallax · animaciones · placa en vivo al jugar      │
└─────────────────────────────────────────────────────────────────────────────────┘
```

---

## Inventario de funcionalidad (checklist de paridad)

Leyenda: 🟢 hecho · 🟡 en curso · ⚪ pendiente · 🔵 se queda en Godot (motor)

### TopBar / Proyecto
| Función (hoy en Godot) | Destino | Estado |
|---|---|---|
| **Nombre del juego** editable | Web (nuevo) | 🟢 |
| Exportar proyecto (ZIP: config.json + PNGs) | Web | 🟢 |
| → ZIP nombrado `Nombre_AAAA-MM-DD_HH-MM.zip` (p.ej. `MarioPlataforma_2026-12-05_11-47.zip`) | Web (nuevo) | 🟢 |
| Importar proyecto (ZIP) + hidratación sin pérdidas | Web | 🟢 |
| Probar / Jugar — web construye el proyecto y Godot **arranca directo al nivel** | Web lanza · Godot juega | 🟢 |

> **Contrato `config.json` (compatible con Godot):** claves de animación `Idle/Walk/Jump/Crouch`
> con `{fps, frames, size}`; `parallax`, `platform`, `fruits`, `player`, `music`, `sounds`, `eventos`.
> PNGs en el ZIP: `Idle.png`, `parallax_N.png`, `platform_N.png`, `fruit_N.png`, `sound_KEY.fmt`.
> El nombre del juego se guarda en `meta.name` (Godot ignora claves top-level que no conoce → seguro).

### Pestaña Personaje — 🟢 PARIDAD (salvo tamaño variable)
| Función | Destino | Estado |
|---|---|---|
| Subir spritesheet por estado (Reposo/Caminar/Saltar/Agacharse) | Web | 🟢 |
| Detección de nº de cuadros (frames) y tamaño | Web | 🟢 |
| FPS por animación | Web | 🟢 |
| Voltear horizontal (flip) | Web | 🟢 |
| Previsualización animada | Web | 🟢 |
| Tamaño variable del personaje (`player_size_target`) | Web (config) · Godot (runtime) | ⚪ (va con Eventos) |

### Pestaña Fondo (parallax) — 🟢 PARIDAD
| Función | Destino | Estado |
|---|---|---|
| Varias capas de parallax con imagen | Web | 🟢 |
| Distancia/velocidad por capa | Web | 🟢 |
| Desplazamiento vertical (y_offset), repetición H/V, escala | Web | 🟢 |
| Gradiente de cielo (color superior/inferior) | Web | 🟢 |

### Pestaña Plataformas — 🟢 PARIDAD
| Función | Destino | Estado |
|---|---|---|
| Editor de rejilla (grid 50×30) — pintar/borrar celdas | Web | 🟢 |
| Texturas de plataforma **nine-patch 3×3** con autotile por vecinos | Web | 🟢 |
| Punto de inicio del jugador (spawn) | Web | 🟢 |
| Plataformas móviles (A→B, textura, lista) | Web | 🟢 |

### Pestaña Objetos — 🟢 PARIDAD
| Función | Destino | Estado |
|---|---|---|
| Colocar objetos/frutas en la rejilla | Web | 🟢 |
| Propiedades por objeto (puntos, peligro+daño, cura, FPS) | Web | 🟢 |

### Pestaña Música — 🟢 PARIDAD
| Función | Destino | Estado |
|---|---|---|
| Secuenciador (notas/tonos, 16 notas C4–C6, 16/32 pasos) | Web | 🟢 |
| Batería: bombo/caja/charles (kick/snare/hihat) | Web | 🟢 |
| Tempo (BPM) | Web | 🟢 |
| Reproducción en el editor (WebAudio) | Web | 🟢 |

### Pestaña Sonidos — 🟢 PARIDAD
| Función | Destino | Estado |
|---|---|---|
| Asignar SFX a eventos (saltar/moneda/daño) + subir, probar, quitar | Web | 🟢 |

### Pestaña Eventos (programación de la placa) — ⏸️ DIFERIDA (rediseño mayor)
> **Decisión:** este tab es "un programón en sí mismo". Se migra **al final**, con rediseño.
> Mantendrá sus **3 estados**: `Sensores` · `placa→juego` · `juego→placa`.
> El bloque **`juego→placa` se convierte en un editor tipo Scratch** (programación por bloques):
> comparaciones, `if/else`, `for X veces`, `bucle hasta evento`. A detallar en sesión aparte.

| Función | Destino | Estado |
|---|---|---|
| Estado **Sensores**: tarjetas en vivo + gráficas | Web (vía `placa_bridge.js`) | ⚪ diferido |
| Calibración y umbrales (sliders, recalibrar, por defecto) | Web | ⚪ diferido |
| Estado **placa→juego**: mapeo entrada→acción (JOY/botones/luz/mic/inclinación/agitar/temp) | Web | ⚪ diferido |
| Panel analógico → tamaño del jugador | Web | ⚪ diferido |
| Estado **juego→placa**: **editor de bloques tipo Scratch** (if/else, for, bucle, comparaciones) | Web (nuevo) | ⚪ diferido · rediseño |
| Selección de placa (Echidna / micro:bit / texto) + conectar + log | Web (`placa_bridge.js`) | ⚪ diferido |

### Motor de juego (se queda en Godot)
| Función | Estado |
|---|---|
| Física del jugador y plataformas móviles (Jolt) | 🔵 |
| TileMap, colisiones, cámara | 🔵 |
| Parallax en ejecución | 🔵 |
| Reproducción de animaciones | 🔵 |
| Trampas, frutas, marcador, muerte/reinicio | 🔵 |
| Lectura de placa en vivo durante el juego | 🔵 (usa `placa_bridge.js`) |

### Transversal
| Función | Destino | Estado |
|---|---|---|
| **Responsivo** (móvil/tablet/escritorio) | Web | 🟡 (shell listo) |
| Tema claro/oscuro | Web | 🟢 |
| Ayuda / onboarding | Web | ⚪ |
| Diseño "Tactile Joy" (colores, fuentes, componentes) | Web | 🟢 |

---

## Fases

- **Fase 1 — Cáscara web (hecho / en curso).** Landing + navegación + diseño + responsivo + tema,
  subida de personaje (básica), selección de mundo, y vista *Jugar* con el juego embebido.
  Servidor local `web/serve.js`. **Esto es solo el esqueleto visual.**
- **Fase 2 — Paridad de configuración.** Portar cada pestaña (tabla de arriba) a web, leyendo/
  escribiendo el `config.json`+ZIP compartido. La app Godot sigue disponible como referencia.
- **Fase 3 — Godot solo-juego. ✅ HECHO.** La web construye el proyecto (ZIP) y lo deja en
  `sessionStorage['educraft_zip_b64']`. En `main.gd`, `_boot_from_web()` (en `_ready`) lo detecta en
  web, importa con `_import_zip_from_bytes()` (reutiliza TODO el import existente) y llama a
  `_on_btn_test_pressed()` → arranca `level_1` directo, sin la UI de configuración. Re-exportado con
  Godot 4.6. Verificado: el juego carga personaje, plataformas nine-patch, parallax y música de la web.
- **Fase 4 — Publicar.** Empaquetar para itch.io/web (fuentes e iconos autoalojados, sin CDN) + pulido.

## Cómo re-exportar el juego (tras tocar los `.gd`/`.tscn`)

```bash
GODOT=<ruta>/godot4                      # Godot 4.6 (editor Linux)
"$GODOT" --headless --path . --import    # 1) importa recursos
"$GODOT" --headless --path . --export-release "Web" exports/index.html   # 2) exporta web
```

## Cómo verlo en local

```bash
cd web && node serve.js
# Web:   http://localhost:8080/
# Juego: http://localhost:8080/game/
```
