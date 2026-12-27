# Guía de lanzamiento

Lo que solo puedes hacer tú, en orden. Los pasos 1 a 3 bastan para jugar en privado.
Nada de esto se ha probado en Roblox Studio todavía: el paso 3 es la primera prueba real.

## 1. Abrir el juego
1. Descarga `GrowAndSteal.rbxl` y ábrelo con Roblox Studio (doble clic).
2. **File > Publish to Roblox > Create new game**. Déjalo **privado**.
3. **File > Game Settings > Security**: activa **Enable Studio Access to API Services**. Sin esto no se guarda el progreso en Studio.

4. **File > Game Settings > Security**: activa **Allow Mesh / Image APIs**. Con esto se ven los modelos de Blender. Sin esto el juego funciona igual, pero con los modelos sencillos hechos de piezas.
5. Antes de publicar, busca el mismo permiso para la experiencia en create.roblox.com (**Enable Mesh / Image APIs**). Roblox puede pedir que tu cuenta tenga la edad o la identidad verificada.

Para generar el archivo desde el código: `tools/check.sh build` crea `out/GrowAndSteal.rbxl`.

## 2. Ajustes de la experiencia
En **Game Settings** o en create.roblox.com:

| Ajuste | Valor |
|---|---|
| Jugadores por servidor | **8** (hay 8 santuarios; con más, alguien se quedaría sin la suya) |
| Dispositivos | Ordenador, móvil y tablet |
| Tipo de avatar | R15 |
| Cuestionario de madurez | Respóndelo tú con sinceridad: no hay violencia realista ni azar de pago; sí hay intercambios entre jugadores y compras opcionales |

## 3. Primera prueba en Studio
Abre **View > Output** y pulsa **Play**. No debe salir ningún texto rojo.

- [ ] Apareces en tu santuario y una flecha te guía: coger una entidad, colocarlo, cobrar y mejorarlo (menos de 1 minuto); el tutorial entero son unos 4
- [ ] El mapa se ve bien: luz, tacos en las superficies, agua, portales, nada parpadea
- [ ] Las criaturas, los cofres, los árboles y los monumentos son los modelos de Blender (caras, telas, cuernos), no bloques. Si solo ves bloques, falta el permiso del paso 1.4; si sale un aviso amarillo que empieza por `[Meshes]`, cópiamelo
- [ ] Los modelos tienen sombras suaves pintadas y su color no se ve ni quemado ni casi negro
- [ ] Antes del primer minuto ganas el **Impulso**: tecla Q en ordenador, botón redondo en móvil. No atraviesa paredes
- [ ] En las Ruinas, una criatura salta, otra tiene piedras alrededor y otra un ojo: se entiende qué hacer sin leer
- [ ] Un cofre se abre levantando la tapa y las monedas vuelan hacia ti
- [ ] La carrera de aros empieza en el altar cerca de la entrada; al acabar sale tu medalla
- [ ] Coges una entidad del Umbral: gira hacia ti, la llevas encima de la cabeza y al colocarla en un pedestal empieza a dar dinero
- [ ] Al comprar terreno el santuario crece de verdad, y el muro de la segunda zona de las Ruinas se abre por 500 monedas con su presentación
- [ ] Una legendaria o mejor ocupa la pantalla unos segundos y se quita con un toque
- [ ] En **Ajustes** del juego, con el temblor apagado, la cámara no se mueve sola
- [ ] Las entidades se mueven y cambian de aspecto a los niveles 5, 12 y 25, con sus partículas
- [ ] Sales, vuelves a entrar y tu progreso sigue ahí
- [ ] **Test > Clients and Servers, 2 jugadores**: quitarle a otro lo que lleva en las manos, robar de su parcela, atrapar al ladrón, escudo, intercambio, aplauso y visita. Robar exige 10 minutos de juego previo a los dos: para probarlo antes, baja `STEAL_MIN_PLAYTIME` en `Config/Balance` y vuelve a dejarlo en 600
- [ ] **Test > Device Emulator** con un móvil pequeño: todo se lee y se puede tocar
- [ ] En un móvil de verdad, con varias parcelas llenas: fluidez aceptable (30 fps o más)

**Si las superficies se ven lisas, sin tacos:** Roblox tiene en desuso las superficies clásicas y no he podido confirmar que sigan dibujándose.
1. Abre **Material Manager**, elige **Plastic** y crea una variante llamada `Studs`.
2. En **Color** pon `assets/textures/studs_color.png`, en **Normal** `assets/textures/studs_normal.png` y en **Studs Per Tile** `4`.
3. Marca la variante como sustituta de Plastic. Cambia todo el juego de una vez, objetos incluidos.

