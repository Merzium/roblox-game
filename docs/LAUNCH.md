# Guía de lanzamiento

Lo que solo puedes hacer tú, en orden. Los pasos 1 a 3 bastan para jugar en privado.
Nada de esto se ha probado en Roblox Studio todavía: el paso 3 es la primera prueba real.

## 1. Abrir el juego
1. Descarga `GrowAndSteal.rbxl` y ábrelo con Roblox Studio (doble clic).
2. **File > Publish to Roblox > Create new game**. Déjalo **privado**.
3. **File > Game Settings > Security**: activa **Enable Studio Access to API Services**. Sin esto no se guarda el progreso en Studio.

Para generar el archivo desde el código: `tools/check.sh build` crea `out/GrowAndSteal.rbxl`.

## 2. Ajustes de la experiencia
En **Game Settings** o en create.roblox.com:

| Ajuste | Valor |
|---|---|
| Jugadores por servidor | **8** (hay 8 islas; con más, alguien se quedaría sin isla) |
| Dispositivos | Ordenador, móvil y tablet |
| Tipo de avatar | R15 |
| Cuestionario de madurez | Respóndelo tú con sinceridad: no hay violencia realista ni azar de pago; sí hay intercambios entre jugadores y compras opcionales |

## 3. Primera prueba en Studio
Abre **View > Output** y pulsa **Play**. No debe salir ningún texto rojo.

- [ ] Apareces en tu isla y el tutorial te guía hasta la primera evolución (unos 4 minutos)
- [ ] El mapa se ve bien: luz, tacos en las superficies, agua, portales, nada parpadea
- [ ] Al andar sobre un huevo del bosque lo coges, y el muro de la segunda zona se abre por 250 monedas
- [ ] Las criaturas se mueven, comen y evolucionan con sus partículas
- [ ] Sales, vuelves a entrar y tu progreso sigue ahí
- [ ] **Test > Clients and Servers, 2 jugadores**: robar, atrapar al ladrón, escudo, intercambio, kudos y visita. El robo exige 15 minutos de juego previo a los dos: para probarlo antes, baja `STEAL_MIN_PLAYTIME` en `Config/Balance` y vuelve a dejarlo en 900
- [ ] **Test > Device Emulator** con un móvil pequeño: todo se lee y se puede tocar
- [ ] En un móvil de verdad, con varias islas llenas: fluidez aceptable (30 fps o más)

**Si las superficies se ven lisas, sin tacos:** Roblox tiene en desuso las superficies clásicas y no he podido confirmar que sigan dibujándose.
1. Abre **Material Manager**, elige **Plastic** y crea una variante llamada `Studs`.
2. En **Color** pon `assets/textures/studs_color.png`, en **Normal** `assets/textures/studs_normal.png` y en **Studs Per Tile** `4`.
3. Marca la variante como sustituta de Plastic. Cambia todo el juego de una vez, criaturas incluidas.

## 4. Sonido
Subir audio es público, lo revisa Roblox y no se puede deshacer, por eso no está hecho.

1. Escucha los 28 archivos de `assets/audio` y descarta los que no te gusten.
2. Súbelos en create.roblox.com > **Creations > Development Items > Audio**, con la misma cuenta o grupo dueño del juego.
3. Pega cada id en `src/client/Fx/SoundIds.luau`. Hasta entonces suenan efectos de Roblox y no hay música.

## 5. Pases y productos (opcional)
Con id 0 la tienda muestra «Pronto» y no vende nada. Créalos en create.roblox.com > tu juego > **Monetization** y pega los ids en `src/shared/Config/Products.luau`.

| Pase | Robux | | Producto | Robux |
|---|---|---|---|---|
| `vip` | 249 | | `basket_small` | 25 |
| `den` | 149 | | `basket_large` | 79 |
| `themes` | 199 | | `sap_crate` | 49 |
| `effects` | 149 | | `fireworks` | 15 |
| `decor` | 99 | | | |

El precio que se cobra es el que pongas en Roblox: si lo cambias, actualiza también el archivo.
Compra cada uno una vez en Studio (es una compra simulada, no cobra) y comprueba que llega.

## 6. Antes de hacerlo público
- [ ] Pasos 1 a 4 completos y sin errores en Output
- [ ] Una sesión de 30 minutos con 4 a 8 personas reales
- [ ] Icono (512 x 512) y al menos 3 miniaturas (1920 x 1080), hechas con capturas reales del juego
- [ ] Descripción en español e inglés
- [ ] Una copia de `GrowAndSteal.rbxl` guardada
- [ ] Cambia la experiencia a **Public**

## 7. Después del lanzamiento
Retención (D1, D7, D30), duración de sesión y conversión a compra las calcula Roblox en **Analytics**. El juego añade:

| Qué mirar | Evento | Señal de problema |
|---|---|---|
| Tutorial | embudo de iniciación, 8 pasos | un paso pierde más del 20 % |
| Primera evolución | `seconds_to_first_evolved` | mediana muy por encima de 240 s |
| Primer robo | `seconds_to_first_stolen` | casi nadie llega |
| Equilibrio del robo | `stealAttempts`, `stolen`, `defended` | se logra menos del 30 % o más del 70 % |
| Economía | fuentes y gastos de monedas y gemas | las monedas se acumulan sin gastarse |
| Avance | `biome_desert`, `biome_frost` | muy lejos de 17 y 95 minutos |

Los umbrales son puntos de partida, no datos medidos en este juego.

## Añadir contenido
| Qué | Dónde |
|---|---|
| Ajustar la economía | `src/shared/Config`, y luego `lune run tests/economy_sim` |
| Evento | fila en `Config/Events`, módulo en `src/server/Events` y su recompensa en `EventService` |
| Criatura | fila en `Config/Species`, modelo en `build/creatures` y nombre en `Locale/Core` |
| Misión o logro | `Config/Quests`, `Config/Achievements` y sus textos en `Locale/Server` |

Después de cualquier cambio: `tools/check.sh`.
