--!strict
-- The hunt: entities that have to be won, powers, chests, memories and trials.
-- Tables are { es, en }; groups get a prefix (temper_, power_, ...) at the bottom.
type Pair = { string }

local raw: { [string]: Pair } = {
	err_untamed = { "Todavía no se deja coger", "It won't let you take it yet" },
	err_not_yours = { "La ha ganado otra persona. Espera un poco", "Someone else won it. Wait a moment" },
	err_veiled = { "Ahora mismo nadie puede verle", "Nobody can see them right now" },
	err_power_level = { "Sube de nivel para usar ese poder", "Level up to use that power" },
	err_chest_gone = { "Alguien ya ha abierto ese cofre", "Someone already opened that chest" },
	err_in_trial = { "Termina antes la prueba", "Finish the trial first" },
	err_trial_hands = { "Con las manos llenas no se puede correr. Deja antes lo que llevas", "You can't race with full hands. Put down what you carry first" },
	err_trial_area = { "La prueba cruza una zona que aún no has abierto", "The trial crosses an area you haven't opened yet" },
	toast_lucky = { "¡Qué suerte! {species} es {mutation}", "Lucky! {species} is {mutation}" },
	toast_fragments_done = { "Todos los recuerdos encontrados: {zone}. +{gems} gemas", "Every memory found: {zone}. +{gems} gems" },
	toast_trial_fast = { "Te has saltado parte del camino: ese tiempo no cuenta", "You skipped part of the way: that time doesn't count" },
}

local names: { [string]: { [string]: Pair } } = {
	temper = {
		restless = { "Inquieta", "Restless" },
		sealed = { "Sellada", "Sealed" },
		watching = { "Vigilante", "Watchful" },
	},
	temper_desc = {
		restless = { "Huye si te acercas. Persíguela hasta que se canse", "It runs when you come close. Chase it until it gets tired" },
		sealed = { "Toca todas las piedras antes de que se apaguen", "Touch every stone before they go out" },
		watching = { "Si abre el ojo, no te muevas. Acércate cuando lo cierre", "When its eye opens, don't move. Get closer when it shuts" },
	},
	power = {
		dash = { "Impulso", "Dash" },
		leap = { "Doble salto", "Double Jump" },
		sense = { "Sexto sentido", "Sixth Sense" },
		glide = { "Planeo", "Glide" },
		veil = { "Velo", "Veil" },
	},
	power_desc = {
		dash = { "Sal disparado hacia delante", "Shoot forward in a flash" },
		leap = { "Salta otra vez en el aire", "Jump again in the air" },
		sense = { "Muestra los cofres, los recuerdos y la mejor entidad cercana", "Shows chests, memories and the best entity nearby" },
		glide = { "Cae despacio, como una pluma", "Fall slowly, like a feather" },
		veil = { "Nadie te ve: ni las entidades ni quien quiera quitarte algo", "Nobody sees you: not entities, not snatchers" },
	},
	chest = {
		old = { "Cofre viejo", "Old Chest" },
		gilded = { "Cofre dorado", "Gilded Chest" },
		ancient = { "Cofre ancestral", "Ancient Chest" },
	},
	trial = {
		forest = { "Carrera entre raíces", "Race of the Roots" },
		desert = { "Carrera de brasas", "Race of Embers" },
		frost = { "Carrera del cielo", "Race of the Sky" },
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
