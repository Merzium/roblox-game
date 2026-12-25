--!strict
-- Wild eggs of each player: where they lie, what is inside and when a new one appears. The client only learns the
-- rarity and the place; the species is told when the egg is picked.
local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Eggs = require(Shared.Config.Eggs)
local Species = require(Shared.Config.Species)
local World = require(Shared.Config.World)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local GatherService = require(script.Parent.GatherService)
local IslandService = require(script.Parent.IslandService)

type Profile = Profiles.Profile
type Egg = { species: string, area: string, position: Vector3 }
type Mine = { eggs: { [string]: Egg }, filled: { [string]: boolean }, due: { { area: string, at: number } } }

local actions: { [string]: any } = {}
local EggService = { actions = actions }

local spots: { [string]: { [string]: Vector3 } } = {} -- area -> spot id -> place
local mines: { [Player]: Mine } = {}
local rng = Random.new()

local function lay(mine: Mine, area: string)
	local free = {}
	for id in spots[area] or {} do
		if not mine.eggs[id] then
			table.insert(free, id)
		end
	end
	if #free > 0 then
		local id = free[rng:NextInteger(1, #free)]
		mine.eggs[id] = { species = Eggs.roll(area, rng:NextNumber()), area = area, position = spots[area][id] }
	end
end

-- Closed areas of an open biome have eggs too: they can be seen through the wall.
local function fill(player: Player, profile: Profile)
	local mine = mines[player]
	if not mine then
		return
	end
	for _, area in World.Areas do
		if profile.biomes[area.biome] and not mine.filled[area.id] then
			mine.filled[area.id] = true
			for _ = 1, Eggs.PER_AREA do
				lay(mine, area.id)
			end
			Replicator.touch(player, "eggs")
		end
	end
end

function actions.PickEgg(player: Player, profile: Profile, id: string): (boolean, any)
	local mine = mines[player]
	local egg = mine and mine.eggs[id]
	if not egg then
		return false, "err_not_found"
	elseif not profile.biomes[egg.area] then
		return false, "err_locked"
	elseif not IslandService.near(player, egg.position, Eggs.RANGE) then
		return false, "err_too_far"
	elseif not Profiles.addSeed(player, egg.species, GatherService.rollStats(10), true) then
		return false, "err_seeds_full"
	end
	mine.eggs[id] = nil
	table.insert(mine.due, { area = egg.area, at = os.clock() + Eggs.RESPAWN })
	Replicator.touch(player, "eggs")
	return true, { species = egg.species }
end

function EggService.onLoad(player: Player, profile: Profile)
	mines[player] = { eggs = {}, filled = {}, due = {} }
	fill(player, profile)
end

function EggService.onLeave(player: Player)
	mines[player] = nil
end

function EggService.init()
	for _, spot in CollectionService:GetTagged("EggSpot") do
		local position = (spot :: Attachment).WorldPosition
		for id, biome in World.Biomes do
			if (biome.center - position).Magnitude < World.ISLAND_RADIUS then
				local area = World.areaAt(id, position)
				spots[area] = spots[area] or {}
				spots[area][spot.Name] = position
			end
		end
	end
	Replicator.derive("eggs", function(player)
		local out = {}
		local mine = mines[player]
		for id, egg in if mine then mine.eggs else {} do
			out[id] = { position = egg.position, area = egg.area, rarity = Species.byId[egg.species].rarity }
		end
		return out
	end)
	Replicator.observe("biomes", fill)
end

function EggService.start()
	while true do
		task.wait(1)
		local now = os.clock()
		for player, mine in mines do
			for i = #mine.due, 1, -1 do
				if now >= mine.due[i].at then
					lay(mine, mine.due[i].area)
					table.remove(mine.due, i)
					Replicator.touch(player, "eggs")
				end
			end
		end
	end
end

return EggService
