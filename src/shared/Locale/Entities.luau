--!strict
-- Names of the entities and the line the codex says about each: id = { es, en, es line, en line }.
local rows: { [string]: { string } } = {
	Cinderhusk = { "Cáscara de Ceniza", "Cinderhusk", "El fuego se quedó. Quien ardía, no.", "The fire stayed. Whoever burned did not." },
	Candlewight = { "Velador de Cera", "Candlewight", "Alguien olvidó apagarlo hace cien años.", "Someone forgot to blow it out a century ago." },
	Murmur = { "Murmullo", "Murmur", "Tres máscaras que nunca están de acuerdo.", "Three masks that never agree." },
	Keywarden = { "Guardián de la Cerradura", "Keywarden", "Algo sujeta la puerta desde el otro lado.", "Something holds the door from the other side." },
	Tether = { "El Atado", "Tether", "La cadena no lo castiga: evita que caiga hacia arriba.", "The chain is no punishment: it stops it falling upwards." },
	BellPenitent = { "Campana Penitente", "Bell Penitent", "Tocó una vez de más y aún lo lamenta.", "It rang once too often and still regrets it." },
	BloodMoon = { "Luna de Sangre", "Blood Moon", "Incuba una luna que no debe despertar.", "It broods over a moon that must not wake." },
	Watcher = { "El Vigilante", "The Watcher", "Nunca parpadean todos a la vez.", "They never all blink at once." },
	Rootshade = { "Sombra de Raíz", "Rootshade", "Una raíz que aprendió a ponerse en pie.", "A root that learnt to stand." },
	Menhir = { "Menhir Errante", "Wandering Menhir", "Cuatro piedras que recuerdan ser alguien.", "Four stones that remember being someone." },
	LanternWidow = { "Viuda del Farol", "Lantern Widow", "Guarda su cara en el farol para no perderla.", "She keeps her face in the lantern so as not to lose it." },
	Idol = { "Ídolo Giratorio", "Turning Idol", "Se gira hacia la cara que mereces.", "It turns to the face you deserve." },
	Weeper = { "La Plañidera", "The Weeper", "Sus lágrimas suben al cielo.", "Her tears rise to the sky." },
	Thornmaw = { "Fauces de Espino", "Thornmaw", "Una flor que se abre hacia dentro.", "A flower that opens inwards." },
	VeilOracle = { "Oráculo Velado", "Veil Oracle", "Son sus manos las que ven.", "Its hands do the seeing." },
	AbyssWalker = { "Caminante del Abismo", "Abyss Walker", "Cruzó el abismo a pie. Para eso son las piernas.", "It crossed the abyss on foot. That is what the legs are for." },
	HollowRegent = { "Regente Hueco", "Hollow Regent", "La corona sigue aquí. Al rey no lo encontraron.", "The crown is still here. The king was never found." },
	Emberscribe = { "Grimorio Ígneo", "Emberscribe", "Arde cada noche y se reescribe cada mañana.", "It burns every night and rewrites itself every morning." },
	Shackle = { "La Jaula Viva", "The Living Cage", "Lo que encerraba se fue. La jaula aprendió.", "What it held is gone. The cage learned." },
	FurnaceSaint = { "Santo del Horno", "Furnace Saint", "Una capilla que camina y quema canciones.", "A walking chapel that burns songs." },
	ObsidianTwins = { "Gemelos de Obsidiana", "Obsidian Twins", "Uno aceptó partirse para que el otro saliera.", "One agreed to be split so the other could leave." },
	GlitchDemon = { "Demonio Corrupto", "Glitch Demon", "Fotograma 1: ahí. Fotograma 2: detrás de ti.", "Frame 1: there. Frame 2: behind you." },
	PyreJudge = { "Juez de la Pira", "Pyre Judge", "Pesa lo que hiciste contra lo que callaste.", "It weighs what you did against what you hid." },
	FallenSeraph = { "Serafín Caído", "Fallen Seraph", "Un ala recuerda el cielo. La otra, la caída.", "One wing remembers the sky. The other, the landing." },
	CinderThrone = { "Trono de Brasas", "Cinder Throne", "El rey es la silla.", "The king is the chair." },
	HaloNovice = { "Novicio del Halo", "Halo Novice", "Recién creado. Aún no sabe dónde es arriba.", "Newly made. It has yet to learn which way is up." },
	GlassChoir = { "Coro de Cristal", "Glass Choir", "Cinco gargantas, una sola nota.", "Five throats, a single note." },
	Astrolabe = { "Astrolabio Vivo", "Living Astrolabe", "Un mapa del cielo que empezó a opinar.", "A map of the sky that began to have opinions." },
	StarShepherd = { "Pastor de Estrellas", "Star Shepherd", "Las cuenta cada noche. Siempre falta una.", "It counts them every night. One is always missing." },
	HollowMirror = { "Espejo Hueco", "Hollow Mirror", "Refleja a alguien. Nunca a quien mira.", "It reflects someone. Never the one looking." },
	VoidAngel = { "Ángel del Vacío", "Void Angel", "Cada cual recuerda una cara distinta.", "Everyone remembers a different face." },
	Seraph09 = { "Serafín-09", "Seraph-09", "Los ocho anteriores siguen volando.", "The previous eight are still flying." },
	FateLoom = { "Telar del Destino", "Fate Loom", "Tu hilo es el rojo.", "Yours is the red thread." },
	DawnWheel = { "Rueda del Alba", "Dawn Wheel", "Ruedas dentro de ruedas, y todas despiertas.", "Wheels within wheels, and all of them awake." },
	Unmade = { "El Deshecho", "The Unmade", "Algo lo borra cubo a cubo. Aún no lo sabe.", "Something erases it cube by cube. It has not noticed." },
	CometHeart = { "Corazón de Cometa", "Comet Heart", "Cruzó nueve cielos y aún late.", "It crossed nine skies and still beats." },
	TitanHand = { "Mano del Titán", "Titan Hand", "Todavía busca a su dueño.", "It is still looking for its owner." },
	ForgottenGod = { "Dios Olvidado", "Forgotten God", "Nadie le reza ya. No se enfada: espera.", "Nobody prays to it now. It is not angry: it waits." },
	Paradox = { "Paradoja", "Paradox", "Sigue el borde y llegarás antes de salir.", "Follow the edge and you arrive before you leave." },
	Eclipse = { "Eclipse", "Eclipse", "Una mitad siempre se está marchando.", "One half is always leaving." },
	CrownEngine = { "Motor de la Corona", "Crown Engine", "Decide quién reina. Nunca ha dicho que sí.", "It decides who reigns. It has never said yes." },
	Nameless = { "Sin Nombre", "The Nameless", "[ línea eliminada ]", "[ line removed ]" },
	LastDoor = { "La Última Puerta", "The Last Door", "Se abre hacia dentro, estés donde estés.", "It opens inwards, wherever you stand." },
	Zero = { "Cero", "Zero", "Antes del uno, estaba esto.", "Before one, there was this." },
	FirstDream = { "El Primer Sueño", "The First Dream", "Lo primero que alguien imaginó. Te sigue imaginando.", "The first thing ever imagined. It is still imagining you." },
}

local out: { [string]: { es: string, en: string } } = {}
for id, r in rows do
	out["species_" .. id] = { es = r[1], en = r[2] }
	out["lore_" .. id] = { es = r[3], en = r[4] }
end
return out
