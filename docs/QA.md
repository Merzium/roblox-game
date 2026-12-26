# QA: qué está probado y qué no

Todo lo de aquí se ejecuta sin Roblox Studio, con un simulador propio que corre el código real del servidor y del cliente sobre el mapa final. **No es Roblox:** no hay física, red, luz ni pantalla reales.

`tools/check.sh` lo repite todo en paralelo en unos dos minutos.

## Probado automáticamente
| Qué | Suite | Resultado |
|---|---|---|
| Partida completa de dos jugadores a pie: coger, llevar, colocar, cobrar, mejorar, ampliar, desierto, runas, misiones, robo, intercambio, 4 eventos y volver 2 horas después | `e2e` | 21 bien |
| 8 jugadores haciendo de todo durante 60 minutos simulados: ni una moneda sin explicar ni un objeto perdido o duplicado | `soak` | 4 bien |
| Guardado, intercambios con caídas del servidor en cada paso, compras (paquetes de gemas y colección incluidos), límites | `core` | 45 bien |
| Aparición, transporte, pedestales, dinero, santuario, robo, defensa, renacer y los 7 eventos | `gameplay` | 41 bien |
| Trampas: posiciones falsas, cuentas compinchadas, reconexiones, vender ecos | `security` | 13 bien |
| Interfaz en español e inglés, sin textos a medias | `ui`, `e2e` | 19 bien, más la partida completa |
| Efectos, sonido, guía, interacciones y temas que repintan el santuario | `client` | 24 bien |
| Las 45 entidades en sus 4 aspectos y todas las variantes | `creatures` | 10 bien |
| Ritmo de la economía y reglas puras | `economy_sim`, `logic` | 27 bien |
| Memoria: 21 rondas de robar, mejorar, abrir paneles y reaparecer | `leak` | 2 bien, sin crecimiento |
| Tipos contra la API de Roblox | `types` | sin errores |

En la partida completa se adelantan a mano monedas, descubrimientos y tiempo de juego cuando lo único que falta es esperar.

## Ritmo simulado
Un jugador normal que juega solo, no roba y se salta los eventos (mitad de cinco partidas):

| Qué | Minuto |
|---|---|
| Primera entidad colocada | 1 |
| Primer terreno nuevo | 5 |
| Segunda y tercera zona de las Ruinas | 2 y 8 |
| Abismo de Ceniza | 13 |
| Agujas Celestes | 42 |
| Primera épica / legendaria / mítica | 16 / 27 / 75 |
| Primera divina / celestial / prohibida | 92 / 126 / 165 |
| Santuario con todo el terreno | 89 |
| Primer renacimiento / quinto | 124 / 290 |
| Primera secreta | unas 9 horas (de 3,6 a más de 10) |

## Medido
Las dos primeras filas son de la versión anterior a las entidades nuevas y no se han repetido.

| Qué | Valor |
|---|---|
| Datos por jugador con 8 parcelas llenas | 18 B/s parado; 0,9 KB/s con todos en el evento del gigante |
| Piezas cargadas a 384 studs | plaza 10.748 · parcela llena 8.401 · bosque 2.519 · hielo 2.182 · desierto 1.904 |
| Piezas a 128 studs, el mínimo en móviles lentos | entre 708 y 2.373 |
| Interfaz | 912 objetos cerrada (los iconos de dibujo tienen más piezas); cada panel se crea al abrirlo y se borra al cerrarlo |

**El mayor coste en el cliente es animar los objetos** en una parcela llena, que ahora tiene hasta 24 en vez de 12. En móvil solo se animan a máxima velocidad los que están a menos de 22 studs.
La plaza con las 8 parcelas llenas es el punto más pesado: es lo primero que hay que mirar en un móvil real.

## Solo se puede comprobar en Studio o en un dispositivo
- Que el juego arranque sin errores en Roblox real
- Fluidez en un móvil de gama baja, sobre todo en la plaza y en una parcela llena
- Luz, tacos de las superficies, textos de los carteles, partículas y fuentes
- Volumen y calidad del sonido, a oído
- Guardado contra los servidores de Roblox, compras reales y robos con retraso de red
- Si es divertido: hace falta gente jugando

## Riesgos conocidos
- Un tramposo que lleve un objeto puede moverse demasiado rápido. Solo se exige el tiempo mínimo del trayecto; endurecerlo castigaría a jugadores con mala conexión.
- Dos cuentas de la misma persona pueden ganar algunas monedas robándose y defendiéndose. Está limitado por tiempos de espera.
- Cambiar de servidor reinicia los tiempos de espera del robo.
- Si los servidores de guardado de Roblox fallan más de unos 15 segundos justo al salir, se pierde lo hecho desde el último guardado (2 minutos como mucho).
