--!strict
-- The player's own growth: ranks, talents, jobs, the gift of the day, and the quests and achievements about the new things to do.
-- Tables are { es, en }; groups get a prefix (rank_, talent_, ...) at the bottom.
type Pair = { string }

local raw: { [string]: Pair } = {
	err_no_points = { "No te quedan puntos. Sube de nivel para ganar otro", "No points left. Level up to earn another one" },
	err_tutorial = { "Termina antes los primeros pasos", "Finish the first steps first" },
	toast_task_big = { "¡Encargo grande! El doble de trabajo, el triple de premio", "Big job! Twice the work, three times the reward" },
	branch_hunter = { "Cazador", "Hunter" },
	branch_merchant = { "Mercader", "Merchant" },
	branch_shadow = { "Sombra", "Shadow" },
}

local names: { [string]: { [string]: Pair } } = {
	rank = { -- a light that keeps growing
		["1"] = { "Chispa", "Spark" },
		["2"] = { "Brasa", "Ember" },
		["3"] = { "Farol", "Lantern" },
		["4"] = { "Luna", "Moon" },
		["5"] = { "Cometa", "Comet" },
		["6"] = { "Eclipse", "Eclipse" },
		["7"] = { "Aurora Eterna", "Eternal Dawn" },
	},
	talent = {
		insight = { "Sabiduría", "Insight" },
		fortune = { "Fortuna", "Fortune" },
		patience = { "Paciencia", "Patience" },
		tracker = { "Rastreo", "Tracker" },
		yield = { "Cosecha", "Harvest" },
		haggle = { "Regateo", "Haggle" },
		thrift = { "Ahorro", "Thrift" },
		slumber = { "Dulces sueños", "Sweet Dreams" },
		swift = { "Pies rápidos", "Quick Feet" },
		burden = { "Brazos fuertes", "Strong Arms" },
		nimble = { "Agilidad", "Agility" },
		ward = { "Protección", "Protection" },
	},
	talent_desc = { -- {n} = percent with the points spent
		insight = { "Ganas un {n}% más de experiencia", "You earn {n}% more XP" },
		fortune = { "Un {n}% más de probabilidad de que lo que coges sea una variante", "{n}% more chance that what you catch is a variant" },
		patience = { "Los retos te perdonan un {n}% más", "Challenges forgive you {n}% more" },
		tracker = { "Tu sentido dura un {n}% más y vuelve antes", "Your sense lasts {n}% longer and comes back sooner" },
		yield = { "Tu santuario gana un {n}% más de monedas", "Your sanctuary earns {n}% more coins" },
		haggle = { "Un {n}% más de monedas en cofres, encargos y pruebas", "{n}% more coins from chests, jobs and trials" },
		thrift = { "Mejorar entidades cuesta un {n}% menos", "Levelling up entities costs {n}% less" },
		slumber = { "Ganas un {n}% más de monedas mientras no estás", "You earn {n}% more coins while you are away" },
		swift = { "Andas un {n}% más rápido", "You walk {n}% faster" },
		burden = { "Lo que llevas te frena un {n}% menos", "What you carry slows you {n}% less" },
		nimble = { "Los poderes de movimiento vuelven un {n}% antes", "Your movement powers come back {n}% sooner" },
		ward = { "Tu escudo dura un {n}% más y cuesta más quitarte cosas", "Your shield lasts {n}% longer and you are harder to snatch from" },
	},
	gift = {
		coins = { "Saco de monedas", "Bag of Coins" },
		gems = { "Puñado de gemas", "Handful of Gems" },
		charm = { "Amuleto", "Lucky Charm" },
	},
	gift_desc = {
		coins = { "Lo que gana tu santuario en 10 minutos", "What your sanctuary earns in 10 minutes" },
		gems = { "12 gemas para adornos", "12 gems for looks" },
		charm = { "Tus próximos 10 hallazgos tienen el triple de probabilidad de ser variantes", "Your next 10 finds are 3 times as likely to be variants" },
	},
	quest = {
		t_dash = { "Usa tu nuevo poder", "Use your new power" },
		t_chest = { "Encuentra un cofre y ábrelo", "Find a chest and open it" },
		t_tame = { "Supera el reto de una entidad y cógela", "Beat an entity's challenge and catch it" },
		-- jobs (Config/Tasks)
		k_pick = { "Coge {goal} entidades", "Pick up {goal} entities" },
		k_rare = { "Lleva a casa raras o mejores: {goal}", "Bring home rare or better ones: {goal}" },
		k_tame = { "Supera retos de entidades: {goal}", "Beat entity challenges: {goal}" },
		k_chest = { "Abre cofres: {goal}", "Open chests: {goal}" },
		k_fragment = { "Encuentra recuerdos escondidos: {goal}", "Find hidden memories: {goal}" },
		k_trial = { "Completa pruebas de anillos: {goal}", "Finish ring trials: {goal}" },
		k_level = { "Sube {goal} niveles a tus entidades", "Level your entities up {goal} times" },
		k_event = { "Consigue {goal} puntos en el evento", "Earn {goal} points in the event" },
		k_discover = { "Encuentra entidades nuevas: {goal}", "Find new entities: {goal}" },
		d_tame = { "Supera {goal} retos de entidades", "Beat {goal} entity challenges" },
		d_chest = { "Abre {goal} cofres", "Open {goal} chests" },
		d_trial = { "Completa {goal} pruebas de anillos", "Finish {goal} ring trials" },
		d_task = { "Termina {goal} encargos", "Finish {goal} jobs" },
		w_tame = { "Supera {goal} retos de entidades", "Beat {goal} entity challenges" },
		w_chest = { "Abre {goal} cofres", "Open {goal} chests" },
		w_trial = { "Completa {goal} pruebas de anillos", "Finish {goal} ring trials" },
		w_task = { "Termina {goal} encargos", "Finish {goal} jobs" },
	},
	achievement = {
		a_tame = { "Mano firme", "Steady Hand" },
		a_chest = { "Buscatesoros", "Treasure Hunter" },
		a_trial = { "Como el viento", "Like the Wind" },
		a_fragment = { "Nada se olvida", "Nothing Forgotten" },
		a_task = { "Siempre a punto", "Always Ready" },
	},
	achievement_desc = {
		a_tame = { "Supera {goal} retos de entidades", "Beat {goal} entity challenges" },
		a_chest = { "Abre {goal} cofres", "Open {goal} chests" },
		a_trial = { "Completa {goal} pruebas de anillos", "Finish {goal} ring trials" },
		a_fragment = { "Encuentra {goal} recuerdos escondidos", "Find {goal} hidden memories" },
		a_task = { "Termina {goal} encargos", "Finish {goal} jobs" },
	},
}

local out: { [string]: { es: string, en: string } } = {}
for key, pair in raw do
	out[key] = { es = pair[1], en = pair[2] }
end
for prefix, group in names do
	for id, pair in group do
		out[`{prefix}_{id}`] = { es = pair[1], en = pair[2] }
	end
end
return out