## 4. Sonido
Subir audio es público, lo revisa Roblox y no se puede deshacer, por eso no está hecho.

1. Escucha los 66 archivos de `assets/audio` y descarta los que no te gusten.
2. Súbelos en create.roblox.com > **Creations > Development Items > Audio**, con la misma cuenta o grupo dueño del juego.
3. Pega cada id en `src/client/Fx/SoundIds.luau`. Hasta entonces suenan efectos de Roblox y no hay música.

## 5. Pases y productos (opcional)
Con id 0 la tienda muestra «Pronto» y no vende nada. Créalos en create.roblox.com > tu juego > **Monetization** y pega los ids en `src/shared/Config/Products.luau`.

| Clave | Robux | Qué da |
|---|---|---|
| `vip` (pase) | 249 | etiqueta, estela real y 8 huecos de almacén |
| `den` (pase) | 149 | 24 huecos de almacén |
| `themes` (pase) | 199 | 4 temas de santuario: Sakura, Otoño, Infernal y Celestial |
| `effects` (pase) | 149 | auras de luciérnagas y cometas, llegadas de tormenta y grieta |
| `decor` (pase) | 99 | portal, guardián dorado y esfera de los mundos |
| `looks` (pase) | 299 | los tres pases anteriores juntos (por separado, 447) |
| `gems1` / `gems2` / `gems3` (productos) | 49 / 129 / 249 | 150 / 450 / 1000 gemas, que solo compran adornos |
| `fireworks` (producto) | 15 | fuegos artificiales para todo el servidor |

Nada de esto da entidades, monedas ni ventaja al robar.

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
| Tutorial | embudo de iniciación: coger, colocar, cobrar, mejorar, usar un poder, abrir un cofre, ganar un reto, ampliar, robar, renacer | un paso pierde más del 20 % |
| Primer objeto colocado | `seconds_to_first_placed` | mediana muy por encima de 60 s |
| Primer renacimiento | `seconds_to_first_rebirths` | muy lejos de 2 horas |
| Primer robo | `seconds_to_first_stolen` | casi nadie llega |
| Equilibrio del robo | `stealAttempts`, `stolen`, `snatched`, `defended` | se logra menos del 30 % o más del 70 % |
| Economía | fuentes y gastos de monedas y gemas | las monedas se acumulan sin gastarse |
| Avance | `biome_desert`, `biome_frost` | muy lejos de 9 y 34 minutos de juego |

Los umbrales son puntos de partida, no datos medidos en este juego.

## Añadir contenido
| Qué | Dónde |
|---|---|
| Ajustar la economía | `src/shared/Config`, y luego `lune run tests/economy_sim` |
| Evento | fila en `Config/Events`, módulo en `src/server/Events` y su recompensa en `EventService` |
| Objeto | fila en `Config/Species`, modelo de Blender en `build/blender/creatures`, su versión de piezas en `build/creatures` y nombre en `Locale/Core` |
| Probabilidades | `Config/Drops` (cada fila suma 100; son las que ve el jugador en el mapa) |
| Modelo de Blender | un script en `build/blender/props` o `creatures` y `python build/blender/run.py Nombre --render` |
| Encargo, poder, reto, cofre o carrera | `Config/Tasks`, `Keeper`, `Tempers`, `Secrets`, `Trials` |
| Misión o logro | `Config/Quests`, `Config/Achievements` y sus textos en `Locale/Server` |

Después de cualquier cambio: `tools/check.sh`.

## Modelos de Blender (opcional)
`assets/blender` tiene los 97 modelos en formato GLB para abrirlos en Blender o importarlos a mano en Studio (**File > Import 3D**). No hace falta para jugar: el juego ya los lleva dentro.
Si prefieres modelos importados, por ejemplo para no depender del permiso: guárdalos en `ReplicatedStorage.Assets.ImportedMeshes` con el nombre `Modelo__1`, `Modelo__2`… (una pieza por malla, en el orden de `assets/meshes`) y el juego los usará.

## Figma (opcional)
`docs/figma` tiene 53 archivos SVG: la lámina del sistema visual y 26 pantallas reales en ordenador y móvil.
1. Instala en tu ordenador las fuentes gratuitas **Grenze Gotisch** y **Titillium Web** (Google Fonts); sin ellas Figma cambia la letra.
2. Arrastra los SVG a un archivo de Figma: las capas llevan el mismo nombre que en el juego y los textos se pueden editar. Las entidades en 3D entran como imagen.
3. Los cambios que hagas en Figma no vuelven solos al juego: enséñamelos y los paso al código.

Para regenerarlos: `node tools/ui_render.mjs '^hud$|^bag$' --sizes 1366x768 --svg docs/figma`.
