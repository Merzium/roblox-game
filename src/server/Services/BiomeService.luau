--!strict
-- Moving between lands, opening them, and the hidden runes.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.Config.Balance)
local World = require(Shared.Config.World)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local CarryService = require(script.Parent.CarryService)
local IslandService = require(script.Parent.IslandService)
local QuestsService = require(script.Parent.QuestsService)
local StealService = require(script.Parent.StealService)
local TrialService = require(script.Parent.TrialService)

type Profile = Profiles.Profile
local actions: { [string]: any } = {}
local BiomeService = { actions = actions }

local TRAVEL_COOLDOWN = 3
local PORTAL_GAP = 14 -- arrive this far in front of the way back, or it would swallow the player again
local RUNE_RANGE = 14
local PORTAL_RANGE = 24 -- with objects in the arms only the portals on the map take you anywhere

local FALL_TICK, FALL_Y = 0.5, -90 -- nobody walks this deep: whoever is there fell off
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

local function byPortal(player: Player): boolean
	for _, portal in CollectionService:GetTagged("Portal") do
		if IslandService.near(player, (portal :: BasePart).Position, PORTAL_RANGE) then
			return true
		end
	end
	return false
end

local function go(player: Player, to: CFrame?): (boolean, any)
	local now = os.clock()
	if not to then
		return false, "err_not_found"
	elseif StealService.isCarrying(player) then
		return false, "err_carrying"
	elseif CarryService.isCarrying(player) and not byPortal(player) then
		return false, "err_carry_walk"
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
	TrialService.cancel(player)
	CarryService.moved(player)
	return true, {}
end

function actions.Travel(player: Player, profile: Profile, id: string): (boolean, any)
	if id == "lobby" or (id == "home" and CarryService.isCarrying(player)) then -- the last stretch is always on foot
		return go(player, CFrame.new(World.LOBBY_SPAWN))
	elseif id == "home" then
		return go(player, IslandService.spawnCFrame(player))
	elseif not World.Biomes[id] then
		return false, "err_not_found"
	elseif not profile.biomes[id] then
		return false, "err_locked"
	end
	return go(player, arrival(id))
end

function actions.Visit(player: Player, _: Profile, host: Player): (boolean, any)
	if CarryService.isCarrying(player) then
		return false, "err_carry_walk"
	end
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
	elseif biome.rebirths then
		return false, "err_need_rebirth"
	elseif profile.stats.discovered < biome.discoveries then
		return false, "err_need_discoveries"
	elseif not Profiles.spend(player, biome.cost, "biome_" .. id) then
		return false, "err_no_coins"
	end
	open(player, profile, id)
	return true, {}
end

function actions.TouchRune(player: Player, profile: Profile, id: string): (boolean, any)
	local rune = tagged("Rune", "RuneId", id)[1]
	local def = World.Biomes[id]
	if not rune or not def or def.rebirths then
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
	Profiles.earn(player, Balance.RUNE_GEMS, "rune", "gems")
	Replicator.notify(player, "rare", "toast_rune", { gems = Balance.RUNE_GEMS })
	return true, {}
end

-- A rebirth opens the sanctuary.
function BiomeService.init()
	Replicator.observe("stats", function(player, profile)
		for id, biome in World.Biomes do
			if biome.rebirths and profile.stats.rebirths >= biome.rebirths and not profile.biomes[id] then
				open(player, profile, id)
				Replicator.notify(player, "rare", "toast_secret_open")
			end
		end
	end)
end

-- Falling off is only a detour: back to the way into that land, without waiting to die and respawn. What was in the hands
-- goes back to where it was found, as after any jump that nobody walked.
function BiomeService.start()
	while true do
		task.wait(FALL_TICK)
		for _, player in Players:GetPlayers() do
			local at = IslandService.characterPosition(player)
			if at and at.Y < FALL_Y then
				local zone = World.zoneAt(at)
				local root = (player.Character :: Model).PrimaryPart
				if root then
					root.AssemblyLinearVelocity = Vector3.zero
				end
				StealService.cancel(player)
				TrialService.cancel(player)
				IslandService.moveCharacter(player, if World.Biomes[zone] then arrival(zone) else CFrame.new(World.LOBBY_SPAWN))
			end
		end
	end
end

function BiomeService.onLeave(player: Player)
	travelAt[player] = nil
end

return BiomeService
