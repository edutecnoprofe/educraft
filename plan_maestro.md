# 🎮 Plan Maestro: Spritesheet Platformer (HTML5)

---

## 1. Visión General

Crear un entorno de juego web donde los alumnos actúan como **"proveedores de assets"**. El juego no es estático; sus mecánicas y la apariencia del protagonista dependen enteramente de la estructura de los archivos de imagen que los alumnos diseñen y carguen en tiempo real.

---

## 2. Pilares del Proyecto

| Pilar | Descripción |
|---|---|
| 🎨 **Autonomía Creativa** | El alumno ve su dibujo animado al instante. |
| 🧠 **Aprendizaje Lógico** | El diseño (anchura/altura) dicta las reglas (habilidades). |
| 🌐 **Accesibilidad** | Ejecución directa en navegador (itch.io) sin instalaciones. |

---

## 3. Fases de Desarrollo

### Fase 1: El Puente de Comunicación (Web-to-Game)

- **Selector de Archivos:** Implementar la interfaz que permite al navegador abrir la ventana de búsqueda de archivos.
- **Conversor de Datos:** Crear el sistema que traduce los datos binarios del navegador en texturas utilizables por el motor Godot.

### Fase 2: El Motor de Análisis de Assets

- **Detección de Proporciones:** Crear la lógica que analiza las dimensiones de la imagen cargada.
- **Cálculo de Frames:** Establecer el sistema que asume frames cuadrados y determina cuántas celdas de animación existen.
- **Normalización Visual:** Sistema de auto-escalado para que, independientemente de si el alumno dibuja en 32px o 256px, el personaje tenga un tamaño coherente en el mundo del juego.

### Fase 3: Sistema de Habilidades Dinámicas

- **Mapeo de Animaciones:** Asignación automática de los frames a los estados (Reposo, Correr, Saltar, Agacharse).
- **Desbloqueo por Contenido:**

| Frames | Habilidades Desbloqueadas |
|---|---|
| 1–2 | Movimiento básico |
| +4 | 🦘 Salto habilitado |
| +6 | 🎯 Agacharse / Habilidad especial habilitada |

### Fase 4: Entorno de Pruebas y Exportación

- **Escena de "Sandbox":** Un nivel de pruebas con obstáculos diseñados específicamente para testear las habilidades desbloqueadas.
- **Optimización HTML5:** Ajuste de resolución y modo de pantalla completa para itch.io.

---

## 4. Experiencia de Usuario (Flujo del Alumno)

```mermaid
flowchart TD
	A[🏠 Inicio: Entra a la web] --> B[Aparece el menú de carga con pestañas\npara cada animación: Reposo, Andar, Saltar, Agacharse]
	B --> C[📂 Carga: Selecciona la pestaña y sube su .png]
	C --> D{✅ Validación}
	D -->|Proporcional| E[Previsualización sin zoom de cada sprite]
	D -->|No proporcional| F[💡 Consejo: Tu imagen debe\nser más ancha que alta]
	F --> C
	E --> G[🎮 Acción: Se inicia el nivel]
	G --> H{¿Tiene frames de salto?}
	H -->|Sí| I[✅ Puede superar obstáculos altos]
	H -->|No| J[❌ No puede saltar\n→ Motivación para mejorar el asset]
	J --> C
```

1. **Inicio:** El alumno entra al juego web y ve las distintas pestañas correspondientes a las acciones del Personaje (Reposo, Andar, Saltar, Agacharse).
2. **Carga:** Navegando por cada pestaña, sube su archivo `.png` en formato spritesheet.
3. **Validación:** El juego muestra una previsualización. Si el archivo no es proporcional, el juego da un consejo (ej: *"Tu imagen debe ser más ancha que alta"*).
4. **Acción:** Se inicia el nivel. Si el alumno no dibujó frames de salto, verá que su personaje no puede saltar obstáculos altos, motivándolo a volver al dibujo para "mejorar" su asset.

---

## 5. Consideraciones de Diseño Pedagógico

> [!IMPORTANT]
> **Feedback Visual:** Si una habilidad está bloqueada por falta de frames, mostrar un icono grisado indicando: *"Dibuja más frames para desbloquear"*.

> [!NOTE]
> **Restricciones Creativas:** Mantener la regla del "frame cuadrado" para enseñar sobre coherencia en el diseño de spritesheets.

---

## 6. Lanzamiento en Itch.io

- [ ] Configurar el manifiesto de exportación para permitir el modo pantalla completa.
- [ ] Asegurar que el botón de **"Full Screen"** sea visible y accesible para evitar distracciones con la interfaz del navegador.

---

## 7. Próximos Pasos (Ver [todo_list.md](res://todo_list.md))

Para una lista detallada de tareas técnicas, consultar el archivo de seguimiento. Puntos clave inmediatos:
- **Funcionalidad**: Añadir botón de **espejo horizontal** por animación.
- **UI Bugfix**: Corregir el rectángulo de selección (highlight) que se deforma en los extremos del spritesheet.
- **Arte**: Pulir la estética del nivel sandbox.
