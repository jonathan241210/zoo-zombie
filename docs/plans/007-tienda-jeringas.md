# Plan 007: Tienda y jeringas

**Spec:** [`specs/007-tienda-jeringas.md`](../specs/007-tienda-jeringas.md)
**Estado:** implementada; pendiente verificación interactiva

---

## 1. Diseño

La tienda y sus efectos se separan en UI, balance y estado del jugador. `SyringeConfig` mantiene los valores de balance; `PlayerSyringeEffects` posee inventario, dosis, señales de inyección y temporizadores. La tienda usa el `ScoreManager` existente para consultar y gastar monedas, sin llevar contabilidad de gasto por categoría. Los zombis consultan el efecto del jugador para aplicar la reducción global de velocidad.

## 2. Archivos

| Archivo | Responsabilidad |
|---|---|
| `scripts/data/syringe_config.gd`, `config/syringe_config.tres` | Precios, curación, tiempos, multiplicadores, cargas, cooldown y colores configurables |
| `scripts/player/player_syringe_effects.gd` | Dosis, activación con 3/4/5, temporizadores, curación, invulnerabilidad y multiplicadores |
| `scripts/ui/syringe_shop.gd`, `scenes/ui/menus/syringe_shop.tscn` | Ventana, compras, cooldown independiente por tarjeta, localización y pausa de mundo |
| `scripts/ui/syringe_effect_overlay.gd`, `shaders/syringe_vignette.gdshader` | Radial blur breve con muestreo de pantalla y tinte configurable al inyectar |
| `scripts/ui/syringe_inventory_hud.gd`, `scenes/ui/syringe_inventory_hud.tscn` | Existencias y teclas; anclado debajo del minimapa |
| `scripts/player/player_carry.gd`, `scripts/player/view_model.gd` | Capacidad temporal de dos cajas, conteo visual y consumo/soltado individual |
| `scripts/player/player_controller.gd`, `scripts/weapons/shotgun.gd`, `scripts/weapons/axe.gd`, `scripts/enemies/zombie.gd` | Aplicación de velocidad, daño adicional, inmunidad y ralentización de zombis |
| `scripts/systems/score_manager.gd`, `scripts/world/food_crate_director.gd`, `scripts/pickups/food_crate.gd`, `scripts/world/feeder.gd` | Compra segura y contabilidad de varias cajas transportadas |
| `scenes/main/game.tscn`, `scenes/player/player.tscn`, `scenes/ui/player_status_hud.tscn` | Integración de nodos y recursos |
| `tools/setup_project.gd`, `project.godot`, `scripts/ui/controls_menu.gd`, `localization/strings.csv` | Acciones de entrada y textos español/inglés |
| `scripts/data/wave_config.gd`, `scripts/enemies/zombie_target_selector.gd`, `scripts/systems/wave_manager.gd` | Política de objetivos para la primera y segunda oleada |
| `scripts/world/zoo_level.gd`, `scenes/levels/zoo_level.tscn`, `scripts/ui/minimap.gd`, `scripts/ui/minimap_overlay.gd`, `config/food_crate_config.tres` | Tres grupos de comida repartidos, stock y puntos verdes del minimapa |

## 3. Flujo

1. T abre la tienda solo durante `PLAYING`; `GameManager.set_paused(true)` congela la partida mientras la UI queda activa.
2. La compra usa `ScoreManager.spend_coins()` una vez por paquete. Agrega dosis; el artículo seleccionado comienza su propio cooldown y la tienda se cierra.
3. Las teclas 3, 4 y 5 inyectan Adrenalina, Salud y Fuerza, respectivamente; consumir dosis emite una señal visual que activa radial blur durante el tiempo corto configurado.
4. `PlayerSyringeEffects` expone multiplicadores y estados. El movimiento, las armas y los zombis los consultan sin duplicar reglas.
5. `PlayerCarry` guarda un conteo. `EventBus` publica tanto el estado armado/cargando existente como el número de cajas para HUD y `FoodCrateDirector`.
6. El HUD de inventario, independiente del HUD de vida, se coloca debajo del minimapa. Tres tarjetas pequeñas muestran color, tecla y dosis.
7. El shader toma doce muestras de pantalla a lo largo de radios desde el centro, mezcla un tinte por tipo de jeringa y desvanece el efecto en 1.1 s; no se modifica el marco de vida.
8. El selector limita la primera oleada al jugador. En la segunda mantiene un objetivo compartido de recinto para todos los breakers hasta que el recinto deja de ser atacable.
9. Los tres puntos de comida son grupos de tres slots; `FoodCrateDirector` conserva reposición y límites configurados.

## 4. Consideraciones

- Los timers de efectos usan tiempo de juego y se detienen al pausar; el cooldown de compra usa el tiempo de UI y sigue contando con la tienda abierta.
- Invulnerabilidad solo evita daño dirigido al jugador; no protege a animales ni recintos.
- El daño extra de Fuerza se aplica solo a zombis para no alterar otras entidades del mapa.
- La tienda escucha T en la fase de entrada para que otros controles de interfaz no consuman la pulsación y bloqueen aperturas posteriores.
- Si Fuerza termina cargando dos cajas, el conteo se conserva y las reglas de movimiento/armas de carga siguen activas hasta vaciarlo.
- No se modifica la regla de configuración: los valores de balance permanecen en `.tres`.
