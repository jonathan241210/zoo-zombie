# Tareas 002: Menús, configuración e instrucciones

**Spec:** [`specs/002-menus-and-onboarding.md`](../specs/002-menus-and-onboarding.md) · **Plan:** [`plans/002-menus-and-onboarding.md`](../plans/002-menus-and-onboarding.md)

Convenciones: `[ ]` pendiente · `[x]` hecha · `[P]` paralelizable. **Ninguna fase empieza sin aprobación del usuario.**

---

## Fase A: Base de interfaz (en paralelo con la Fase 1 de la 001)

- [x] T-A01 [P] Crear el tema `ui_theme.tres`: tipografía, paleta y estilos de foco visibles — RF-101
- [x] T-A02 [P] Crear el autoload `SettingsManager` (cargar, guardar y aplicar), con buses de audio `Master`, `Music`, `SFX` y `UI`, y pruebas — RF-70 a RF-75
- [x] T-A03 [P] Crear el autoload `InputGlyphs`: detección de dispositivo y textura por acción; importar Kenney Input Prompts — RF-64
- [x] T-A04 [P] Crear el autoload `SceneLoader` con carga en segundo plano — RF-11
- [x] T-A05 Crear `localization/strings.csv` (es por defecto + en), importarlo en Godot y definir el español como idioma inicial — RF-102
- [x] T-A06 Agregar las acciones de menú (`ui_tab_prev` y `ui_tab_next`) al input map — RF-100

## Fase B: Menús principales

- [ ] T-B01 Crear `title_screen.tscn` con fondo de recorrido de cámara por el mapa — RF-01
- [ ] T-B02 Crear `main_menu.tscn` con las 6 opciones y navegación por teclado y gamepad — RF-02, RF-04, RF-100
- [ ] T-B03 Crear `confirm_dialog.tscn` reutilizable (con reversión por tiempo opcional) — RF-04, RF-74
- [ ] T-B04 Crear `loading_screen.tscn` con barra de progreso y consejo aleatorio — RF-10
- [ ] T-B05 Crear `pause_menu.tscn`: opciones, resumen del estado, pausa con detección de desconexión del control — RF-80 a RF-83
- [ ] T-B06 Definir el título como escena principal y conectar el flujo título → menú → carga → partida — §3 de la spec
- [ ] T-B07 Verificar — CA-01 (parcial), CA-07

## Fase C: Configuración y controles

- [ ] T-C01 Crear `settings_menu.tscn` con pestañas Graphics, Audio, Controls y Gameplay, y widgets reutilizables — RF-70 a RF-73 (**Gráficos hecho**: `scenes/ui/menus/settings_menu.tscn`, accesible desde el menú principal y la pausa; faltan Audio, Controles y Gameplay)
- [x] T-C08 Presets de calidad Baja/Media/Alta, detección automática del equipo y paso a Personalizada al cambiar un valor; efectos visuales aplicados por el nivel — RF-70, RF-76, CA-13 (`SettingsManager.detect_quality_preset()`, `tests/test_settings_manager.gd`, `tests/integration/test_settings_menu.gd`)
- [x] T-C09 Menús con gamepad: A acepta y B vuelve (`ui_accept`/`ui_cancel` en el `InputMap`); nuevos botones por defecto B recargar, Y interactuar, A saltar, X cambiar arma — RF-100, §7 (`tests/test_gamepad_bindings.gd`)
- [x] T-C10 Aviso "Configuración guardada" al cambiar o restaurar un valor — RF-75
- [x] T-C11 Distribución Nintendo: detectar el control por nombre, intercambiar A↔B y X↔Y en el `InputMap` y mostrar letras de Nintendo — RF-104, D-05 (`InputGlyphs.set_nintendo_layout()`, `tests/test_gamepad_bindings.gd`)
- [x] T-C12 Desplazamiento con el control en Configuración (foco encadenado fila por fila y `follow_focus`) y en Controles (`GamepadScroll`) — RF-105
- [ ] T-C02 Confirmación con reversión a los 10 s para los cambios de pantalla — RF-74
- [ ] T-C03 Botón "Restaurar valores por defecto" por pestaña — RF-75 (hecho en Gráficos)
- [x] T-C04 Crear `controls_menu.tscn`: tabla informativa de todas las acciones con asignaciones de teclado/mouse y gamepad, iconos y descripciones — RF-60, RF-62
- [x] T-C05 Conectar la pantalla de controles desde el menú principal y el menú de pausa — RF-61
- [x] T-C05a Convertir Controles en una ventana emergente compacta y adaptable con todas las filas en una tabla desplazable — RF-63
- [x] T-C05b Agregar botón visible **Salir** y conservar cierre con Esc y botón de volver del gamepad; restaurar la pantalla y el foco anteriores — RF-63
- [ ] T-C06 Aplicar sensibilidad, invertir Y, FOV, vibración e intensidad del retroceso en el jugador de la 001 — RF-72, RF-73
- [ ] T-C07 Verificar — CA-05, CA-06, CA-11

## Fase D: Instrucciones dentro del juego (después de la Fase 8 de la 001)

- [x] T-D01 Crear `tutorial_popup.tscn`: ventana de una pantalla que explica los dos animales, la comida del mapa y el peligro del hambre y los zombis — RF-20, RF-21
- [ ] T-D02 Crear `wave_announcer.tscn`: oleada N/3, descanso con cuenta regresiva y consejo, oleada final — RF-40 a RF-43
- [ ] T-D03 Crear `TipData` + `tip_catalog.tres` con TIP-01 a TIP-13 — §6.1 de la spec
- [ ] T-D04 Crear el autoload `TutorialManager`: conexión de los disparadores, cola con prioridad y persistencia de los consejos vistos, con pruebas — RF-30 a RF-33
- [ ] T-D05 Crear `tip_popup.tscn` con iconos de controles dentro del texto — RF-30, RF-64
- [ ] T-D06 Opciones "Mostrar consejos" y "Reiniciar consejos" en Configuración — RF-34
- [x] T-D07 Integrar la ventana en el inicio de partida: pausar durante la lectura y configurar zombis/oleadas después de **Comenzar** — RF-03, RF-22, RF-23
- [ ] T-D08 Verificar — CA-02 a CA-04 y CA-12

## Fase E: Cómo jugar y créditos (después de la Fase 9 de la 001)

- [ ] T-E01 Crear `HowToPlayPage` (Resource) y las 7 páginas de contenido — RF-50, RF-51
- [ ] T-E02 Hacer las capturas reales del juego y el HUD anotado — RF-51
- [ ] T-E03 Crear `how_to_play.tscn` con pestañas, accesible desde el menú principal y la pausa — RF-50, RF-52
- [ ] T-E04 Crear `credits.tscn` a partir del registro de `docs/assets.md` — RF-90
- [ ] T-E05 Escribir todos los textos en el CSV en español y su traducción al inglés — RF-102
- [ ] T-E06 Verificar — CA-08, CA-09

## Fase F: Verificación final (junto con la Fase 10 de la 001)

- [ ] T-F01 Recorrido completo solo con el gamepad — CA-01
- [ ] T-F02 Revisar la interfaz a 1280×720, 1920×1080, 2560×1600 y 4K — CA-10, RF-103
- [ ] T-F03 Revisar todos los criterios CA-01 a CA-10
