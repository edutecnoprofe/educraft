# TODO: EduCraft Editor Improvements

## Editor de Sprite
- [ ] **Botón de Inversión Horizontal**: Añadir un botón para cada pestaña de animación que permita invertir (flip horizontal) el spritesheet cargado.
- [ ] **Corrección del Overlay de Highlight**: Reparar el cuadro de "highlight" (el rectángulo que marca el frame actual). Actualmente, en el primer y último frame se estira hasta el borde en lugar de mantener su forma cuadrada perfecta.

## Nivel / Sandbox
- [ ] **Estética del mapa**: Mejorar el aspecto visual del nivel de pruebas (tileset, fondos, iluminación, decoraciones).
- [ ] **Feedback visual**: Mostrar iconos bloqueados (grisados) para las habilidades si el alumno no ha subido el spritesheet correspondiente.

## Parallax y Fondos
- [x] **Pantalla de Fondo Parallax**: Añadir una pantalla donde se puedan cargar 3 capas de parallax diferentes con 3 botones, asignando un slider de cercanía para cada una de las capas.

## Editor de Mapa y Elementos ("Frutas")
- [ ] **Pantalla de Dibujar Mapa**: Permitir subir un dibujo de 9 tiles (3x3) y habilitar una herramienta para "pintar" un mapa con él.
- [ ] **Distribución de Elementos**: Crear un sistema para pintar el punto de partida del jugador y, con cada "fruta" seleccionada, pintar zonas donde pueden aparecer o salir.
- [ ] **Pestaña (TAB) de Diseño de Frutas**: Añadir un tab donde se puedan subir los spriteframes de las frutas para poder utilizarlas en la pantalla de distribución de elementos anterior.

## Guardado y Carga de Proyectos
- [ ] **Exportar/Importar Proyecto (ZIP)**: Añadir botones para grabar y cargar el proyecto en formato ZIP. Al grabar, debe descargar un ZIP nombrado `YYYY-MM-DD-HH-MM-JUEGO.zip` que incluya todos los spritesheets subidos y un archivo JSON con la configuración del usuario.

## Música
- [x] **Editor de Música 8-bit**: Tab tipo Song Maker con 2 octavas de sonidos cuadrados (8-bit) y 3 filas de percusión. Reproducción con BPM configurable.

## Otros
- [ ] Optimizar el sistema de carga para archivos muy pesados.
- [ ] Añadir botón de "Pantalla Completa" más visible.
