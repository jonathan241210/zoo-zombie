# Spec 007: Tienda y jeringas

**Estado:** aprobada por solicitud de implementación · **Versión:** 0.1 · **Fecha:** 2026-11-28
**Plan:** [`plans/007-tienda-jeringas.md`](../plans/007-tienda-jeringas.md) · **Tareas:** [`tasks/007-tienda-jeringas.md`](../tasks/007-tienda-jeringas.md)

---

## 1. Resumen

Durante una partida, el jugador puede abrir una tienda con **T** y gastar las monedas acumuladas en paquetes de jeringas: **Adrenalina** (verde), **Salud** (azul) y **Fuerza** (roja). Cada tarjeta tiene un cooldown de compra independiente de cinco segundos. Comprar añade existencias al inventario y cierra la tienda. Se inyectan con **3** (Adrenalina), **4** (Salud) y **5** (Fuerza). El HUD, debajo del minimapa, muestra existencias y monedas gastadas por tipo.

La tienda pausa el mundo mientras está abierta. El reloj de supervivencia y las amenazas no avanzan durante la compra. El HUD de inventario solo muestra las dosis disponibles; no muestra historial de gasto.

## 2. Historias de usuario

- **HU-01:** Como jugador, quiero abrir la tienda con T para elegir una mejora durante la partida.
- **HU-02:** Como jugador, quiero gastar mis monedas en mejoras con efectos y colores fáciles de distinguir.
- **HU-03:** Como jugador, quiero guardar las dosis y decidir cuándo inyectarme con las teclas 3, 4 y 5.
- **HU-04:** Como jugador, quiero ver las dosis que tengo y reconocer cada inyección por un radial blur de su color.

## 3. Requisitos funcionales

| ID | Requisito |
|---|---|
| RF-01 | T abre una ventana emergente de tienda durante la partida. La tienda pausa el mundo y el reloj de supervivencia; Esc cierra la ventana y reanuda la partida. |
| RF-02 | La tienda muestra saldo actual y tres tarjetas: Adrenalina verde, Salud azul y Fuerza roja. Cada tarjeta muestra precio, descripción, disponibilidad y su cooldown de compra independiente: 5, 4, 3, 2, 1; al llegar a 0 vuelve a habilitarse si se cumplen las otras condiciones. |
| RF-03 | Comprar descuenta el precio solo si hay monedas suficientes. La compra cierra la tienda. Los precios iniciales configurables son Salud 15, Fuerza 25 y Adrenalina 30 monedas. |
| RF-04 | Cada compra de Salud agrega 3 dosis al inventario. La tecla 4 consume una dosis y cura 20 puntos; si la vida actual es 10 o menos, añade 15 puntos de cura. Nunca supera la vida máxima y no se consume si la vida ya está completa. Al inyectarla, muestra un radial blur azul breve. |
| RF-05 | Cada compra de Adrenalina agrega 1 dosis al inventario, hasta un máximo configurable de 3. La tecla 3 consume una dosis y activa durante 10 s: invulnerabilidad al daño de zombis, aumento de velocidad del jugador de 30% y reducción de velocidad de todos los zombis de 30%. Al inyectarla, muestra un radial blur verde breve. No se consume una dosis si Adrenalina ya está activa. |
| RF-06 | Cada compra de Fuerza agrega 2 dosis al inventario. La tecla 5 consume una dosis y activa o renueva durante 15 s: aumenta 20% la velocidad del jugador y 50% el daño que hacen sus armas a zombis. Al inyectarla, muestra un radial blur rojo breve. Permite recoger y transportar hasta dos cajas de comida; mientras carga una o dos cajas no puede usar armas. Las cajas se alimentan o se sueltan de una en una. |
| RF-07 | La capacidad adicional permite recoger la segunda caja solo mientras Fuerza está activa. Si el efecto termina con dos cajas cargadas, el jugador conserva ambas, puede soltarlas o alimentarlas, y no puede recoger más hasta volver al límite normal. |
| RF-08 | Los efectos temporales muestran su duración restante en la interfaz. Cada inyección presenta un radial blur claramente perceptible, teñido según el efecto, que se desvanece; no se mantiene un contorno alrededor de la vida. Si se renueva el mismo potenciador, el temporizador vuelve a su duración configurada. Fuerza y Adrenalina pueden coexistir y sus aumentos de velocidad se multiplican. |
| RF-09 | La duración, precios, cantidades de cura, límites de cargas, cooldowns, porcentajes, colores y tiempos de los efectos se configuran en un recurso `.tres`. |
| RF-10 | La referencia de controles incluye T para abrir la tienda y 3, 4 y 5 para inyectar Adrenalina, Salud y Fuerza. |
| RF-11 | Cada compra agrega el paquete configurado: 3 dosis de Salud, 2 de Fuerza o 1 de Adrenalina. El costo actual de cada tarjeta se cobra una vez por paquete. |
| RF-12 | El HUD muestra bajo el minimapa tres tarjetas compactas codificadas por color, con la tecla de uso y dosis disponibles. Al inyectar baja el inventario. No se registra ni se muestra gasto acumulado por categoría. |
| RF-13 | En la primera oleada los zombis solo persiguen y atacan al jugador; ignoran animales escapados y recintos. |
| RF-14 | Durante la segunda oleada, los rompedores comparten un único objetivo de recinto y pasan al siguiente recinto atacable cuando el actual cae. Los cazadores siguen al jugador. |
| RF-15 | Hay 3 grupos de comida repartidos por el mapa, a distancia moderada de los recintos principales. Cada grupo tiene 3 cajas activas; el stock se repone con el cooldown configurado. |
| RF-16 | Los tres grupos de comida aparecen como puntos verdes en el minimapa para que el jugador encuentre el stock real. |

