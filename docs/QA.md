# QA: qué está probado y qué no

Todo lo de aquí se ejecuta sin Roblox Studio, con un simulador propio que corre el código real del servidor y del cliente sobre el mapa final. **No es Roblox:** no hay física, red, luz ni pantalla reales.

`tools/check.sh` lo repite todo en paralelo en un minuto, más o menos.

## Probado automáticamente
| Qué | Suite | Resultado |
|---|---|---|
| Partida completa de dos jugadores: tutorial, desierto, runas, misiones, robo, intercambio, los 4 eventos y volver 2 horas después | `e2e` | 21 bien |
| 8 jugadores haciendo de todo durante 60 minutos simulados: ni una moneda sin explicar ni una criatura perdida o duplicada | `soak` | 4 bien |
| Guardado, intercambios con caídas del servidor en cada paso, compras, límites | `core` | 44 bien |
| Crecer, recolectar, robar, defender, eventos | `gameplay` | 34 bien |
| Trampas: posiciones falsas, cuentas compinchadas, reconexiones, vender lo comprado con Robux | `security` | 12 bien |
| Interfaz en español e inglés, sin textos a medias | `ui`, `e2e` | 18 bien, más la partida completa |
| Efectos, sonido, guía e interacciones | `client` | 19 bien |
| Las 24 criaturas en todas sus etapas, formas y mutaciones | `creatures` | 9 bien |
| Ritmo de la economía y reglas puras | `economy_sim`, `logic` | 18 bien |
| Memoria: 21 rondas de robar, evolucionar, abrir paneles y reaparecer | `leak` | 2 bien, sin crecimiento |
| Tipos contra la API de Roblox | `types` | sin errores |

En la partida completa se adelantan a mano monedas, descubrimientos y tiempo de juego cuando lo único que falta es esperar.

## Medido
| Qué | Valor |
|---|---|
| Datos por jugador con 8 islas llenas | 0,5 KB/s; 0,9 KB/s con todos en el evento del gigante |
| Piezas cargadas a 384 studs | plaza 7.560 · isla llena 5.564 · hielo 2.322 · bosque 2.680 · desierto 2.091 |
| Piezas a 128 studs, el mínimo en móviles lentos | entre 801 y 2.084 |
| Interfaz | 537 objetos cerrada; cada panel se crea al abrirlo y se borra al cerrarlo |

**El mayor coste en el cliente es animar criaturas** en una isla llena. En móvil solo se animan a máxima velocidad las que están a menos de 22 studs.

## Solo se puede comprobar en Studio o en un dispositivo
- Que el juego arranque sin errores en Roblox real
- Fluidez en un móvil de gama baja, sobre todo en la plaza y en una isla llena
- Luz, tacos de las superficies, textos de los carteles, partículas y fuentes
- Volumen y calidad del sonido, a oído
- Guardado contra los servidores de Roblox, compras reales y robos con retraso de red
- Si es divertido: hace falta gente jugando

## Riesgos conocidos
- Un tramposo que lleve una criatura puede moverse demasiado rápido. Solo se exige el tiempo mínimo del trayecto; endurecerlo castigaría a jugadores con mala conexión.
- Dos cuentas de la misma persona pueden ganar algunas monedas robándose y defendiéndose. Está limitado por tiempos de espera.
- Cambiar de servidor reinicia los tiempos de espera del robo.
- Si los servidores de guardado de Roblox fallan más de unos 15 segundos justo al salir, se pierde lo hecho desde el último guardado (2 minutos como mucho).
