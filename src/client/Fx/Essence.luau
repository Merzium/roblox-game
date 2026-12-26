--!strict
-- What rises from the entities near the camera: embers, gold dust, dark smoke... by origin, a crown of light from Divine
-- up, and now and then their voice. Only Rare and better, and only as many as the device can take.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Logic.Economy)
local Origins = require(Shared.Config.Origins)
local Species = require(Shared.Config.Species)

local Client = script.Parent.Parent
local Audio = require(Client.Controllers.AudioController)
local Creatures = require(Client.Controllers.CreatureController) :: any
local Emit = require(script.Parent.Emit)
local Quality = require(script.Parent.Quality)

local Essence = {}
local EVERY, RANGE, MOST = 0.5, { 45, 70, 100 }, { 3, 8, 16 } -- the last two by quality tier
local RARE, CROWN = 3, 7
local VOICE_RANGE = 45
local live: { [Model]: { () -> () } } = {}
local rng = Random.new()
local speakAt = 8

local function dress(model: Model, species: string, height: number): { () -> () }
	local def, rarity = Species.byId[species], Economy.rarityOf(species)
	local at = Instance.new("Attachment")
	at.Position = Vector3.new(0, height * 0.45, 0)
	at.Parent = model.PrimaryPart
	local k = math.clamp(height / 5, 0.7, 1.7)
	local stops = { Emit.held("origin_" .. def.origin, at, { color = Origins.byId[def.origin].color, scale = k }) }
	if rarity.order >= CROWN then
		table.insert(stops, Emit.held("crown", at, { color = rarity.color, scale = k }))
	end
	return stops
end

local function round()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local list: { any } = Creatures.near(eye, RANGE[Quality.tier])
	table.sort(list, function(a: any, b: any)
		return a.distance < b.distance
	end)
	local keep, n = {}, 0
	for _, c in list do
		if n < MOST[Quality.tier] and Economy.rarityOf(c.species).order >= RARE then
			n += 1
			keep[c.model] = true
			live[c.model] = live[c.model] or dress(c.model, c.species, c.height)
		end
	end
	for model, stops in live do
		if not keep[model] then
			for _, stop in stops do
				stop()
			end
			live[model] = nil
		end
	end
	if os.clock() >= speakAt then
		speakAt = os.clock() + rng:NextNumber(7, 15)
		local c = list[rng:NextInteger(1, math.max(1, math.min(6, #list)))]
		if c and c.distance < VOICE_RANGE then
			Essence.speak(c.species, c.model:GetPivot().Position, 0.45)
		end
	end
end

-- Its origin gives the voice; the rarer, the deeper.
function Essence.speak(species: string, at: Vector3?, volume: number?)
	Audio.play("voice_" .. Species.byId[species].origin, { at = at, volume = volume, pitch = 1.12 - 0.045 * Economy.rarityOf(species).order })
end

function Essence.start()
	task.spawn(function()
		while true do
			task.wait(EVERY)
			round()
		end
	end)
end

return Essence