## 4. Valores configurables iniciales

| Valor | Inicial |
|---|---:|
| Costo por paquete Salud / Fuerza / Adrenalina | 15 / 25 / 30 monedas |
| Dosis por compra Salud / Fuerza / Adrenalina | 3 / 2 / 1 |
| Cura Salud; bono con vida crítica | 20; +15 con 10 de vida o menos |
| Cooldown independiente por tarjeta | 5 s |
| Adrenalina: duración, velocidad del jugador, velocidad zombi | 10 s, ×1.30, ×0.70 |
| Fuerza: duración, velocidad del jugador, daño a zombis, capacidad | 15 s, ×1.20, ×1.50, 2 cajas |
| Cargas máximas de Adrenalina almacenadas | 3 |
| Duración inicial del radial blur | 1.1 s |
| Intensidad inicial del radial blur | 0.09 |
| Color Salud / Fuerza / Adrenalina | Azul / rojo / verde |
| Grupos y cajas por grupo | 3 grupos × 3 cajas |

## 5. Criterios de aceptación

- **CA-01:** Al presionar T durante la partida aparece la tienda, el mundo y el reloj se detienen; Esc cierra la ventana y el juego continúa.
- **CA-02:** Cada compra válida descuenta el precio, cierra la tienda y activa el cooldown de cinco segundos solo en la tarjeta comprada. Sin saldo suficiente no se cobra ni se concede el efecto.
- **CA-03:** La tienda agrega 3 dosis de Salud por compra; 4 consume una cuando falta vida, cura según las reglas y presenta radial blur azul breve.
- **CA-04:** La tienda agrega 1 dosis de Adrenalina por compra; 3 consume una. Mientras dura, el jugador corre 30% más rápido, no recibe daño de zombis y todos los zombis se mueven 30% más lento. La inyección muestra radial blur verde; no hay borde alrededor de la vida.
- **CA-05:** La tienda agrega 2 dosis de Fuerza por compra; 5 consume una. Fuerza dura 15 s, aumenta velocidad 20% y daño a zombis 50%, presenta radial blur rojo breve y permite llevar dos cajas. Al expirar con dos cajas, ambas siguen disponibles para alimentar o soltar.
- **CA-06:** Las cajas se gastan de una en una al alimentar o soltar; la velocidad reducida y la restricción de armas por carga siguen vigentes.
- **CA-07:** Fuerza y Adrenalina activas a la vez aplican ambos efectos y sus multiplicadores se combinan.
- **CA-08:** Los controles T, 3, 4 y 5 aparecen en el menú de controles; los textos de tienda, inventario y efectos existen en español e inglés.
- **CA-09:** Bajo el minimapa se ven las existencias de las tres categorías; la existencia baja al inyectar y no aparece un contador de gasto.
- **CA-10:** En la primera oleada cada zombi elige al jugador como único objetivo. En la segunda, los breakers comparten un solo recinto activo por vez.
- **CA-11:** El mapa inicia con tres grupos de tres cajas colocados a distancia moderada de los recintos; el stock vuelve a aparecer tras el tiempo configurado.
- **CA-12:** Los puntos verdes del minimapa coinciden con los tres grupos de comida activos.

## 6. Supuestos

- Los precios y porcentajes anteriores son valores iniciales de balance, no definitivos; todos quedan editables en el recurso de configuración.
- La tienda congela la partida para que el jugador no reciba ataques mientras decide. El contador de cooldown de compra es independiente del reloj de la partida.
- Adrenalina puede almacenarse hasta tres cargas. Cada compra de paquete cuesta el precio actual de la tarjeta sin multiplicarlo por el número de dosis. Usar Fuerza mientras sigue activa renueva el temporizador y consume una dosis; una dosis de Adrenalina no se consume si ya está activa.
- El límite de dos cajas termina al expirar Fuerza, pero las cajas que ya lleva el jugador no se descartan.
