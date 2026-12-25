--!strict
-- Moving between lands, opening them, the hidden runes and the ancient altar.
local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.Config.Balance)
local Species = require(Shared.Config.Species)
local World = require(Shared.Config.World)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local IslandService = require(script.Parent.IslandService)
local QuestsService = require(script.Parent.QuestsService)
local StealService = require(script.Parent.StealService)

type Profile = Profiles.Profile
local actions: { [string]: any } = {}
local BiomeService = { actions = actions }

local TRAVEL_COOLDOWN = 3
local PORTAL_GAP = 14 -- arrive this far in front of the way back, or it would swallow the player again
local RUNE_RANGE = 14
local ALTAR_RANGE = 20
local PRIMORDIA_TAKEN = "secret" -- extra entry in profile.runes once the one-time Primordia seed was given

local travelAt: { [Player]: number } = {}

local function tagged(tag: string, attribute: string, value: string): { BasePart }
	local out = {}
	for _, instance in CollectionService:GetTagged(tag) do
		if instance:IsA("BasePart") and instance:GetAttribute(attribute) == value then
			table.insert(out, instance)
		end
	end
	return out
end

local function arrival(biome: string): CFrame
	local center = World.Biomes[biome].center
	local portal: Vector3?
	for _, p in tagged("Portal", "To", "lobby") do
		if (p.Position - center).Magnitude < (World.ISLAND_RADIUS) then
			portal = p.Position
		end
	end
	local flat = if portal then (portal - center) * Vector3.new(1, 0, 1) else Vector3.zero
	if flat.Magnitude <= PORTAL_GAP then
		return CFrame.new(center)
	end
	local at = center + flat.Unit * (flat.Magnitude - PORTAL_GAP)
	return CFrame.lookAt(at, center)
end

local function go(player: Player, to: CFrame?): (boolean, any)
	local now = os.clock()
	if not to then
		return false, "err_not_found"
	elseif StealService.isCarrying(player) then
		return false, "err_carrying"
	elseif now < (travelAt[player] or 0) then
		return false, "err_cooldown"
	end
	travelAt[player] = now + TRAVEL_COOLDOWN
	pcall(function()
		player:RequestStreamAroundAsync(to.Position, 3)
	end)
	StealService.cancel(player) -- the request above yields, so look again at what the hands hold
	if not IslandService.moveCharacter(player, to) then
		return false, "err_dead"
	end
	return true, {}
end

function actions.Travel(player: Player, profile: Profile, id: string): (boolean, any)
	if id == "home" then
		return go(player, IslandService.spawnCFrame(player))
	elseif id == "lobby" then
		return go(player, CFrame.new(World.LOBBY_SPAWN))
	elseif not World.Biomes[id] then
		return false, "err_not_found"
	elseif not profile.biomes[id] then
		return false, "err_locked"
	end
	return go(player, arrival(id))
end

function actions.Visit(player: Player, _: Profile, host: Player): (boolean, any)
	return go(player, IslandService.gateCFrame(host))
end

local function open(player: Player, profile: Profile, id: string)
	profile.biomes[id] = true
	Replicator.touch(player, "biomes")
	Replicator.fx(player, "Unlock", { biome = id })
end

function actions.UnlockBiome(player: Player, profile: Profile, id: string): (boolean, any)
	local biome, area = World.Biomes[id], World.areaById[id]
	if not biome and not area then
		return false, "err_not_found"
	elseif profile.biomes[id] then
		return false, "err_owned"
	elseif not biome then
		if not profile.biomes[area.after :: string] then
			return false, "err_locked"
		elseif not Profiles.spend(player, area.cost, "area_" .. id) then
			return false, "err_no_coins"
		end
		open(player, profile, id)
		return true, {}
	elseif biome.runes then
		return false, "err_need_runes"
	elseif profile.stats.discovered < biome.discoveries then
		return false, "err_need_discoveries"
	elseif not Profiles.spend(player, biome.cost, "biome_" .. id) then
		return false, "err_no_coins"
	end
	open(player, profile, id)
	return true, {}
end

local function runeCount(profile: Profile): number
	local n = 0
	for id in profile.runes do
		n += if id == PRIMORDIA_TAKEN then 0 else 1
	end
	return n
end

function actions.TouchRune(player: Player, profile: Profile, id: string): (boolean, any)
	local rune = tagged("Rune", "RuneId", id)[1]
	local def = World.Biomes[id]
	if not rune or not def or def.runes then
		return false, "err_not_found"
	elseif profile.runes[id] then
		return false, "err_owned"
	elseif not profile.biomes[World.areaAt(id, rune.Position)] then
		return false, "err_locked"
	elseif not IslandService.near(player, rune.Position, RUNE_RANGE) then
		return false, "err_too_far"
	end
	profile.runes[id] = true
	Replicator.touch(player, "runes")
	QuestsService.bump(player, "runes", 1)
	Replicator.fx(player, "Rune", { id = id })
	local count = runeCount(profile)
	for biome, row in World.Biomes do
		if row.runes and count >= row.runes and not profile.biomes[biome] then
			open(player, profile, biome)
			Replicator.notify(player, "rare", "toast_secret_open")
		end
	end
	return true, { count = count }
end

function actions.Craft(player: Player, profile: Profile, id: string): (boolean, any)
	local species = Species.byId[id]
	if not species or not (species.source == "craft" or species.source == "rune") then
		return false, "err_not_found"
	end
	local close = false
	for _, altar in tagged("Stand", "Panel", "altar") do
		close = close or IslandService.near(player, altar.Position, ALTAR_RANGE)
	end
	if not close then
		return false, "err_too_far"
	elseif not profile.biomes[species.biome] then
		return false, "err_locked"
	elseif Profiles.seedCount(profile) >= Profiles.SEED_CAP then
		return false, "err_seeds_full"
	end
	if species.source == "rune" then
		if profile.runes[PRIMORDIA_TAKEN] then
			return false, "err_owned"
		elseif profile.upgrades.tree < Balance.PRIMORDIA_TREE or profile.stats.discovered < Balance.PRIMORDIA_FORMS then
			return false, "err_primordia"
		end
		profile.runes[PRIMORDIA_TAKEN] = true
		Replicator.touch(player, "runes")
	else
		local materials = species.craft :: { [string]: number }
		for item, n in materials do
			if (profile.items[item] or 0) < n then
				return false, "err_no_items"
			end
		end
		for item, n in materials do
			Profiles.takeItem(player, item, n)
		end
	end
	Profiles.addSeed(player, id)
	Replicator.notify(player, "rare", "toast_crafted", { species = "species_" .. id })
	return true, { species = id }
end

function BiomeService.onLeave(player: Player)
	travelAt[player] = nil
end

return BiomeService
