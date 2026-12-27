--!strict
-- Asset ids of assets/audio/*.ogg (see cues.md). id 0 = not uploaded yet: SFX play the built-in
-- fallback at `pitch`, music stays silent. After uploading, only the numbers here change.
export type Sfx = { id: number, volume: number, fallback: string, pitch: number }
local S = "rbxasset://sounds/"
local PING, CLICK, SNAP, WIN, SPLAT, SLASH, BUTTON =
	S .. "electronicpingshort.wav", S .. "clickfast.wav", S .. "snap.mp3", S .. "victory.wav", S .. "splat.wav", S .. "swordslash.wav", S .. "button.wav"
local WIND = S .. "action_falling.ogg"

local sfx: { [string]: Sfx } = {
	click = { id = 0, volume = 0.5, fallback = CLICK, pitch = 1.1 },
	open = { id = 0, volume = 0.5, fallback = BUTTON, pitch = 1.2 },
	close = { id = 0, volume = 0.45, fallback = BUTTON, pitch = 0.9 },
	error = { id = 0, volume = 0.5, fallback = PING, pitch = 0.45 },
	coin = { id = 0, volume = 0.5, fallback = PING, pitch = 1.5 },
	coins = { id = 0, volume = 0.6, fallback = PING, pitch = 1.25 },
	feed = { id = 0, volume = 0.6, fallback = SPLAT, pitch = 1.5 },
	grow = { id = 0, volume = 0.7, fallback = PING, pitch = 0.8 },
	evolve = { id = 0, volume = 0.9, fallback = WIN, pitch = 0.9 },
	discover = { id = 0, volume = 0.8, fallback = WIN, pitch = 1.2 },
	mutation = { id = 0, volume = 0.8, fallback = WIN, pitch = 1.35 },
	plant = { id = 0, volume = 0.6, fallback = SPLAT, pitch = 0.9 },
	gather = { id = 0, volume = 0.6, fallback = SNAP, pitch = 1.2 },
	alarm = { id = 0, volume = 0.9, fallback = PING, pitch = 0.6 },
	steal = { id = 0, volume = 0.8, fallback = SLASH, pitch = 0.8 },
	recovered = { id = 0, volume = 0.8, fallback = WIN, pitch = 1.1 },
	unlock = { id = 0, volume = 0.9, fallback = WIN, pitch = 0.8 },
	quest = { id = 0, volume = 0.7, fallback = WIN, pitch = 1.25 },
	event = { id = 0, volume = 0.8, fallback = WIN, pitch = 0.7 },
	hit = { id = 0, volume = 0.6, fallback = SNAP, pitch = 0.8 },
	travel = { id = 0, volume = 0.6, fallback = SLASH, pitch = 0.6 },
	absorb = { id = 0, volume = 0.6, fallback = SLASH, pitch = 1.5 },
	-- entrance of what was picked up, by rarity
	reveal = { id = 0, volume = 0.9, fallback = WIN, pitch = 0.95 },
	reveal_divine = { id = 0, volume = 0.9, fallback = WIN, pitch = 1.15 },
	reveal_forbidden = { id = 0, volume = 0.9, fallback = WIN, pitch = 0.6 },
	reveal_secret = { id = 0, volume = 1, fallback = WIN, pitch = 0.5 },
	-- voices of the entities, by origin
	voice_infernal = { id = 0, volume = 0.45, fallback = SPLAT, pitch = 0.5 },
	voice_celestial = { id = 0, volume = 0.4, fallback = PING, pitch = 2 },
	voice_void = { id = 0, volume = 0.45, fallback = SLASH, pitch = 0.35 },
	voice_ancient = { id = 0, volume = 0.45, fallback = SNAP, pitch = 0.45 },
	voice_machine = { id = 0, volume = 0.4, fallback = BUTTON, pitch = 0.55 },
	voice_nightmare = { id = 0, volume = 0.45, fallback = SPLAT, pitch = 0.75 },
	-- powers
	dash = { id = 0, volume = 0.55, fallback = SLASH, pitch = 1.3 },
	leap = { id = 0, volume = 0.5, fallback = SLASH, pitch = 1.8 },
	glide = { id = 0, volume = 0.4, fallback = WIND, pitch = 1 }, -- loops
	sense = { id = 0, volume = 0.6, fallback = PING, pitch = 0.7 },
	veil = { id = 0, volume = 0.55, fallback = SLASH, pitch = 0.45 },
	-- challenges
	hop = { id = 0, volume = 0.6, fallback = SPLAT, pitch = 1.7 },
	warn = { id = 0, volume = 0.6, fallback = PING, pitch = 0.9 },
	stones = { id = 0, volume = 0.6, fallback = SNAP, pitch = 0.5 },
	seal1 = { id = 0, volume = 0.6, fallback = PING, pitch = 1 },
	seal2 = { id = 0, volume = 0.6, fallback = PING, pitch = 1.189 },
	seal3 = { id = 0, volume = 0.6, fallback = PING, pitch = 1.498 },
	lost = { id = 0, volume = 0.55, fallback = PING, pitch = 0.4 },
	tick = { id = 0, volume = 0.4, fallback = CLICK, pitch = 1 },
	eye = { id = 0, volume = 0.6, fallback = SLASH, pitch = 0.5 },
	seen = { id = 0, volume = 0.75, fallback = PING, pitch = 0.5 },
	won = { id = 0, volume = 0.8, fallback = WIN, pitch = 1.4 },
	-- hidden things and races
	chest = { id = 0, volume = 0.7, fallback = SNAP, pitch = 0.7 },
	memory = { id = 0, volume = 0.8, fallback = WIN, pitch = 0.75 },
	memory_call = { id = 0, volume = 0.55, fallback = PING, pitch = 1.5 }, -- heard only from near: it says where
	ring = { id = 0, volume = 0.65, fallback = PING, pitch = 1.2 },
	medal = { id = 0, volume = 0.9, fallback = WIN, pitch = 1 },
	-- growing
	level = { id = 0, volume = 0.75, fallback = WIN, pitch = 1.3 },
	rank = { id = 0, volume = 0.9, fallback = WIN, pitch = 0.85 },
	power = { id = 0, volume = 0.8, fallback = WIN, pitch = 1.1 },
	-- hands and body
	pick = { id = 0, volume = 0.5, fallback = BUTTON, pitch = 1.4 }, -- its pitch climbs with the chain
	heart = { id = 0, volume = 0.7, fallback = SPLAT, pitch = 0.3 },
	land = { id = 0, volume = 0.3, fallback = SPLAT, pitch = 0.6 },
	shield = { id = 0, volume = 0.6, fallback = PING, pitch = 0.5 },
}
local music: { [string]: number } = { lobby = 0, home = 0, forest = 0, desert = 0, frost = 0, arena = 0 }

return { sfx = sfx, music = music }
