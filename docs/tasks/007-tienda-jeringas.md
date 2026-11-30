# Tareas 007: Tienda y jeringas

**Spec:** [`specs/007-tienda-jeringas.md`](../specs/007-tienda-jeringas.md)
**Plan:** [`plans/007-tienda-jeringas.md`](../plans/007-tienda-jeringas.md)

---

## Fase 1: Datos y efectos

- [x] T-001 Crear `SyringeConfig` y su `.tres` con todos los valores de balance — RF-09.
- [x] T-002 Implementar `PlayerSyringeEffects`: curación, dosis almacenadas, teclas de inyección, timers, velocidad, invulnerabilidad y señal de estado — RF-04 a RF-08.
- [x] T-003 Integrar la velocidad y salud de los efectos en `PlayerController`; añadir resistencias en el daño del jugador y Fuerza a escopeta/hacha/zombi — RF-05, RF-06.

## Fase 2: Tienda

- [x] T-004 Añadir acción `open_shop` (T) a generación de input y `project.godot` — RF-01, RF-10.
- [x] T-005 Añadir compra de monedas segura en `ScoreManager` — RF-03.
- [x] T-006 Crear la tienda emergente con tres tarjetas, textos, precios, saldo, cooldown propio y pausa/continuación — RF-01 a RF-03.
- [x] T-007 Integrar los nuevos textos en español/inglés y controles de tienda/inyectores — RF-10.

## Fase 3: Cajas y HUD de efectos

- [x] T-008 Permitir dos cajas mientras Fuerza esté activa; conservar el conteo en las señales, `FoodCrateDirector`, recogida, alimentación, soltado y HUD — RF-06, RF-07.
- [x] T-009 Actualizar el modelo de primera persona para distinguir una y dos cajas cargadas — RF-06.
- [x] T-010 Añadir retroalimentación visual temporal de las jeringas y duración restante — RF-04 a RF-08.
- [x] T-011 Integrar nodos y recursos en `game.tscn` y `player.tscn`; revisar criterios CA-01 a CA-08 — RF-01 a RF-10.

> Implementación integrada; la verificación interactiva en Godot queda pendiente.

## Ajuste solicitado: reapertura de tienda y efectos visuales

- [x] T-012 Hacer fiable la apertura/cierre de la tienda con T durante toda la partida — RF-01.
- [x] T-013 Hacer que el radial blur aparezca al inyectar y eliminar el marco alrededor de la vida — RF-04, RF-05, RF-08.
- [ ] T-014 Revisar el flujo de entrada y la visibilidad del HUD al volver a abrir y cerrar la tienda — CA-01, CA-03, CA-04.

> El ajuste de código está aplicado; T-014 requiere comprobarlo en una partida de Godot.

## Ajuste solicitado: inventario, radial blur, oleadas y comida

- [x] T-015 Cambiar compras a paquetes de 3 Salud, 2 Fuerza y 1 Adrenalina — RF-11, RF-12.
- [x] T-016 Añadir controles 3/4/5, consumo de dosis y radial blur azul/rojo/verde al inyectar; quitar por completo el marco de vida — RF-04 a RF-08, RF-10.
- [x] T-017 Mostrar tres contadores compactos bajo el minimapa, con color, tecla y existencias — RF-12.
- [x] T-018 En primera oleada dirigir zombis únicamente al jugador; en segunda, compartir objetivo de recinto entre breakers — RF-13, RF-14.
- [x] T-019 Distribuir tres grupos de tres cajas cerca de los recintos, conservando el sistema de reposición — RF-15.
- [x] T-020 Revisar que Fuerza siga ampliando el transporte a dos cajas — RF-06, RF-07.
- [x] T-021 Mover los puntos verdes del minimapa de las bodegas vacías a los tres montones donde aparece la comida — RF-16.

> Implementación aplicada; queda pendiente verificar la presentación y el ritmo en una partida de Godot.

## Ajuste solicitado: quitar gasto y reforzar el radial blur

- [x] Eliminar gasto acumulado del estado y del HUD; dejar dosis y teclas — RF-12, CA-09.
- [x] Reforzar radial blur (12 muestras, intensidad 0.09, duración 1.1 s) y mantener el color propio al inyectar cada efecto — RF-04, RF-05, RF-06, RF-08.
